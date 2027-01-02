import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart' deferred as comments;
import 'package:limlit_new/core/utils/base_bloc.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_reaction_button.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:get/get.dart';

import '../../controllers/reel_item_controller.dart';

class ReelItem extends StatelessWidget {
  final PostModel post;
  final bool isActive;

  const ReelItem({
    super.key,
    required this.post,
    required this.isActive,
  });

  String get _videoUrl => post.media.isNotEmpty ? post.media[0].url : '';

  Widget _buildWebSidebarSection(BuildContext context) {
    final user = post.user ?? UserModel(
      id: post.userId,
      username: 'user',
      fullName: 'Limlat User',
      profilePicture: '',
    );
    final Color primaryColor = const Color(0xfff50083);

    Widget buildWebCircleButton({
      required Widget iconWidget,
      required String label,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Colors.white10,
                  shape: BoxShape.circle,
                ),
                child: Center(child: iconWidget),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              onTap: () => context.push(AppRoutes.profilePath(user.id)),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24, width: 1.5),
                  color: Colors.grey,
                ),
                clipBehavior: Clip.antiAlias,
                child: user.profilePicture.isNotEmpty
                    ? Image.network(
                        user.profilePicture,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.person, color: Colors.white),
                      )
                    : const Icon(Icons.person, color: Colors.white),
              ),
            ),
            if (!user.isFollowing && !user.followRequested && user.id != (context.read<FeedBloc>().state is FeedLoaded ? (context.read<FeedBloc>().state as FeedLoaded).userId : ''))
              Positioned(
                bottom: -5,
                child: GestureDetector(
                  onTap: () {
                    context.read<FeedBloc>().add(FollowUserRequested(user.id));
                    Fluttertoast.showToast(msg: "Follow request sent!");
                  },
                  child: CircleAvatar(
                    radius: 8.5,
                    backgroundColor: primaryColor,
                    child: const Icon(Icons.add, color: Colors.white, size: 12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        PostReactionButton(
          post: post,
          textColor: Colors.white70,
          showCount: true,
          iconSize: 24,
          isVertical: true,
        ),

        buildWebCircleButton(
          iconWidget: Image.asset(
            'assets/icons/newcomment.png',
            color: Colors.white,
            width: 24,
            height: 24,
          ),
          label: formatCompactCount(post.totalCommentCount),
          onTap: () {
            final parentContext = context;
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => DeferredWidget(
                loader: comments.loadLibrary,
                builder: () => BlocProvider(
                  create: (context) => CommentInteractionBloc(getIt()),
                  child: comments.CommentBottomSheet(
                    postId: post.id,
                    postOwnerId: post.userId.isNotEmpty ? post.userId : post.user?.id,
                    onCommentAdded: () {
                      parentContext.read<FeedBloc>().add(
                            CommentCountIncremented(post.id),
                          );
                    },
                    onTotalCommentsFetched: (totalCount) {
                      parentContext.read<FeedBloc>().add(
                            SetPostCommentCount(post.id, totalCount),
                          );
                    },
                    onCommentDeleted: () {
                      parentContext.read<FeedBloc>().add(
                            CommentCountDecremented(post.id),
                          );
                    },
                  ),
                ),
              ),
            );
          },
        ),

        buildWebCircleButton(
          iconWidget: Image.asset(
            'assets/icons/newshear.png',
            color: Colors.white,
            width: 24,
            height: 24,
          ),
          label: formatCompactCount(post.totalShareCount),
          onTap: () {
            context.read<FeedBloc>().add(FetchFriendsData());
            _showShareSheet(context, post.id);
          },
        ),

        buildWebCircleButton(
          iconWidget: Icon(
            post.isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
            color: post.isSaved ? primaryColor : Colors.white,
            size: 26,
          ),
          label: formatCompactCount(post.totalSaveCount),
          onTap: () {
            ProfileBloc? profileBloc;
            SavedPostsBloc? savedBloc;
            try {
              profileBloc = context.read<ProfileBloc>();
            } catch (_) {}
            try {
              savedBloc = context.read<SavedPostsBloc>();
            } catch (_) {}
            context.read<FeedBloc>().add(
              SavePostById(
                post.id,
                isCurrentlySaved: post.isSaved,
                onCompleted: (isSaved, saveCount) {
                  profileBloc?.add(
                    SyncProfilePostSaved(
                      postId: post.id,
                      isSaved: isSaved,
                      totalSaveCount: saveCount,
                    ),
                  );
                  savedBloc?.add(
                    SyncSavedPostStatus(
                      postId: post.id,
                      isSaved: isSaved,
                      post: post.copyWith(
                        isSaved: isSaved,
                        totalSaveCount: saveCount,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),

        IconButton(
          icon: const Icon(Icons.more_horiz, color: Colors.white70, size: 28),
          onPressed: () => _showPostOptions(context, post),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = post.media.isNotEmpty ? post.media[0] : null;
    final bool isWeb = MediaQuery.of(context).size.width > 900;

    return GetBuilder<ReelItemController>(
      init: ReelItemController(
        initialVideoUrl: _videoUrl,
        initialIsActive: isActive,
      ),
      global: false,
      didUpdateWidget: (_, state) {
        state.controller?.syncState(
          isActive: isActive,
          videoUrl: _videoUrl,
        );
      },
      builder: (reelController) {
        final videoController = reelController.videoController;

        Widget buildVideoContent() {
          if (media == null) return Container(color: Colors.black);
          final videoUrl = media.url;

          return Obx(() {
            final controller = videoController.videos[videoUrl];
            final isInitialized = controller?.value.isInitialized ?? false;

            return Stack(
              fit: StackFit.expand,
              children: [
                if (controller != null && isInitialized)
                  SizedBox.expand(
                    child: ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, child) {
                        if (!value.isInitialized || value.size == Size.zero) {
                          return const Center(
                            child: CircularProgressIndicator(color: Color(0xfff50083)),
                          );
                        }
                        return FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.antiAlias,
                          child: SizedBox(
                            width: value.size.width,
                            height: value.size.height,
                            child: VideoPlayer(controller),
                          ),
                        );
                      },
                    ),
                  )
                else
                  SizedBox.expand(
                    child: media.thumbnailUrl != null && media.thumbnailUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: media.thumbnailUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(color: Colors.white),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.black,
                              child: const Center(
                                child: Icon(Icons.videocam_off, color: Colors.white54, size: 48),
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.black,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: () => videoController.onVideoVisible(videoUrl),
                                    child: const CircleAvatar(
                                      radius: 32,
                                      backgroundColor: Colors.white24,
                                      child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 44),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    "Tap to play video",
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),

                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black87, Colors.transparent, Colors.transparent, Colors.black45],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: [0.0, 0.3, 0.8, 1.0],
                    ),
                  ),
                ),

                if (controller != null && isInitialized)
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: controller,
                    builder: (context, value, child) {
                      if (!value.isPlaying) {
                        return Center(
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.black45,
                            child: Icon(Icons.play_arrow, color: Colors.white.withAlpha(230), size: 40),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),

                if (controller != null && isInitialized)
                  Positioned.fill(
                    child: PointerInterceptor(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => videoController.togglePlayPause(videoUrl),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),

                // Sound / Mute toggle button
                Positioned(
                  top: MediaQuery.of(context).padding.top + 56,
                  right: 14,
                  child: GestureDetector(
                    onTap: videoController.toggleMute,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: Obx(
                        () => Icon(
                          videoController.isMuted.value
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          });
        }

        if (isWeb) {
          double videoAspectRatio = 9 / 16;
          if (media != null) {
            final controller = videoController.videos[media.url];
            if (controller != null && controller.value.isInitialized) {
              videoAspectRatio = controller.value.aspectRatio;
            }
          }

          return Container(
            color: const Color(0xFF0F0F0F),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: videoAspectRatio > 1.0 ? 800 : 450,
                          ),
                          child: AspectRatio(
                            aspectRatio: videoAspectRatio,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.black,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  buildVideoContent(),
                                  Positioned(
                                    left: 15,
                                    bottom: 20,
                                    right: 15,
                                    child: _buildInfoSection(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: _buildWebSidebarSection(context),
                  ),
                ],
              ),
            ),
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            buildVideoContent(),
            Positioned(
              left: 15,
              bottom: 20,
              right: 90,
              child: _buildInfoSection(context),
            ),
            Positioned(
              right: 15,
              bottom: 40,
              child: _buildSidebarSection(context),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    final user = post.user ?? UserModel(
      id: post.userId,
      username: 'user',
      fullName: 'Limlat User',
      profilePicture: '',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => context.push(AppRoutes.profilePath(user.id)),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey,
                ),
                clipBehavior: Clip.antiAlias,
                child: user.profilePicture.isNotEmpty
                    ? Image.network(
                        user.profilePicture,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.person, color: Colors.white),
                      )
                    : const Icon(Icons.person, color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.profilePath(user.id)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            user.fullName.isNotEmpty ? user.fullName : user.username,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (user.isVerified) const SizedBox(width: 4),
                        if (user.isVerified)
                          const VerifiedBadge(size: 14),
                      ],
                    ),
                  ),
                  Text(
                    "@${user.username} • ${timeAgo(post.createdAt ?? DateTime.now())}",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (post.caption.isNotEmpty)
          HashtagText(
            post.caption,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            hashtagColor: kDarkBgHashtagColor,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ...() {
          final extraHashtags = filterExtraHashtags(
            post.caption,
            post.hashtags,
            (h) => h.name,
          );
          if (extraHashtags.isEmpty) return const <Widget>[];
          return <Widget>[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: extraHashtags
                  .map(
                    (h) => GestureDetector(
                      onTap: () => openHashtagSearch(context, h.name),
                      child: Text(
                        "#${normalizeHashtag(h.name)}",
                        style: const TextStyle(
                          color: kDarkBgHashtagColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ];
        }(),
        const SizedBox(height: 10),

        Row(
          children: [
            const Icon(Icons.music_note, color: Colors.white70, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                "${user.fullName.isNotEmpty ? user.fullName : user.username} • Original audio",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        Row(
          children: [
            const Icon(Icons.play_arrow_outlined, color: Colors.white70, size: 16),
            const SizedBox(width: 4),
            Text(
              "${formatCompactCount(post.totalViewCount.toInt())} views",
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }


  Widget _buildSidebarSection(BuildContext context) {
    final user = post.user ?? UserModel(
      id: post.userId,
      username: 'user',
      fullName: 'Limlat User',
      profilePicture: '',
    );
    final Color primaryColor = const Color(0xfff50083);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              onTap: () => context.push(AppRoutes.profilePath(user.id)),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  color: Colors.grey,
                ),
                clipBehavior: Clip.antiAlias,
                child: user.profilePicture.isNotEmpty
                    ? Image.network(
                        user.profilePicture,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.person, color: Colors.white),
                      )
                    : const Icon(Icons.person, color: Colors.white),
              ),
            ),
            if (!user.isFollowing && !user.followRequested && user.id != (context.read<FeedBloc>().state is FeedLoaded ? (context.read<FeedBloc>().state as FeedLoaded).userId : ''))
              Positioned(
                bottom: -5,
                child: GestureDetector(
                  onTap: () {
                    context.read<FeedBloc>().add(FollowUserRequested(user.id));
                    Fluttertoast.showToast(msg: "Follow request sent!");
                  },
                  child: CircleAvatar(
                    radius: 8.5,
                    backgroundColor: primaryColor,
                    child: const Icon(Icons.add, color: Colors.white, size: 12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),

        PostReactionButton(
          post: post,
          textColor: Colors.white,
          showCount: true,
          iconSize: 28,
          isVertical: true,
        ),
        const SizedBox(height: 18),

        _buildSidebarActionItem(
          iconWidget: Image.asset(
            'assets/icons/newcomment.png',
            color: primaryColor,
            width: 28,
            height: 28,
          ),
          label: formatCompactCount(post.totalCommentCount),
          onTap: () {
            final parentContext = context;
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => DeferredWidget(
                loader: comments.loadLibrary,
                builder: () => BlocProvider(
                  create: (context) => CommentInteractionBloc(getIt()),
                  child: comments.CommentBottomSheet(
                    postId: post.id,
                    postOwnerId: post.userId.isNotEmpty ? post.userId : post.user?.id,
                    onCommentAdded: () {
                      parentContext.read<FeedBloc>().add(
                            CommentCountIncremented(post.id),
                          );
                    },
                    onTotalCommentsFetched: (totalCount) {
                      parentContext.read<FeedBloc>().add(
                            SetPostCommentCount(post.id, totalCount),
                          );
                    },
                    onCommentDeleted: () {
                      parentContext.read<FeedBloc>().add(
                            CommentCountDecremented(post.id),
                          );
                    },
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),

        _buildSidebarActionItem(
          iconWidget: Image.asset(
            'assets/icons/newshear.png',
            color: primaryColor,
            width: 28,
            height: 28,
          ),
          label: formatCompactCount(post.totalShareCount),
          onTap: () {
            context.read<FeedBloc>().add(FetchFriendsData());
            _showShareSheet(context, post.id);
          },
        ),
        const SizedBox(height: 18),

        _buildSidebarActionItem(
          iconWidget: Icon(
            post.isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
            color: post.isSaved ? primaryColor : Colors.white,
            size: 30,
          ),
          label: formatCompactCount(post.totalSaveCount),
          onTap: () {
            ProfileBloc? profileBloc;
            SavedPostsBloc? savedBloc;
            try {
              profileBloc = context.read<ProfileBloc>();
            } catch (_) {}
            try {
              savedBloc = context.read<SavedPostsBloc>();
            } catch (_) {}
            context.read<FeedBloc>().add(
              SavePostById(
                post.id,
                isCurrentlySaved: post.isSaved,
                onCompleted: (isSaved, saveCount) {
                  profileBloc?.add(
                    SyncProfilePostSaved(
                      postId: post.id,
                      isSaved: isSaved,
                      totalSaveCount: saveCount,
                    ),
                  );
                  savedBloc?.add(
                    SyncSavedPostStatus(
                      postId: post.id,
                      isSaved: isSaved,
                      post: post.copyWith(
                        isSaved: isSaved,
                        totalSaveCount: saveCount,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 18),

        IconButton(
          icon: const Icon(Icons.more_horiz, color: Colors.white, size: 28),
          onPressed: () => _showPostOptions(context, post),
        ),
      ],
    );
  }

  Widget _buildSidebarActionItem({
    required Widget iconWidget,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          iconWidget,
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showPostOptions(BuildContext context, PostModel post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.only(top: 12, bottom: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 40,
              margin: const EdgeInsets.only(bottom: 15),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _optionTile(
              Icons.info_outline,
              "Report",
              isDestructive: true,
              onTap: () {
                Navigator.pop(sheetContext);
                context.push(
                  AppRoutes.reportUserPath(post.userId),
                  extra: {'accessToken': ''},
                );
              },
            ),
            _optionTile(
              Icons.person_remove_outlined,
              "Unfollow",
              onTap: () {
                Navigator.pop(sheetContext);
                if (post.user != null) {
                  context.read<FeedBloc>().add(UnfollowUserRequested(post.user!.id));
                }
              },
            ),
            _optionTile(
              Icons.link,
              "Copy link",
              onTap: () {
                Navigator.pop(sheetContext);
                Fluttertoast.showToast(msg: "Link copied to clipboard");
              },
            ),
            _optionTile(
              Icons.share_outlined,
              "Share to...",
              onTap: () {
                Navigator.pop(sheetContext);
              },
            ),
            _optionTile(
              Icons.visibility_off_outlined,
              "Not interested",
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionTile(
    IconData icon,
    String label, {
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: isDestructive ? Colors.red : Colors.black87),
      title: Text(
        label,
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black87,
          fontWeight: isDestructive ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showShareSheet(BuildContext context, String postId) {
    FeedBloc? feedBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}

    Widget sheetChild = BlocBuilder<FeedBloc, FeedState>(
      builder: (context, state) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                "Share Post",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const TextField(
                    decoration: InputDecoration(
                      icon: Icon(Icons.search, color: Colors.grey),
                      hintText: "Search friends...",
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _shareActionIcon(Icons.link, "Copy link", () {
                      Fluttertoast.showToast(msg: "Link copied!");
                    }),
                    _shareActionIcon(Icons.share, "External", () {
                      // System share
                    }),
                    _shareActionIcon(Icons.add_box_outlined, "Story", () {
                      // Story logic
                    }),
                  ],
                ),
              ),
              const Divider(),
              Expanded(child: _buildFriendShareList(context, state, postId)),
            ],
          ),
        );
      },
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => (feedBloc != null)
          ? BlocProvider<FeedBloc>.value(
              value: feedBloc,
              child: sheetChild,
            )
          : sheetChild,
    );
  }

  Widget _shareActionIcon(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Icon(icon, size: 24, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildFriendShareList(
    BuildContext context,
    FeedState state,
    String postId,
  ) {
    if (state is FeedLoaded) {
      final friends = state.friends;
      return ListView.builder(
        itemCount: friends.length,
        itemBuilder: (context, index) {
          final friend = friends[index];
          return ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey,
              ),
              clipBehavior: Clip.antiAlias,
              child: friend.avatarUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: friend.avatarUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.person, color: Colors.white),
                    )
                  : const Icon(Icons.person, color: Colors.white),
            ),
            title: Text(friend.name),
            subtitle: Text("@${friend.username}"),
            trailing: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Fluttertoast.showToast(msg: "Sent to ${friend.name}");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xfff50083),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text("Send", style: TextStyle(color: Colors.white)),
            ),
          );
        },
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}
