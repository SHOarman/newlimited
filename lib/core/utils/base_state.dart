import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';

abstract class CommentInteractionState {}

class CommentInteractionInitial extends CommentInteractionState {}
class RepliesLoading extends CommentInteractionState {}
class RepliesLoaded extends CommentInteractionState {
  final List<CommentModel> replies;
  RepliesLoaded(this.replies);
}
class ReactionUpdated extends CommentInteractionState {
  final String commentId;
  final bool isLiked;
  ReactionUpdated(this.commentId, this.isLiked);
}