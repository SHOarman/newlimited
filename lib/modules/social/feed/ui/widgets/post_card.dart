import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/base_bloc.dart';
import 'package:limlit_new/core/utils/deferred_widget.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart' deferred as comments;
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_reaction_button.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/group_detail_page.dart';
import 'package:limlit_new/modules/social/reports/ui/report_user_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/hashtag_posts_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_details_page.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';

import '../../../profiles/ui/profile_page.dart';

class PostCard extends StatelessWidget {
  final PostModel post;
  final Color primaryColor;
  final FeedState state;

  const PostCard({
    super.key,
    required this.post,
    required this.primaryColor,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final user = post.user!;
    final bool isWeb = MediaQuery.of(context).size.width > 600;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isWeb ? 16 : 0,
        vertical: isWeb ? 8 : 4,
      ),
      decoration: BoxDecoration(
        borderRadius: isWeb ? BorderRadius.circular(12) : BorderRadius.zero,
        border: isWeb
            ? Border.all(
                color: const Color(0xFFE5E7EB),
                width: 1,
              )
            : Border(
                bottom: BorderSide(
                  color: Colors.grey[200]!,
                  width: 1,
                ),
              ),
        boxShadow: isWeb
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: const Color(0xFFFFF5F8),
        borderRadius: isWeb ? BorderRadius.circular(12) : BorderRadius.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.group != null && post.group!.id.isNotEmpty)
              _GroupFeedPostHeader(
                post: post,
                user: user,
                groupInfo: post.group!,
                primaryColor: primaryColor,
                onMoreTap: () => _showPostOptions(context, post, state),
              )
            else
            ListTile(
              onTap: () {
                FeedMediaView.pauseAll();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProfilePage(userId: user.id)),
                );
              },
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: user.profilePicture.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: user.profilePicture,
                            memCacheWidth: 160,
                            fadeInDuration: const Duration(milliseconds: 100),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xfff50083),
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) =>
                                const Icon(Icons.person, color: Colors.white),
                          )
                        : const Icon(Icons.person, color: Colors.white),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: user.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                  fontSize: 14,
                                ),
                              ),
                              if (post.type == 'share' || post.sharedPost != null)
                                TextSpan(
                                  text: ' shared a post',
                                  style: TextStyle(
                                    fontWeight: FontWeight.normal,
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      if (user.isVerified) const SizedBox(width: 4),
                      if (user.isVerified)
                        const Icon(Icons.verified, color: Colors.blue, size: 16),
                      _buildInlineFollowButton(context, user, (state as FeedLoaded).userId ?? ''),
                    ],
                  ),
                  subtitle: Text(
                    post.createdAt != null
                        ? DateFormat('MMM dd, yyyy, hh:mm a').format(post.createdAt!.toLocal())
                        : '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(color: Colors.grey[600], fontSize: 10),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.black87),
                        onPressed: () => _showPostOptions(context, post, state),
                      ),
                    ],
                  ),
                ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 5,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (post.caption.isNotEmpty)
                          Text(
                            post.caption,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 15,
                            ),
                          ),
                        if (post.hashtags.isNotEmpty) const SizedBox(height: 4),
                        if (post.hashtags.isNotEmpty)
                          Wrap(
                            spacing: 4,
                            children: post.hashtags
                                .map(
                                  (h) => GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => HashtagPostsPage(
                                            hashtag: h.name,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      "#${h.name}",
                                      style: const TextStyle(
                                        color: Color(0xFFE0316E),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                  if (post.type == 'share' && post.sharedPost != null)
                    _buildNestedSharedPost(context, post.sharedPost!)
                  else
                    PostContentSelector(post: post),
                ],
              ),

              // Actions Row
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 4.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PostReactionButton(
                      post: post,
                      textColor: Colors.black,
                    ),
                    _buildActionItem(
                      imagePath: 'assets/icons/newcomment.png',
                      count: post.totalCommentCount.toString(),
                      textColor: Colors.black,
                      onTap: () {
                        print("💬 Total Comments on this post: ${post.totalCommentCount}");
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
                    _buildActionItem(
                      imagePath: 'assets/icons/newview.png',
                      count: post.totalViewCount.toInt().toString(),
                      textColor: Colors.black,
                      onTap: () {},
                    ),
                    if (post.group?.privacyLevel.toUpperCase() != 'PRIVATE')
                      _buildActionItem(
                        imagePath: 'assets/icons/newshear.png',
                        count: post.totalShareCount.toString(),
                        textColor: Colors.black,
                        onTap: () {
                          context.read<FeedBloc>().add(FetchFriendsData());
                          _showShareSheet(context, post.id);
                        },
                      ),
                    GestureDetector(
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
                            onCompleted: (isSaved) {
                              profileBloc?.add(
                                SyncProfilePostSaved(
                                  postId: post.id,
                                  isSaved: isSaved,
                                ),
                              );
                              savedBloc?.add(
                                SyncSavedPostStatus(
                                  postId: post.id,
                                  isSaved: isSaved,
                                  post: post.copyWith(isSaved: isSaved),
                                ),
                              );
                            },
                          ),
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Icon(
                          post.isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: post.isSaved
                              ? const Color(0xfff50083)
                              : Colors.black87,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

    );
  }

  Widget _buildInlineFollowButton(BuildContext context, UserModel user, String currentUserId) {
    if (user.id == currentUserId) {
      return const SizedBox.shrink();
    }

    String buttonText = 'Follow';
    if (user.isFollowing) {
      buttonText = 'Following';
    } else if (user.isFollowedBy && !user.isFollowing) {
      buttonText = 'Follow Back';
    } else if (user.followRequested) {
      buttonText = 'Requested';
    } else {
      buttonText = 'Follow';
    }

    return GestureDetector(
      onTap: () {
        final bloc = context.read<FeedBloc>();
        if (user.isFollowing) {
          bloc.add(UnfollowUserRequested(user.id));
        } else if (user.followRequested) {
          bloc.add(UnfollowUserRequested(user.id));
        } else {
          bloc.add(FollowUserRequested(user.id));
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Text(
          " • $buttonText",
          style: TextStyle(
            color: primaryColor,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showPostOptions(BuildContext context, PostModel post, FeedState state) {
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
            // Handle Bar
            Container(
              height: 4,
              width: 40,
              margin: const EdgeInsets.only(bottom: 15),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // 🚩 Report (Destructive Action)
            _optionTile(
              Icons.info_outline,
              "Report",
              isDestructive: true,
              onTap: () {
                Navigator.pop(sheetContext); // Close the menu
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportUserPage(
                      reportedProfileId: state is FeedLoaded
                          ? state.userId!
                          : "",
                      accessToken: "", // Get this from your Auth/Feed state
                    ),
                  ),
                );
              },
            ),

            // 👤 Unfollow
            _optionTile(
              Icons.person_remove_outlined,
              "Unfollow",
              onTap: () {
                Navigator.pop(sheetContext);
                // context.read<FeedBloc>().add(UnfollowUser(post.user.id));
              },
            ),

            // 🔗 Copy Link
            _optionTile(
              Icons.link,
              "Copy link",
              onTap: () {
                Navigator.pop(sheetContext);
                Fluttertoast.showToast(msg: "Link copied to clipboard");
              },
            ),

            // 📤 Share to...
            _optionTile(
              Icons.share_outlined,
              "Share to...",
              onTap: () {
                Navigator.pop(context);
                // Handle system share
              },
            ),

            // 👁️ Not Interested
            _optionTile(
              Icons.visibility_off_outlined,
              "Not interested",
              onTap: () => Navigator.pop(context),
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
              // Handle Bar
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

              // Search Bar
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

              // Quick Actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _shareActionIcon(Icons.feed_outlined, "Feed", () {
                      Navigator.pop(context); // close bottom sheet
                      _showShareComposerBottomSheet(context, feedBloc!, state, postId);
                    }),
                    _shareActionIcon(Icons.link, "Copy link", () {
                      Fluttertoast.showToast(msg: "Link copied!");
                    }),
                    _shareActionIcon(Icons.share, "External", () {
                      // Logic for system share
                    }),
                    _shareActionIcon(Icons.add_box_outlined, "Story", () {
                      // Logic for add to story
                    }),
                  ],
                ),
              ),
              const Divider(),

              // Friend List Logic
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
            child: Icon(icon, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 11)),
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
                      memCacheWidth: 160,
                      fadeInDuration: const Duration(milliseconds: 100),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey[300]),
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

  Widget _buildActionItem({
    required String imagePath,
    required String count,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              imagePath,
              width: 24,
              height: 24,
              color: const Color(0xfff50083),
            ),
            const SizedBox(width: 4),
            Text(
              count,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNestedSharedPost(BuildContext context, PostModel innerPost) {
    return GestureDetector(
      onTap: () {
        FeedMediaView.pauseAll();
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PostDetailsPage(post: innerPost)),
        );
      },
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (innerPost.group != null && innerPost.group!.name.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        FeedMediaView.pauseAll();
                        final g = innerPost.group!;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BlocProvider<GroupBloc>(
                              create: (_) => getIt<GroupBloc>(),
                              child: GroupDetailPage(
                                group: GroupModel(
                                  id: g.id,
                                  name: g.name,
                                  coverPhotoUrl: g.coverUrl,
                                  privacyLevel: g.privacyLevel,
                                  membersCount: g.membersCount,
                                  allowPostApproval: g.allowPostApproval,
                                  isOwner: g.isOwner,
                                  isMember: g.isMember,
                                  myRole: g.myRole,
                                  canJoin: g.canJoin,
                                  canLeave: g.canLeave,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: innerPost.group!.coverUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: innerPost.group!.coverUrl,
                                      memCacheWidth: 120,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => const Icon(Icons.groups, color: Colors.grey, size: 18),
                                    )
                                  : const Icon(Icons.groups, color: Colors.grey, size: 18),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                  color: Colors.grey[300],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: innerPost.user?.profilePicture.isNotEmpty == true
                                    ? CachedNetworkImage(
                                        imageUrl: innerPost.user!.profilePicture,
                                        memCacheWidth: 80,
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(Icons.person, size: 11, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () {
                              FeedMediaView.pauseAll();
                              final g = innerPost.group!;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider<GroupBloc>(
                                    create: (_) => getIt<GroupBloc>(),
                                    child: GroupDetailPage(
                                      group: GroupModel(
                                        id: g.id,
                                        name: g.name,
                                        coverPhotoUrl: g.coverUrl,
                                        privacyLevel: g.privacyLevel,
                                        membersCount: g.membersCount,
                                        allowPostApproval: g.allowPostApproval,
                                        isOwner: g.isOwner,
                                        isMember: g.isMember,
                                        myRole: g.myRole,
                                        canJoin: g.canJoin,
                                        canLeave: g.canLeave,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              innerPost.group!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              if (innerPost.user != null) {
                                FeedMediaView.pauseAll();
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => ProfilePage(userId: innerPost.user!.id)),
                                );
                              }
                            },
                            child: Text(
                              '${innerPost.user?.fullName ?? ''}'
                              '${innerPost.createdAt != null ? ' • ${DateFormat('MMM dd, yyyy, hh:mm a').format(innerPost.createdAt!.toLocal())}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.grey[600], fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              ListTile(
                onTap: () {
                  if (innerPost.user != null) {
                    FeedMediaView.pauseAll();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ProfilePage(userId: innerPost.user!.id)),
                    );
                  }
                },
                leading: CircleAvatar(
                  backgroundColor: Colors.grey[200],
                  backgroundImage: innerPost.user?.profilePicture.isNotEmpty == true
                      ? CachedNetworkImageProvider(innerPost.user!.profilePicture, maxWidth: 160)
                      : null,
                  child: (innerPost.user?.profilePicture.isEmpty ?? true)
                      ? const Icon(Icons.person, color: Colors.grey)
                      : null,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        innerPost.user?.fullName ?? '',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                      ),
                    ),
                    if (innerPost.user?.isVerified == true) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: Colors.blue, size: 14),
                    ],
                  ],
                ),
                subtitle: Text(
                  innerPost.createdAt != null
                      ? DateFormat('MMM dd, yyyy, hh:mm a').format(innerPost.createdAt!.toLocal())
                      : '',
                  style: TextStyle(color: Colors.grey[600], fontSize: 10),
                ),
              ),
            if (innerPost.caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                child: Text(
                  innerPost.caption,
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
              ),
            PostContentSelector(post: innerPost),
          ],
        ),
      ),
    );
  }

  void _showShareComposerBottomSheet(BuildContext context, FeedBloc feedBloc, FeedState currentState, String postId) {
    if (currentState is! FeedLoaded) return;
    
    final userDetails = currentState.userDetails;
    if (userDetails == null) return;
    
    final TextEditingController captionController = TextEditingController();
    
    // Visibility options map nicely to icons
    final List<Map<String, dynamic>> visibilityOptions = [
      {'label': 'Public', 'value': 'public', 'icon': Icons.public},
      {'label': 'Followers', 'value': 'followers', 'icon': Icons.people_outline},
      {'label': 'Friends', 'value': 'friends', 'icon': Icons.group},
      {'label': 'Private', 'value': 'private', 'icon': Icons.lock},
    ];
    
    String selectedVisibility = 'public';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Container(
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Handle
                      Container(
                        height: 4,
                        width: 40,
                        margin: const EdgeInsets.only(bottom: 15),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      
                      // User Info Row
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: userDetails.profilePicture.isNotEmpty
                                ? CachedNetworkImageProvider(userDetails.profilePicture, maxWidth: 160)
                                : null,
                            child: userDetails.profilePicture.isEmpty
                                ? const Icon(Icons.person, color: Colors.grey, size: 28)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userDetails.fullName.isNotEmpty ? userDetails.fullName : userDetails.username,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    // Static "Feed" button (mocked)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Icon(Icons.feed, size: 16, color: Colors.black54),
                                          SizedBox(width: 6),
                                          Text("Feed", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                          SizedBox(width: 2),
                                          Icon(Icons.arrow_drop_down, size: 18, color: Colors.black54),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    
                                    // Visibility Dropdown
                                    GestureDetector(
                                      onTap: () {
                                        showModalBottomSheet(
                                          context: context,
                                          backgroundColor: Colors.white,
                                          builder: (vc) => SafeArea(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: visibilityOptions.map((opt) {
                                                return ListTile(
                                                  leading: Icon(opt['icon']),
                                                  title: Text(opt['label']),
                                                  onTap: () {
                                                    setState(() {
                                                      selectedVisibility = opt['value'];
                                                    });
                                                    Navigator.pop(vc);
                                                  },
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200],
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              visibilityOptions.firstWhere((o) => o['value'] == selectedVisibility)['icon'],
                                              size: 16,
                                              color: Colors.black54,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              visibilityOptions.firstWhere((o) => o['value'] == selectedVisibility)['label'],
                                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(Icons.arrow_drop_down, size: 18, color: Colors.black54),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Caption Input
                      TextField(
                        controller: captionController,
                        maxLines: 6,
                        minLines: 4,
                        style: const TextStyle(fontSize: 18),
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          hintText: "Say something...",
                          hintStyle: TextStyle(fontSize: 18, color: Colors.black54),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Bottom Actions (Smiley, Tag, Share Button)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.grey),
                                onPressed: () {},
                              ),
                              IconButton(
                                icon: const Icon(Icons.person_add_alt_1_outlined, color: Colors.grey),
                                onPressed: () {},
                              ),
                            ],
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xfff50083),
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              final caption = captionController.text.trim();
                              feedBloc.add(SharePostInternalEvent(postId, caption, selectedVisibility));
                              Navigator.pop(sheetContext);
                            },
                            child: const Text("Share now", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _GroupFeedPostHeader extends StatefulWidget {
  final PostModel post;
  final UserModel user;
  final PostGroupInfo groupInfo;
  final Color primaryColor;
  final VoidCallback onMoreTap;

  const _GroupFeedPostHeader({
    required this.post,
    required this.user,
    required this.groupInfo,
    required this.primaryColor,
    required this.onMoreTap,
  });

  @override
  State<_GroupFeedPostHeader> createState() => _GroupFeedPostHeaderState();
}

class _GroupFeedPostHeaderState extends State<_GroupFeedPostHeader> {
  late bool _canJoin;
  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    _canJoin = !widget.groupInfo.isMember && widget.groupInfo.canJoin;
  }

  @override
  void didUpdateWidget(covariant _GroupFeedPostHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupInfo.id != widget.groupInfo.id ||
        oldWidget.groupInfo.canJoin != widget.groupInfo.canJoin ||
        oldWidget.groupInfo.isMember != widget.groupInfo.isMember) {
      _canJoin = !widget.groupInfo.isMember && widget.groupInfo.canJoin;
    }
  }

  Future<void> _handleJoin() async {
    if (_isJoining || !_canJoin) return;
    setState(() => _isJoining = true);
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        await getIt<ApiClient>().joinGroup(token, widget.groupInfo.id);
        FeedBloc.activeInstance?.add(
          SyncGroupMembershipInFeed(widget.groupInfo.id, isMember: true),
        );
        if (mounted) {
          setState(() {
            _canJoin = false;
            _isJoining = false;
          });
          Fluttertoast.showToast(msg: "Joined ${widget.groupInfo.name}!");
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isJoining = false);
        Fluttertoast.showToast(msg: "Failed to join group");
      }
    }
  }

  void _openGroup() {
    FeedMediaView.pauseAll();
    final g = widget.groupInfo;
    final groupModel = GroupModel(
      id: g.id,
      name: g.name,
      coverPhotoUrl: g.coverUrl,
      privacyLevel: g.privacyLevel,
      membersCount: g.membersCount,
      allowPostApproval: g.allowPostApproval,
      isOwner: g.isOwner,
      isMember: g.isMember || !_canJoin,
      myRole: g.myRole,
      canJoin: _canJoin,
      canLeave: g.canLeave,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider<GroupBloc>(
          create: (_) => getIt<GroupBloc>(),
          child: GroupDetailPage(group: groupModel),
        ),
      ),
    );
  }

  void _openAuthorProfile() {
    FeedMediaView.pauseAll();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProfilePage(userId: widget.user.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.groupInfo;
    final u = widget.user;
    final timeStr = widget.post.createdAt != null
        ? DateFormat('MMM dd, yyyy, hh:mm a').format(widget.post.createdAt!.toLocal())
        : '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Stacked Facebook-style Group Cover + Author Avatar
          GestureDetector(
            onTap: _openGroup,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: g.coverUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: g.coverUrl,
                            memCacheWidth: 160,
                            fadeInDuration: Duration.zero,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                const Icon(Icons.groups, color: Colors.white, size: 22),
                          )
                        : const Icon(Icons.groups, color: Colors.white, size: 22),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: _openAuthorProfile,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey[400],
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: u.profilePicture.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: u.profilePicture,
                                memCacheWidth: 80,
                                fadeInDuration: Duration.zero,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) =>
                                    const Icon(Icons.person, color: Colors.white, size: 12),
                              )
                            : const Icon(Icons.person, color: Colors.white, size: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Group Name (top) + Author Name & time (bottom)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onTap: _openGroup,
                        child: Text(
                          g.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    if (_canJoin) ...[
                      const SizedBox(width: 6),
                      const Text('•', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _handleJoin,
                        child: _isJoining
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: widget.primaryColor,
                                ),
                              )
                            : Text(
                                'Join',
                                style: TextStyle(
                                  color: widget.primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: _openAuthorProfile,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          u.fullName.isNotEmpty ? u.fullName : u.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (u.isVerified) ...[
                        const SizedBox(width: 3),
                        const Icon(Icons.verified, color: Colors.blue, size: 13),
                      ],
                      if (timeStr.isNotEmpty) ...[
                        Text(
                          ' • $timeStr',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey[500], fontSize: 10.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black87),
            onPressed: widget.onMoreTap,
          ),
        ],
      ),
    );
  }
}
