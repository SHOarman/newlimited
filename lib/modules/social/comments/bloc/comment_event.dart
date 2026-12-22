import 'package:flutter/foundation.dart';
import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';

abstract class CommentEvent {}

class FetchComments extends CommentEvent {
  final String postId;
  final bool isStory;
  FetchComments(this.postId, {this.isStory = false});
}

class AddComment extends CommentEvent {
  final String postId;
  final String text;
  final String? parentId;
  final bool isStory;

  AddComment(this.postId, this.text, this.parentId, {this.isStory = false});
}

// Events
class SetReplyMode extends CommentEvent {
  final CommentModel comment;
  SetReplyMode(this.comment);
}

class CancelReplyMode extends CommentEvent {}

// Event
class ToggleCommentLike extends CommentEvent {
  final String commentId;
  final String? parentId; // Needed to find the comment if it's a reply
  final bool isStory;
  final String reaction;
  ToggleCommentLike(
    this.commentId, {
    this.parentId,
    this.isStory = false,
    this.reaction = 'love',
  });
}

// In comment_event.dart
class DeleteCommentRequested extends CommentEvent {
  final String commentId;
  final String? parentId; // Needed if it's a reply
  final bool isStory;
  final String? storyId;
  final VoidCallback? onSuccess;
  DeleteCommentRequested(
    this.commentId, {
    this.parentId,
    this.isStory = false,
    this.storyId,
    this.onSuccess,
  });
}

class FetchReplies extends CommentEvent {
  final String commentId;
  final bool isStory;
  FetchReplies(this.commentId, {this.isStory = false});
}

class CollapseReplies extends CommentEvent {
  final String commentId;
  CollapseReplies(this.commentId);
}
