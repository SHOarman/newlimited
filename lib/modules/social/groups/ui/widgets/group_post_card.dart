import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/base_bloc.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_reaction_button.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_detail_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';

class GroupPostCard extends StatelessWidget {
  final GroupDetailController? controller;
  final PostModel post;
  final GroupModel? currentGroup;
  final Color primaryColor;
  final bool canPin;
  final String? fallbackAuthorName;
  final String? fallbackAuthorAvatar;
  final bool disableAuthorTap;
  final void Function(String reaction, bool isRemoving)? onReactionChanged;
  final void Function(int delta)? onCommentDelta;
  final void Function(int total)? onCommentTotal;
  final Future<String?> Function(String caption, String visibility)? onSharePost;

  const GroupPostCard({
    super.key,
    this.controller,
    required this.post,
    this.currentGroup,
    required this.primaryColor,
    required this.canPin,
    this.fallbackAuthorName,
    this.fallbackAuthorAvatar,
    this.disableAuthorTap = false,
    this.onReactionChanged,
    this.onCommentDelta,
    this.onCommentTotal,
    this.onSharePost,
  });

  void _openMemberPosts(
    BuildContext context,
    String authorId,
    String authorName,
    String authorAvatar,
  ) {
    if (disableAuthorTap || authorId.isEmpty || currentGroup == null) return;
    context.push(
      AppRoutes.groupMemberPostsPath(
        currentGroup!.id,
        authorId,
        groupName: currentGroup!.name,
        initialName: authorName,
        initialAvatar: authorAvatar,
      ),
    );
  }

