import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';

abstract class CommentState {}

class CommentsLoading extends CommentState {}

class CommentsLoaded extends CommentState {
  final List<CommentModel> comments;
  final CommentModel? replyingTo;
  final String currentUserAvatar;
  final String currentUserId;
  final int totalCount;
  final bool isSubmitting;

  CommentsLoaded(
    this.comments,
    this.replyingTo, {
    this.currentUserAvatar = '',
    this.currentUserId = '',
    this.totalCount = 0,
    this.isSubmitting = false,
  });

  CommentsLoaded copyWith({
    List<CommentModel>? comments,
    CommentModel? replyingTo,
    String? currentUserAvatar,
    String? currentUserId,
    int? totalCount,
    bool? isSubmitting,
  }) {
    return CommentsLoaded(
      comments ?? this.comments,
      replyingTo ?? this.replyingTo,
      currentUserAvatar: currentUserAvatar ?? this.currentUserAvatar,
      currentUserId: currentUserId ?? this.currentUserId,
      totalCount: totalCount ?? this.totalCount,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}
