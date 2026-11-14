abstract class CommentInteractionEvent {}

class FetchReplies extends CommentInteractionEvent {
  final String commentId;
  FetchReplies(this.commentId);
}

class ToggleReaction extends CommentInteractionEvent {
  final String commentId;
  final bool isCurrentlyLiked;
  ToggleReaction(this.commentId, this.isCurrentlyLiked);
}