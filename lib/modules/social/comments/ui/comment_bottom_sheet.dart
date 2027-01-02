import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_bloc.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_event.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_state.dart';
import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

class CommentBottomSheet extends StatefulWidget {
  final String postId;
  final String? postOwnerId;
  final VoidCallback? onCommentAdded;
  final Function(int)? onTotalCommentsFetched;
  final VoidCallback? onCommentDeleted;
  final bool isStory;
  final String? highlightCommentId;
  final String? parentCommentId;

  const CommentBottomSheet({
    super.key,
    required this.postId,
    this.postOwnerId,
    this.onCommentAdded,
    this.onTotalCommentsFetched,
    this.onCommentDeleted,
    this.isStory = false,
    this.highlightCommentId,
    this.parentCommentId,
  });

  @override
  State<CommentBottomSheet> createState() => _CommentBottomSheetState();
}

class _CommentBottomSheetState extends State<CommentBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _commentKeys = {};

  String? _activeHighlightId;
  Timer? _highlightTimer;
  bool _didAutoExpandParent = false;
  bool _didScrollToTarget = false;

  String get postId => widget.postId;
  String? get postOwnerId => widget.postOwnerId;
  VoidCallback? get onCommentAdded => widget.onCommentAdded;
  Function(int)? get onTotalCommentsFetched => widget.onTotalCommentsFetched;
  VoidCallback? get onCommentDeleted => widget.onCommentDeleted;
  bool get isStory => widget.isStory;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _commentController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForComment(String id) {
    return _commentKeys.putIfAbsent(id, () => GlobalKey());
  }

  void _handleDeepLinkCommentsState(BuildContext context, CommentsLoaded state) {
    final targetCommentId = widget.highlightCommentId?.trim() ?? '';
    final targetParentId = widget.parentCommentId?.trim() ?? '';
    if (targetCommentId.isEmpty && targetParentId.isEmpty) return;

    // 1. Auto-expand parent comment's replies when deep-linking to a comment_reply
    if (targetParentId.isNotEmpty && !_didAutoExpandParent) {
      final parentIdx = state.comments.indexWhere((c) => c.id == targetParentId);
      if (parentIdx != -1) {
        final parent = state.comments[parentIdx];
        if (!parent.isRepliesLoaded && !parent.isRepliesLoading) {
          _didAutoExpandParent = true;
          context.read<CommentBloc>().add(
                FetchReplies(parent.id, isStory: isStory),
              );
          return;
        }
        _didAutoExpandParent = true;
      }
    }

    // 2. Locate target comment or reply and scroll + temporarily highlight it
    final focusId = targetCommentId.isNotEmpty ? targetCommentId : targetParentId;
    if (focusId.isEmpty || _didScrollToTarget) return;

    int? topLevelIndex;
    bool foundTarget = false;
    for (int i = 0; i < state.comments.length; i++) {
      final c = state.comments[i];
      if (c.id == focusId) {
        topLevelIndex = i;
        foundTarget = true;
        break;
      }
      if (c.isRepliesLoaded && c.replies.any((r) => r.id == focusId)) {
        topLevelIndex = i;
        foundTarget = true;
        break;
      }
    }

    if (!foundTarget) return;

    _didScrollToTarget = true;
    _triggerHighlightAndScroll(focusId, topLevelIndex: topLevelIndex ?? 0);
  }

  void _triggerHighlightAndScroll(String targetId, {required int topLevelIndex}) {
    _highlightTimer?.cancel();
    if (mounted) {
      setState(() => _activeHighlightId = targetId);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final keyCtx = _commentKeys[targetId]?.currentContext;
      if (keyCtx != null) {
        Scrollable.ensureVisible(
          keyCtx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: 0.22,
        );
      } else if (_scrollController.hasClients) {
        final approxOffset = (topLevelIndex * 92.0)
            .clamp(0.0, _scrollController.position.maxScrollExtent);
        _scrollController
            .animateTo(
              approxOffset,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            )
            .then((_) {
          if (!mounted) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final retryCtx = _commentKeys[targetId]?.currentContext;
            if (retryCtx != null && mounted) {
              Scrollable.ensureVisible(
                retryCtx,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: 0.22,
              );
            }
          });
        });
      }
    });

    _highlightTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) {
        setState(() => _activeHighlightId = null);
      }
    });
  }

  bool _canDeleteComment(CommentModel comment, String currentUserId) {
    if (currentUserId.isEmpty || comment.isSending) return false;
    final isCommentAuthor =
        comment.userId.isNotEmpty && comment.userId == currentUserId;
    final isPostOwner =
        postOwnerId != null && postOwnerId!.isNotEmpty && postOwnerId == currentUserId;
    return isCommentAuthor || isPostOwner;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CommentBloc(getIt())..add(FetchComments(postId, isStory: isStory)),
      child: BlocConsumer<CommentBloc, CommentState>(
        listener: (context, state) {
          if (state is CommentsLoaded) {
            onTotalCommentsFetched?.call(state.totalCount);
            _handleDeepLinkCommentsState(context, state);
          }
        },
        builder: (context, state) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                _buildHeader(state),
                Expanded(child: _buildList(state)),
                _buildInputSection(context, state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(CommentState state) {
    return Column(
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
        Text(
          (state is CommentsLoaded && state.totalCount > 0)
              ? "Comments (${state.totalCount})"
              : "Comments",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildList(CommentState state) {
    if (state is CommentsLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFE0316E)));
    }
    if (state is CommentsLoaded) {
      return ListView.builder(
        controller: _scrollController,
        itemCount: state.comments.length,
        itemBuilder: (context, index) {
          return _buildCommentThread(context, state.comments[index], state.currentUserId);
        },
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildCommentThread(BuildContext context, CommentModel comment, String currentUserId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCommentItem(context, comment, currentUserId: currentUserId, isReply: false),
        
        if (comment.isRepliesLoading)
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 4, bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 1,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 8),
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFE0316E)),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Loading replies...",
                  style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          
        if (!comment.isRepliesLoaded && !comment.isRepliesLoading && comment.replyCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 4, bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 1,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    context.read<CommentBloc>().add(
                      FetchReplies(comment.id, isStory: isStory),
                    );
                  },
                  child: Text(
                    comment.replyCount == 1 ? "View 1 reply" : "View all ${comment.replyCount} replies",
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (comment.isRepliesLoaded && comment.replies.isNotEmpty) ...[
          IntrinsicHeight(
            child: Row(
              children: [
                const SizedBox(width: 32),
                Container(
                  width: 1,
                  color: Colors.grey[300],
                  margin: const EdgeInsets.only(top: 8, bottom: 8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: comment.replies
                        .map((reply) => _buildCommentItem(
                              context,
                              reply,
                              currentUserId: currentUserId,
                              isReply: true,
                              parentId: comment.id,
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 4, bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 1,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    context.read<CommentBloc>().add(CollapseReplies(comment.id));
                  },
                  child: Text(
                    "Hide replies",
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCommentItem(
    BuildContext context,
    CommentModel comment, {
    required String currentUserId,
    required bool isReply,
    String? parentId,
  }) {
    final avatarSize = isReply ? 28.0 : 40.0;
    final canDelete = _canDeleteComment(comment, currentUserId);
    final isHighlighted =
        _activeHighlightId != null && _activeHighlightId == comment.id;

    return GestureDetector(
      key: _keyForComment(comment.id),
      onLongPress: canDelete
          ? () => _showDeleteOption(context, comment.id, parentId: parentId)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[300]),
              clipBehavior: Clip.antiAlias,
              child: (comment.userAvatar.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: comment.userAvatar,
                      memCacheWidth: 120,
                      fadeInDuration: const Duration(milliseconds: 100),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey[300]),
                      errorWidget: (_, __, ___) => Icon(Icons.person, color: Colors.white, size: isReply ? 16 : 24),
                    )
                  : Icon(Icons.person, color: Colors.white, size: isReply ? 16 : 24),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          comment.userName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 14),
                        ),
                      ),
                      if (comment.isVerified) ...[
                        const SizedBox(width: 4),
                        const VerifiedBadge(size: 14),
                      ],
                      const SizedBox(width: 8),
                      if (comment.isSending) ...[
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFE0316E)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          "Posting...",
                          style: TextStyle(color: Color(0xFFE0316E), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ] else ...[
                        Text(
                          timeAgo(comment.createdAt),
                          style: TextStyle(color: Colors.grey[500], fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comment.text,
                    style: TextStyle(color: comment.isSending ? Colors.grey[600] : Colors.black87, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (!comment.isSending)
                    GestureDetector(
                      onTap: () {
                        context.read<CommentBloc>().add(SetReplyMode(
                              parentId != null
                                  ? CommentModel(
                                      id: parentId,
                                      userName: comment.userName,
                                      userAvatar: "",
                                      text: "",
                                      createdAt: DateTime.now())
                                  : comment,
                            ));

                        if (parentId == null &&
                            !comment.isRepliesLoaded &&
                            !comment.isRepliesLoading &&
                            comment.replyCount > 0) {
                          context.read<CommentBloc>().add(
                            FetchReplies(comment.id, isStory: isStory),
                          );
                        }

                        _commentController.text = "@${comment.userName} ";
                        _commentController.selection = TextSelection.fromPosition(
                          TextPosition(offset: _commentController.text.length),
                        );
                        _focusNode.requestFocus();
                      },
                      child: Text(
                        comment.replyCount > 0 ? "Reply (${comment.replyCount})" : "Reply",
                        style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              children: [
                // Like Button
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        context.read<CommentBloc>().add(
                          ToggleCommentLike(
                            comment.id,
                            parentId: parentId,
                            isStory: isStory,
                          ),
                        );
                      },
                      child: Icon(
                        comment.isLiked ? Icons.favorite : Icons.favorite_border,
                        size: 16,
                        color: comment.isLiked ? const Color(0xFFE0316E) : Colors.grey[500],
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (comment.likeCount > 0)
                      Text(
                        formatCompactCount(comment.likeCount),
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                  ],
                ),
                if (canDelete) ...[
                  const SizedBox(width: 12),
                  // Delete / Options Menu (only for comment author or post owner)
                  GestureDetector(
                    onTap: () {
                      _showCommentOptions(context, comment, parentId);
                    },
                    child: Icon(
                      Icons.more_horiz,
                      size: 16,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCommentOptions(BuildContext context, CommentModel comment, String? parentId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.redAccent),
                title: const Text('Delete Comment', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  context.read<CommentBloc>().add(
                    DeleteCommentRequested(
                      comment.id,
                      parentId: parentId,
                      isStory: isStory,
                      storyId: isStory ? postId : null,
                      onSuccess: () {
                        if (onTotalCommentsFetched == null) {
                          onCommentDeleted?.call();
                        }
                      },
                    ),
                  );
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.cancel, color: Colors.black87),
                title: const Text('Cancel', style: TextStyle(color: Colors.black87)),
                onTap: () {
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmojiRow() {
    final emojis = ["❤️", "🙌", "🔥", "👏", "😢", "😍", "😮", "😂"];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: emojis.map((emoji) {
          return GestureDetector(
            onTap: () {
              final text = _commentController.text;
              final selection = _commentController.selection;
              final newText = text.replaceRange(
                selection.start >= 0 ? selection.start : text.length,
                selection.end >= 0 ? selection.end : text.length,
                emoji,
              );
              _commentController.text = newText;
              _commentController.selection = TextSelection.fromPosition(
                TextPosition(offset: (selection.start >= 0 ? selection.start : text.length) + emoji.length),
              );
              _focusNode.requestFocus();
            },
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 24),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInputSection(BuildContext context, CommentState state) {
    final showReplyBanner = state is CommentsLoaded && state.replyingTo != null;
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom +
            (MediaQuery.of(context).viewInsets.bottom > 0
                ? 12
                : MediaQuery.of(context).padding.bottom + 12),
        left: 16,
        right: 16,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEmojiRow(),
          if (showReplyBanner) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
              child: Row(
                children: [
                  Text(
                    "Replying to ",
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  Text(
                    "@${state.replyingTo!.userName}",
                    style: const TextStyle(
                      color: Color(0xFFE0316E),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      context.read<CommentBloc>().add(CancelReplyMode());
                      if (_commentController.text.startsWith('@')) {
                        _commentController.clear();
                      }
                    },
                    child: Icon(Icons.cancel, size: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              if (state is CommentsLoaded && state.currentUserAvatar.isNotEmpty)
                CircleAvatar(
                  radius: 18,
                  backgroundImage: CachedNetworkImageProvider(state.currentUserAvatar, maxWidth: 120),
                  backgroundColor: Colors.grey[300],
                )
              else
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0316E),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text("L", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          focusNode: _focusNode,
                          style: const TextStyle(color: Colors.black87),
                          decoration: InputDecoration(
                            hintText: showReplyBanner
                                ? "Reply to @${state.replyingTo!.userName}..."
                                : "Join the conversation...",
                            hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  final isSubmitting = state is CommentsLoaded && state.isSubmitting;
                  if (_commentController.text.isNotEmpty && !isSubmitting) {
                    String? parentId;
                    if (state is CommentsLoaded) parentId = state.replyingTo?.id;

                    context.read<CommentBloc>().add(AddComment(postId, _commentController.text, parentId, isStory: isStory));
                    _commentController.clear();
                    context.read<CommentBloc>().add(CancelReplyMode());
                    if (onTotalCommentsFetched == null && onCommentAdded != null) {
                      onCommentAdded!();
                    }
                  }
                },
                child: Container(
                  width: 34,
                  height: 34,
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0316E),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: (state is CommentsLoaded && state.isSubmitting)
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Image.asset(
                            "assets/images/WhatsApp_Image_2026-06-13_at_9.52.40_PM-removebg-preview.png",
                            color: Colors.white,
                            width: 30,
                            height: 30,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteOption(BuildContext context, String commentId, {String? parentId}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (innerContext) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text(
                "Delete",
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                context.read<CommentBloc>().add(
                  DeleteCommentRequested(
                    commentId,
                    parentId: parentId,
                    isStory: isStory,
                    storyId: isStory ? postId : null,
                    onSuccess: () {
                      if (onTotalCommentsFetched == null) {
                        onCommentDeleted?.call();
                      }
                    },
                  ),
                );
                Navigator.pop(innerContext);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.black87),
              title: const Text("Cancel", style: TextStyle(color: Colors.black87)),
              onTap: () => Navigator.pop(innerContext),
            ),
          ],
        ),
      ),
    );
  }
}
