import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/stories/create_stories_page.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

class FeedStoriesSection extends StatelessWidget {
  final FeedState? state;
  final Color primaryColor;

  const FeedStoriesSection({
    super.key,
    required this.state,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    if (state is! FeedLoaded) {
      return const SizedBox.shrink();
    }

    final currentState = state as FeedLoaded;
    final String userId = currentState.userId ?? '';
    final List<UserStoryGroup> allStoryGroups = currentState.stories ?? [];
    final List<StoryModel> myStories = currentState.userStories ?? [];

    // Find if the logged-in user has an active story group
    UserStoryGroup? myGroup;
    for (final group in allStoryGroups) {
      if (group.user.id == userId) {
        myGroup = group;
        break;
      }
    }

    // Filter out the logged-in user's story from the rest of the list
    final List<UserStoryGroup> otherUserGroups = allStoryGroups
        .where((group) => group.user.id != userId)
        .toList();

    final bool hasActiveStories = myStories.isNotEmpty;

    return Container(
      height: 185,
      color: Colors.transparent,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        itemCount: 1 + otherUserGroups.length,
        itemBuilder: (context, index) {
          if (index == 0) {
            if (hasActiveStories) {
              return _buildYourActiveStoryCard(
                context: context,
                myGroup: myGroup,
                myStories: myStories,
                otherUserGroups: otherUserGroups,
                userDetails: currentState.userDetails,
                primaryColor: primaryColor,
              );
            } else {
              return _buildCreateStoryCard(
                context: context,
                userDetails: currentState.userDetails,
                primaryColor: primaryColor,
              );
            }
          }

          final group = otherUserGroups[index - 1];
          return _buildOtherUserStoryItem(
            context: context,
            group: group,
            allGroups: otherUserGroups,
            groupIndex: index - 1,
            primaryColor: primaryColor,
          );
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
        width: 105,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: child,
        ),
      ),
    );
  }

  Widget _buildCreateStoryCard({
    required BuildContext context,
    required UserDetails? userDetails,
    required Color primaryColor,
  }) {
    final String userPic = userDetails?.profilePicture ?? '';
    final Color cardBgColor = Colors.white;

    return _buildCardContainer(
      onTap: () async {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateStoryPage()),
        ).then((_) {
          if (context.mounted) {
            context.read<FeedBloc>().add(RefreshStoriesRequested());
          }
        });
      },
      child: Container(
        color: cardBgColor,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: userPic.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: userPic,
                          memCacheWidth: 200,
                          fadeInDuration: const Duration(milliseconds: 100),
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xfff50083),
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 30),
                        )
                      : const Icon(Icons.person, color: Colors.white, size: 30),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primaryColor,
                      border: Border.all(color: cardBgColor, width: 2),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(
                      Icons.add,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Create Story",
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildYourActiveStoryCard({
    required BuildContext context,
    required UserStoryGroup? myGroup,
    required List<StoryModel> myStories,
    required List<UserStoryGroup> otherUserGroups,
    required UserDetails? userDetails,
    required Color primaryColor,
  }) {
    final String userPic = userDetails?.profilePicture ?? '';
    final Color cardBgColor = Colors.white;

    return _buildCardContainer(
      onTap: () {
        if (myGroup != null) {
          final combinedGroups = [myGroup, ...otherUserGroups];
          _showStoryPlayer(
            context,
            myGroup,
            myStories,
            allGroups: combinedGroups,
            groupIndex: 0,
          );
        }
      },
      onLongPress: () {
        if (myGroup != null) {
          _showDeleteStoryDialog(context, myGroup.latestStory.id);
        }
      },
      child: Container(
        color: cardBgColor,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor,
                      width: 2,
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: userPic.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: userPic,
                            memCacheWidth: 200,
                            fadeInDuration: const Duration(milliseconds: 100),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xfff50083),
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 30),
                          )
                        : const Icon(Icons.person, color: Colors.white, size: 30),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreateStoryPage()),
                      ).then((_) {
                        if (context.mounted) {
                          context.read<FeedBloc>().add(RefreshStoriesRequested());
                        }
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryColor,
                        border: Border.all(color: cardBgColor, width: 2),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: const Icon(
                        Icons.add,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              "Your Story",
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherUserStoryItem({
    required BuildContext context,
    required UserStoryGroup group,
    required List<UserStoryGroup> allGroups,
    required int groupIndex,
    required Color primaryColor,
  }) {
    final bool locallySeen = localViewedStoryIds.contains(group.latestStory.id);
    final bool hasUnseen = group.hasUnseen && !group.isSeen && !locallySeen;
    final int unseenCount = hasUnseen ? (group.unseenCount > 0 ? group.unseenCount : 1) : 0;
    final String displayName = group.user.fullName.isNotEmpty
        ? group.user.fullName
        : group.user.username;
    final String userPic = group.user.avatarUrl;
    final Color cardBgColor = Colors.white;

    return _buildCardContainer(
      onTap: () async {
        showDialog( 
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.white)),
        );
        try {
          final feedRepository = getIt<FeedRepository>();
          final list = await feedRepository.getUserStories(group.user.id).timeout(
            const Duration(seconds: 10),
          );
          if (!context.mounted) return;
          Navigator.pop(context);
          
          final List<StoryModel> stories = list.whereType<StoryModel>().toList();
          if (stories.isNotEmpty) {
            _showStoryPlayer(
              context,
              group,
              stories,
              allGroups: allGroups,
              groupIndex: groupIndex,
            );
          } else {
            Fluttertoast.showToast(msg: "No active stories found.");
          }
        } catch (e) {
          if (context.mounted) {
            Navigator.pop(context);
          }
          Fluttertoast.showToast(msg: "Failed to load stories: $e");
        }
      },
      child: Container(
        color: cardBgColor,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasUnseen ? primaryColor : Colors.grey,
                      width: hasUnseen ? 2.5 : 2,
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: userPic.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: userPic,
                            memCacheWidth: 200,
                            fadeInDuration: const Duration(milliseconds: 100),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xfff50083),
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 30),
                          )
                        : const Icon(Icons.person, color: Colors.white, size: 30),
                  ),
                ),
                if (hasUnseen)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryColor,
                        border: Border.all(color: cardBgColor, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    displayName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (group.user.isVerified) ...[
                  const SizedBox(width: 2),
                  const VerifiedBadge(size: 11),
                ],
              ],
            ),
            const SizedBox(height: 4),
            if (hasUnseen)
              Text(
                "$unseenCount new",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              )
            else
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showStoryPlayer(
    BuildContext context,
    UserStoryGroup group,
    List<StoryModel> stories, {
    List<UserStoryGroup>? allGroups,
    int groupIndex = 0,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StoryPlayerPage(
          stories: stories,
          group: group,
          allGroups: allGroups,
          initialGroupIndex: groupIndex,
        ),
      ),
    ).then((_) {
      if (context.mounted) {
        final remainingUnseen = stories
            .where((s) => !s.isViewed && !localViewedStoryIds.contains(s.id))
            .length;
        context.read<FeedBloc>().add(
          RefreshStoriesRequested(
            viewedUserId: group.user.id,
            remainingUnseenCount: remainingUnseen,
          ),
        );
      }
    });
  }

  // --- DIALOG FOR DELETION ---
  void _showDeleteStoryDialog(BuildContext context, String storyId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Delete Story?"),
        content: const Text("Are you sure you want to remove this story?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              context.read<FeedBloc>().add(DeleteStoryRequested(storyId));
              Navigator.pop(dialogContext);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
