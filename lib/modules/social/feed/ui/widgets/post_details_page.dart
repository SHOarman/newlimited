import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_bloc.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_event.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_state.dart';
import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_reaction_button.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';

class PostDetailsPage extends StatefulWidget {
  final PostModel post;
  final bool showCommentComposer;
  final bool openComments;
  final String? highlightCommentId;
  final String? parentCommentId;

  const PostDetailsPage({
    super.key,
    required this.post,
    this.showCommentComposer = true,
    this.openComments = false,
    this.highlightCommentId,
    this.parentCommentId,
  });

  @override
  State<PostDetailsPage> createState() => _PostDetailsPageState();
}

class _PostDetailsPageState extends State<PostDetailsPage> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final Map<String, GlobalKey> _commentKeys = {};

  bool _didAutoOpenSheet = false;
  bool _didAutoExpandParent = false;
  bool _didScrollInline = false;
  String? _activeHighlightId;
  Timer? _highlightTimer;

  PostModel get post => widget.post;
  bool get showCommentComposer => widget.showCommentComposer;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  GlobalKey _keyForInlineComment(String id) {
    return _commentKeys.putIfAbsent(id, () => GlobalKey());
  }

  void _maybeAutoOpenCommentsSheet(BuildContext context) {
    if (_didAutoOpenSheet || !widget.openComments) return;
    _didAutoOpenSheet = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final feedBloc = context.read<FeedBloc>();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: CommentBottomSheet(
            postId: post.id,
            postOwnerId: post.userId.isNotEmpty ? post.userId : post.user?.id,
            highlightCommentId: widget.highlightCommentId,
            parentCommentId: widget.parentCommentId,
            onTotalCommentsFetched: (totalCount) {
              feedBloc.add(SetPostCommentCount(post.id, totalCount));
            },
          ),
        ),
      );
    });
  }

  void _handleInlineDeepLinkState(BuildContext context, CommentsLoaded state) {
    final targetCommentId = widget.highlightCommentId?.trim() ?? '';
    final targetParentId = widget.parentCommentId?.trim() ?? '';
    if (targetCommentId.isEmpty && targetParentId.isEmpty) return;

    if (targetParentId.isNotEmpty && !_didAutoExpandParent) {
      final parentIdx = state.comments.indexWhere((c) => c.id == targetParentId);
      if (parentIdx != -1) {
        final parent = state.comments[parentIdx];
        if (!parent.isRepliesLoaded && !parent.isRepliesLoading) {
          _didAutoExpandParent = true;
          context.read<CommentBloc>().add(FetchReplies(parent.id));
          return;
        }
        _didAutoExpandParent = true;
      }
    }

    final focusId = targetCommentId.isNotEmpty ? targetCommentId : targetParentId;
    if (focusId.isEmpty || _didScrollInline) return;

    final exists = state.comments.any(
      (c) => c.id == focusId || (c.isRepliesLoaded && c.replies.any((r) => r.id == focusId)),
    );
    if (!exists) return;

    _didScrollInline = true;
    _highlightTimer?.cancel();
    if (mounted) setState(() => _activeHighlightId = focusId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _commentKeys[focusId]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: 0.25,
        );
      }
    });
    _highlightTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _activeHighlightId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    FeedBloc? parentFeedBloc;
    try {
      parentFeedBloc = BlocProvider.of<FeedBloc>(context);
    } catch (_) {}

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => CommentBloc(getIt())..add(FetchComments(post.id)),
        ),
        parentFeedBloc != null
            ? BlocProvider<FeedBloc>.value(value: parentFeedBloc)
            : BlocProvider<FeedBloc>(
          create: (context) => getIt<FeedBloc>()..add(FeedRequested()),
        ),
      ],
      child: Builder(
        builder: (context) {
          _maybeAutoOpenCommentsSheet(context);
          return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text("Post Details", style: TextStyle(color: Colors.black, fontSize: 16)),
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
              onPressed: () => Navigator.pop(context),
            ),
            iconTheme: const IconThemeData(color: Color(0xfff50083)),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildUserHeader(context),
                      PostContentSelector(post: post),
                      _buildActionRow(context),
                      _buildLikesAndCaption(),
                      if (showCommentComposer) ...[
                        const Divider(height: 32),
                        _buildCommentsSection(),
                      ] else
                        const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              if (showCommentComposer) ...[
                _buildReplyBanner(), // Shows "Replying to..." if active
                _buildInputArea(context),
              ],
            ],
          ),
        );
        },
      ),
    );
  }

  Widget _buildUserHeader(BuildContext context) {
    final authorId = (post.user?.id.isNotEmpty == true)
        ? post.user!.id
        : post.userId;
    final hasAuthor = authorId.isNotEmpty &&
        authorId != '00000000-0000-0000-0000-000000000000';

    return ListTile(
      onTap: hasAuthor
          ? () {
              context.push(
                AppRoutes.profilePath(authorId, focusPostId: post.id),
                extra: {'focusPostId': post.id, 'focusPost': post},
              );
            }
          : null,
      leading: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey),
        clipBehavior: Clip.antiAlias,
        child: (post.user?.profilePicture != null && post.user!.profilePicture.isNotEmpty)
            ? Image.network(
          post.user!.profilePicture,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
        )
            : const Icon(Icons.person, color: Colors.white),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              (post.user?.fullName.isNotEmpty == true)
                  ? post.user!.fullName
                  : (post.user?.username.isNotEmpty == true
                      ? post.user!.username
                      : 'User'),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          if (post.user?.isVerified ?? false) ...[
            const SizedBox(width: 4),
            const VerifiedBadge(size: 16),
          ],
        ],
      ),
      subtitle: Text(
        (post.user?.username != null && post.user!.username.isNotEmpty)
            ? "@${post.user!.username} • ${timeAgo(post.createdAt ?? DateTime.now())}"
            : timeAgo(post.createdAt ?? DateTime.now()),
      ),
      trailing: const Icon(Icons.more_vert),
    );
  }

  Widget _buildActionRow(BuildContext context) {
    return BlocBuilder<FeedBloc, FeedState>(
      builder: (context, feedState) {
        PostModel effectivePost = post;
        if (feedState is FeedLoaded) {
          final match =
              feedState.allPosts.where((p) => p.id == post.id).firstOrNull;
          if (match != null) {
            effectivePost = post.copyWith(
              totalLikeCount: match.totalLikeCount,
              reactions: match.reactions,
              userReaction: match.userReaction,
              isReacted: match.isReacted,
              isSaved: match.isSaved,
              totalCommentCount: match.totalCommentCount,
              totalShareCount: match.totalShareCount,
              totalSaveCount: match.totalSaveCount,
            );
          }
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. LIKE FUNCTIONALITY
              PostReactionButton(
                post: effectivePost,
                textColor: Colors.black87,
                showCount: true,
              ),
              // 2. COMMENT FOCUS / SHEET
              _buildActionItem(
                imagePath: 'assets/icons/newcomment.png',
                count: formatCompactCount(effectivePost.totalCommentCount),
                textColor: Colors.black87,
                onTap: () {
                  if (showCommentComposer) {
                    _focusNode.requestFocus();
                  } else {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: CommentBottomSheet(
                          postId: effectivePost.id,
                          postOwnerId: effectivePost.userId.isNotEmpty
                              ? effectivePost.userId
                              : effectivePost.user?.id,
                        ),
                      ),
                    );
                  }
                },
              ),
              // 3. VIEWS
              _buildActionItem(
                imagePath: 'assets/icons/newview.png',
                count: formatCompactCount(effectivePost.totalViewCount.toInt()),
                textColor: Colors.black87,
                onTap: () {},
              ),
              // 4. SHARE SHEET
              _buildActionItem(
                imagePath: 'assets/icons/newshear.png',
                count: formatCompactCount(effectivePost.totalShareCount),
                textColor: Colors.black87,
                onTap: () {
                  context.read<FeedBloc>().add(FetchFriendsData());
                  _showShareSheet(context, effectivePost.id);
                },
              ),
              // 5. SAVE / BOOKMARK + SAVE COUNT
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
                      effectivePost.id,
                      isCurrentlySaved: effectivePost.isSaved,
                      onCompleted: (isSaved, saveCount) {
                        profileBloc?.add(
                          SyncProfilePostSaved(
                            postId: effectivePost.id,
                            isSaved: isSaved,
                            totalSaveCount: saveCount,
                          ),
                        );
                        savedBloc?.add(
                          SyncSavedPostStatus(
                            postId: effectivePost.id,
                            isSaved: isSaved,
                            post: effectivePost.copyWith(
                              isSaved: isSaved,
                              totalSaveCount: saveCount,
                            ),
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        effectivePost.isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: effectivePost.isSaved
                            ? const Color(0xfff50083)
                            : Colors.black87,
                        size: 22,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatCompactCount(effectivePost.totalSaveCount),
                        style: TextStyle(
                          color: effectivePost.isSaved
                              ? const Color(0xfff50083)
                              : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLikesAndCaption() {
    final displayName = (post.user?.fullName.isNotEmpty == true)
        ? post.user!.fullName
        : (post.user?.username ?? '');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${formatCompactCount(post.totalLikeCount)} likes", style: const TextStyle(fontWeight: FontWeight.bold)),
          if (post.caption.isNotEmpty) ...[
            const SizedBox(height: 6),
            HashtagText(
              post.caption,
              prefixText: displayName.isNotEmpty ? "$displayName " : null,
              prefixStyle: const TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              style: const TextStyle(color: Colors.black, fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    return BlocConsumer<CommentBloc, CommentState>(
      listener: (context, state) {
        if (state is CommentsLoaded) {
          _handleInlineDeepLinkState(context, state);
        }
      },
      builder: (context, state) {
        if (state is CommentsLoading) return const Center(child: CircularProgressIndicator());
        if (state is CommentsLoaded) {
          if (state.comments.isEmpty) {
            return const Center(child: Text("No comments yet. Be the first!"));
          }
          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.comments.length,
            itemBuilder: (context, index) => _buildCommentThread(context, state.comments[index]),
          );
        }
        return const SizedBox();
      },
    );
  }

  Widget _buildCommentThread(BuildContext context, CommentModel comment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCommentItem(context, comment, isReply: false),
        if (comment.isRepliesLoading)
          const Padding(
            padding: EdgeInsets.only(left: 56, bottom: 8),
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xfff50083),
              ),
            ),
          ),
        if (!comment.isRepliesLoaded &&
            !comment.isRepliesLoading &&
            comment.replyCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: 56, bottom: 8),
            child: GestureDetector(
              onTap: () =>
                  context.read<CommentBloc>().add(FetchReplies(comment.id)),
              child: Text(
                comment.replyCount == 1
                    ? "View 1 reply"
                    : "View ${comment.replyCount} replies",
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        if (comment.isRepliesLoaded && comment.replies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Column(
              children: comment.replies
                  .map(
                    (reply) => _buildCommentItem(
                      context,
                      reply,
                      isReply: true,
                      parentId: comment.id,
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildCommentItem(
    BuildContext context,
    CommentModel comment, {
    bool isReply = false,
    String? parentId,
  }) {
    final isHighlighted =
        _activeHighlightId != null && _activeHighlightId == comment.id;
    return AnimatedContainer(
      key: _keyForInlineComment(comment.id),
      duration: const Duration(milliseconds: 450),
      decoration: BoxDecoration(
        color: isHighlighted
            ? const Color(0xFFF50083).withValues(alpha: 0.13)
            : Colors.transparent,
        border: isHighlighted
            ? const Border(
                left: BorderSide(color: Color(0xFFF50083), width: 3.5),
              )
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: isReply ? 26 : 32,
            height: isReply ? 26 : 32,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey),
            clipBehavior: Clip.antiAlias,
            child: comment.userAvatar.isNotEmpty
                ? Image.network(
              comment.userAvatar,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 16),
            )
                : const Icon(Icons.person, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.black, fontSize: 13),
                    children: [
                      TextSpan(text: "${comment.userName} ", style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: comment.text),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      timeAgo(comment.createdAt),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () {
                        context.read<CommentBloc>().add(
                          SetReplyMode(
                            parentId != null
                                ? CommentModel(
                                    id: parentId,
                                    userName: comment.userName,
                                    userAvatar: '',
                                    text: '',
                                    createdAt: DateTime.now(),
                                  )
                                : comment,
                          ),
                        );
                        _focusNode.requestFocus();
                      },
                      child: const Text("Reply", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              comment.isLiked ? Icons.favorite : Icons.favorite_border,
              size: 14,
              color: comment.isLiked ? const Color(0xfff50083) : Colors.grey[600],
            ),
            onPressed: () => context.read<CommentBloc>().add(
              ToggleCommentLike(comment.id, parentId: parentId),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyBanner() {
    return BlocBuilder<CommentBloc, CommentState>(
      builder: (context, state) {
        if (state is CommentsLoaded && state.replyingTo != null) {
          return Container(
            color: Colors.grey[100],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text("Replying to @${state.replyingTo!.userName}", style: const TextStyle(fontSize: 12)),
                const Spacer(),
                GestureDetector(
                  onTap: () => context.read<CommentBloc>().add(CancelReplyMode()),
                  child: const Icon(Icons.close, size: 16),
                )
              ],
            ),
          );
        }
        return const SizedBox();
      },
    );
  }

  Widget _buildInputArea(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 8, left: 16, right: 8, top: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey[200]!))),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              focusNode: _focusNode,
              decoration: const InputDecoration(hintText: "Add a comment...", border: InputBorder.none),
            ),
          ),
          TextButton(
            onPressed: () {
              final state = context.read<CommentBloc>().state;
              String? parentId = (state is CommentsLoaded) ? state.replyingTo?.id : null;

              if (_commentController.text.isNotEmpty) {
                context.read<CommentBloc>().add(AddComment(post.id, _commentController.text, parentId));
                _commentController.clear();
                context.read<CommentBloc>().add(CancelReplyMode());
                _focusNode.unfocus();
              }
            },
            child: const Text("Post", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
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
            const SizedBox(width: 6),
            Text(
              count,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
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
                      // Logic for system share
                    }),
                    _shareActionIcon(Icons.add_box_outlined, "Story", () {
                      // Logic for add to story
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
                  ? Image.network(
                friend.avatarUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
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