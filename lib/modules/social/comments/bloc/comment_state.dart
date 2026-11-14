import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';

abstract class CommentState {}

class CommentsLoading extends CommentState {}

class CommentsLoaded extends CommentState {
  final List<CommentModel> comments;
  final CommentModel? replyingTo;
  final String currentUserAvatar;
  final bool isSubmitting;

  CommentsLoaded(
    this.comments,
    this.replyingTo, {
    this.currentUserAvatar = '',
    this.isSubmitting = false,
  });

  CommentsLoaded copyWith({
    List<CommentModel>? comments,
    CommentModel? replyingTo,
    String? currentUserAvatar,
    bool? isSubmitting,
  }) {
    return CommentsLoaded(
      comments ?? this.comments,
      replyingTo ?? this.replyingTo,
      currentUserAvatar: currentUserAvatar ?? this.currentUserAvatar,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}