  Future<void> _handleTogglePin(BuildContext context) async {
    if (controller == null) return;
    final nextPinned = await controller!.togglePinPost(post);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextPinned == null
                ? "Failed to update pin"
                : (nextPinned ? "Post pinned" : "Post unpinned"),
          ),
          backgroundColor: nextPinned == null ? Colors.red : Colors.green,
        ),
      );
    }
  }

  void _openComments(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider(
        create: (_) => CommentInteractionBloc(getIt()),
        child: CommentBottomSheet(
          postId: post.id,
          postOwnerId: post.userId.isNotEmpty ? post.userId : post.user?.id,
          onCommentAdded: () {
            if (onCommentDelta != null) {
              onCommentDelta!(1);
            } else {
              controller?.updatePostCommentCount(post.id, 1);
            }
          },
          onCommentDeleted: () {
            if (onCommentDelta != null) {
              onCommentDelta!(-1);
            } else {
              controller?.updatePostCommentCount(post.id, -1);
            }
          },
          onTotalCommentsFetched: (total) {
            if (onCommentTotal != null) {
              onCommentTotal!(total);
            } else {
              controller?.setPostCommentCount(post.id, total);
            }
          },
        ),
      ),
    );
  }

  void _openShareSheet(BuildContext context) {
    final captionController = HashtagTextEditingController();
    String selectedVisibility = 'public';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Share Post",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: "Say something about this...",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text("Visibility: ", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: selectedVisibility,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'public', child: Text('Public')),
                        DropdownMenuItem(value: 'followers', child: Text('Followers')),
                        DropdownMenuItem(value: 'friends', child: Text('Friends')),
                        DropdownMenuItem(value: 'private', child: Text('Private')),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedVisibility = v);
                      },
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () async {
                        final text = captionController.text.trim();
                        Navigator.pop(sheetCtx);
                        final err = onSharePost != null
                            ? await onSharePost!(text, selectedVisibility)
                            : await (controller?.shareGroupPost(
                                  post.id,
                                  caption: text,
                                  visibility: selectedVisibility,
                                ) ??
                                Future.value('Failed to share post'));
                        Fluttertoast.showToast(
                          msg: err ?? "Post shared successfully",
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text("Share Now", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 350), () {
        captionController.dispose();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final postTime = post.createdAt != null
        ? DateFormat('MMM dd, yyyy, hh:mm a').format(post.createdAt!.toLocal())
        : "Recently";
    final authorName = post.user?.fullName.isNotEmpty == true
        ? post.user!.fullName
        : (post.user?.username.isNotEmpty == true
            ? post.user!.username
            : (fallbackAuthorName?.isNotEmpty == true ? fallbackAuthorName! : "Member"));
    final authorAvatar = (post.user?.profilePicture.isNotEmpty == true)
        ? post.user!.profilePicture
        : (fallbackAuthorAvatar ?? '');
    final authorId = post.user?.id.isNotEmpty == true ? post.user!.id : post.userId;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: const Color(0xFFFFF5F8),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.isPinned)
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 10),
                child: Row(
                  children: [
                    Icon(Icons.push_pin, size: 13, color: primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      "Pinned",
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ListTile(
              onTap: () => _openMemberPosts(context, authorId, authorName, authorAvatar),
              leading: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey,
                ),
                clipBehavior: Clip.antiAlias,
                child: authorAvatar.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: authorAvatar,
                        memCacheWidth: 160,
                        fadeInDuration: Duration.zero,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                      )
                    : const Icon(Icons.person, color: Colors.white),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (post.user?.isVerified == true) ...[
                    const SizedBox(width: 4),
                    const VerifiedBadge(size: 16),
                  ],
                ],
              ),
              subtitle: Text(
                postTime,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600], fontSize: 10),
              ),
              trailing: canPin
                  ? PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.black87),
                      onSelected: (val) {
                        if (val == 'pin') _handleTogglePin(context);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem<String>(
                          value: 'pin',
                          child: Row(
                            children: [
                              Icon(
                                post.isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                                size: 18,
                                color: primaryColor,
                              ),
                              const SizedBox(width: 8),
                              Text(post.isPinned ? "Unpin Post" : "Pin Post"),
                            ],
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            if (post.caption.isNotEmpty || post.hashtags.isNotEmpty)
              Builder(
                builder: (context) {
                  final extraHashtags = filterExtraHashtags(
                    post.caption,
                    post.hashtags,
                    (h) => h.name,
                  );
                  if (post.caption.isEmpty && extraHashtags.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 5,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (post.caption.isNotEmpty)
                          HashtagText(
                            post.caption,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        if (extraHashtags.isNotEmpty) const SizedBox(height: 4),
                        if (extraHashtags.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: extraHashtags
                                .map(
                                  (h) => GestureDetector(
                                    onTap: () =>
                                        openHashtagSearch(context, h.name),
                                    child: Text(
                                      "#${normalizeHashtag(h.name)}",
                                      style: const TextStyle(
                                        color: kDefaultHashtagColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                      ],
                    ),
                  );
                },
              ),
            if (post.media.isNotEmpty || post.poll != null)
              _buildMedia(),

            // Exact same 4-button action bar as Home Feed (Reactions, Comment, Views, Share)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PostReactionButton(
                    post: post,
                    textColor: Colors.black,
                    onReactionChanged: (reaction, isRemoving) {
                      if (onReactionChanged != null) {
                        onReactionChanged!(reaction, isRemoving);
                      } else {
                        controller?.togglePostReaction(post.id, reaction, isRemoving);
                      }
                    },
                  ),
                  _buildActionItem(
                    imagePath: 'assets/icons/newcomment.png',
                    count: formatCompactCount(post.totalCommentCount),
                    onTap: () => _openComments(context),
                  ),
                  _buildActionItem(
                    imagePath: 'assets/icons/newview.png',
                    count: formatCompactCount(post.totalViewCount.toInt()),
                    onTap: () {},
                  ),
                  if ((currentGroup?.privacyLevel.toUpperCase() ?? 'PUBLIC') != 'PRIVATE')
                    _buildActionItem(
                      imagePath: 'assets/icons/newshear.png',
                      count: formatCompactCount(post.totalShareCount),
                      onTap: () => _openShareSheet(context),
                    ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMedia() {
    if (post.poll != null ||
        (post.media.isNotEmpty &&
            (post.media.first.url.startsWith('http://') ||
                post.media.first.url.startsWith('https://')))) {
      return PostContentSelector(post: post);
    }
    if (post.media.isNotEmpty && post.media.first.url.isNotEmpty) {
      return Image.file(
        File(post.media.first.url),
        fit: BoxFit.cover,
        width: double.infinity,
        height: 240,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildActionItem({
    required String imagePath,
    required String count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            Image.asset(imagePath, width: 22, height: 22),
            const SizedBox(width: 6),
            Text(
              count,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
