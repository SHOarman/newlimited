import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/ui/create_highlight_page.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';

class ProfileHighlights extends StatelessWidget {
  final String userId;
  final String? currentUserId;
  final ProfileState state;
  final ProfileModel user;

  const ProfileHighlights({
    super.key,
    required this.userId,
    required this.currentUserId,
    required this.state,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    if (state is! ProfileLoaded) {
      return const SizedBox.shrink();
    }
    final loadedState = state as ProfileLoaded;

    final isOwnProfile = userId.isEmpty || userId == currentUserId || loadedState.user.id == currentUserId;
    final List<HighlightData> highlights = loadedState.highlights ?? [];
    print("Rendering Highlights Section with ${highlights.length} highlights");

    if (!isOwnProfile && highlights.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 105,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 25.0),
        itemCount: highlights.length + (isOwnProfile ? 1 : 0),
        itemBuilder: (context, index) {
          if (isOwnProfile && index == 0) {
            return _buildNewHighlightButton(context, loadedState.userStories);
          }

          final highlight = highlights[isOwnProfile ? index - 1 : index];
          return _buildHighlightCircle(context, highlight, user, isOwnProfile: isOwnProfile);
        },
      ),
    );
  }

  Widget _buildCardContainer({
    required Widget child,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 75,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withValues(alpha: 0.04),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: Colors.grey.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: child,
        ),
      ),
    );
  }

  Widget _buildNewHighlightButton(
    BuildContext context,
    List<StoryModel?>? availableStories,
  ) {
    return _buildCardContainer(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider(
              create: (context) => HighlightBloc(getIt()),
              child: CreateHighlightPage(
                availableStories: availableStories!
                    .whereType<StoryModel>()
                    .toList(),
              ),
            ),
          ),
        );

        if (context.mounted) {
          final currentUserIdLocal = await getIt<AuthLocalDataSource>().getUserId();
          if (context.mounted) {
            final isOwn = userId.isEmpty || userId == currentUserIdLocal;
            if (isOwn) {
              context.read<ProfileBloc>().add(FetchProfileData());
            } else {
              context.read<ProfileBloc>().add(FetchProfileDataById(userId));
            }
          }
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey[100],
            child: const Icon(Icons.add, size: 24, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          const Text(
            "New",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            "",
            style: TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteHighlight(BuildContext context, HighlightData highlight) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Highlight'),
        content: Text('Are you sure you want to delete "${highlight.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await getIt<HighlightRepository>().deleteHighlight(highlight.id);
      Fluttertoast.showToast(msg: 'Highlight deleted');
      if (context.mounted) {
        context.read<ProfileBloc>().add(FetchProfileData());
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to delete highlight: $e');
    }
  }

  Widget _buildHighlightCircle(
    BuildContext context,
    HighlightData highlight,
    ProfileModel user, {
    bool isOwnProfile = false,
  }) {
    final hasCover = highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
    return _buildCardContainer(
      onLongPress: isOwnProfile ? () => _confirmDeleteHighlight(context, highlight) : null,
      onTap: () async {
        try {
          Fluttertoast.showToast(msg: "Loading highlight...");
          
          final details = await getIt<HighlightRepository>().fetchHighlightDetails(highlight.id);
          if (details.stories.isEmpty) {
            Fluttertoast.showToast(msg: "This highlight is empty");
            return;
          }
          
          final List<StoryModel> storiesToPlay = details.stories.map((s) {
            return StoryModel(
              id: s.id,
              type: s.type,
              mediaUrl: s.media,
              thumbnailUrl: s.thumbnail,
              textMetadata: '',
              isViewed: true,
              allowComments: true,
              allowReactions: true,
              hasReacted: false,
              totalComments: 0,
              totalReactions: 0,
              totalViews: 0,
              videoDuration: 5,
              createdAt: s.createdAt,
              expiredAt: s.createdAt.add(const Duration(hours: 24)),
            );
          }).toList();
          
          final group = UserStoryGroup(
            user: StoryUser(
              id: user.id,
              username: user.username,
              fullName: user.fullName,
              avatarUrl: user.profilePicture,
            ),
            latestStory: Story(
              id: storiesToPlay.first.id,
              isViewed: storiesToPlay.first.isViewed,
              thumbnailUrl: storiesToPlay.first.thumbnailUrl,
              type: storiesToPlay.first.type,
            ),
          );
          
          if (context.mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => StoryPlayerPage(
                  stories: storiesToPlay,
                  group: group,
                  isHighlight: true,
                ),
              ),
            );
          }
        } catch (e) {
          Fluttertoast.showToast(msg: "Failed to play highlight: $e");
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey[200],
            backgroundImage: hasCover ? CachedNetworkImageProvider(highlight.coverMedia!, maxWidth: 200) : null,
            child: !hasCover
                ? const Icon(Icons.history, color: Colors.grey, size: 24)
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            highlight.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            highlight.storyCount > 0 ? "${highlight.storyCount} items" : "Story",
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}
