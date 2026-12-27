import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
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
  static const Color _primaryColor = Color(0xfff50083);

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

    final isOwnProfile =
        userId.isEmpty ||
        userId == currentUserId ||
        loadedState.user.id == currentUserId;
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
          return _buildHighlightCircle(
            context,
            highlight,
            user,
            isOwnProfile: isOwnProfile,
          );
        },
      ),
    );
  }

  Future<void> _refreshProfile(BuildContext context) async {
    ProfileBloc.clearCache();
    final currentUserIdLocal = await getIt<AuthLocalDataSource>().getUserId();
    if (!context.mounted) return;
    final isOwn = userId.isEmpty || userId == currentUserIdLocal;
    if (isOwn) {
      context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
    } else {
      context.read<ProfileBloc>().add(
        FetchProfileDataById(userId, forceRefresh: true),
      );
    }
  }

  void _handleHighlightNotFound(BuildContext context, String highlightId) {
    if (context.mounted) {
      context.read<ProfileBloc>().add(RemoveProfileHighlight(highlightId));
      _refreshProfile(context);
    }
    Fluttertoast.showToast(msg: 'Highlight was already deleted');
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
        final created = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => BlocProvider(
              create: (context) => HighlightBloc(getIt()),
              child: CreateHighlightPage(
                availableStories: (availableStories ?? [])
                    .whereType<StoryModel>()
                    .toList(),
              ),
            ),
          ),
        );

        if (created == true && context.mounted) {
          await _refreshProfile(context);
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

  Future<void> _showHighlightActionsSheet(
    BuildContext context,
    HighlightData highlight,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      highlight.title.isNotEmpty
                          ? highlight.title
                          : 'Highlight',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: const Color(0xFFF8F9FC),
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: _primaryColor,
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'Edit Highlight',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: const Text(
                          'Rename this story highlight',
                          style: TextStyle(fontSize: 12),
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _showEditHighlightDialog(context, highlight);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: const Color(0xFFFFF5F5),
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red,
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'Delete Highlight',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                            color: Colors.red,
                          ),
                        ),
                        subtitle: const Text(
                          'Remove this highlight from your profile',
                          style: TextStyle(fontSize: 12),
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _confirmDeleteHighlight(context, highlight);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditHighlightDialog(
    BuildContext context,
    HighlightData highlight,
  ) async {
    final controller = TextEditingController(text: highlight.title);
    final dialogWidth = (MediaQuery.of(context).size.width - 96)
        .clamp(220.0, 320.0);

    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Highlight',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: SizedBox(
          width: dialogWidth,
          child: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Enter highlight name',
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _primaryColor, width: 1.5),
              ),
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
          ),
          ElevatedButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isEmpty) {
                Fluttertoast.showToast(msg: 'Highlight title cannot be empty');
                return;
              }
              Navigator.pop(dialogCtx, trimmed);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Save',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newTitle == null ||
        newTitle == highlight.title.trim() ||
        !context.mounted) {
      return;
    }

    try {
      final details = await getIt<HighlightRepository>().fetchHighlightDetails(
        highlight.id,
      );
      final storyIds = details.stories.map((s) => s.id).toList();
      await getIt<HighlightRepository>().updateHighlight(
        highlight.id,
        newTitle,
        storyIds,
      );
      if (context.mounted) {
        context.read<ProfileBloc>().add(
          UpdateProfileHighlightTitle(highlightId: highlight.id, title: newTitle),
        );
        await _refreshProfile(context);
      }
      Fluttertoast.showToast(msg: 'Highlight updated');
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.statusCode == 404) {
        _handleHighlightNotFound(context, highlight.id);
      } else if (e.statusCode == 403) {
        Fluttertoast.showToast(
          msg: 'You do not have permission to edit this highlight',
        );
      } else {
        Fluttertoast.showToast(msg: e.message);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to update highlight');
    }
  }

  Future<void> _confirmDeleteHighlight(
    BuildContext context,
    HighlightData highlight,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Highlight',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(
          'Are you sure you want to delete "${highlight.title}"?',
          style: TextStyle(color: Colors.grey[700], fontSize: 14.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await getIt<HighlightRepository>().deleteHighlight(highlight.id);
      Fluttertoast.showToast(msg: 'Highlight deleted');
      if (context.mounted) {
        context.read<ProfileBloc>().add(RemoveProfileHighlight(highlight.id));
        await _refreshProfile(context);
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.statusCode == 404) {
        _handleHighlightNotFound(context, highlight.id);
      } else if (e.statusCode == 403) {
        Fluttertoast.showToast(
          msg: 'You do not have permission to delete this highlight',
        );
      } else {
        Fluttertoast.showToast(msg: e.message);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to delete highlight');
    }
  }

  Widget _buildHighlightCircle(
    BuildContext context,
    HighlightData highlight,
    ProfileModel user, {
    bool isOwnProfile = false,
  }) {
    final hasCover =
        highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
    return _buildCardContainer(
      onLongPress: isOwnProfile
          ? () => _showHighlightActionsSheet(context, highlight)
          : null,
      onTap: () async {
        try {
          Fluttertoast.showToast(msg: "Loading highlight...");

          final details = await getIt<HighlightRepository>()
              .fetchHighlightDetails(highlight.id);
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
              isVerified: user.isVerified,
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
        } on ApiException catch (e) {
          if (!context.mounted) return;
          if (e.statusCode == 404) {
            _handleHighlightNotFound(context, highlight.id);
          } else if (e.statusCode == 403) {
            Fluttertoast.showToast(
              msg: 'You do not have permission to view this highlight',
            );
          } else {
            Fluttertoast.showToast(msg: e.message);
          }
        } catch (e) {
          Fluttertoast.showToast(msg: "Failed to play highlight");
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey[200],
            backgroundImage: hasCover
                ? CachedNetworkImageProvider(
                    highlight.coverMedia!,
                    maxWidth: 200,
                  )
                : null,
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
