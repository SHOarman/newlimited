import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

abstract class SavedPostsEvent {}

class FetchSavedPostsRequested extends SavedPostsEvent {
  final String userId;
  FetchSavedPostsRequested(this.userId);
}

class UnsaveSavedPostRequested extends SavedPostsEvent {
  final String postId;
  final void Function(bool isSaved, int? saveCount)? onCompleted;
  UnsaveSavedPostRequested(this.postId, {this.onCompleted});
}

class SyncSavedPostStatus extends SavedPostsEvent {
  final String postId;
  final bool isSaved;
  final PostModel? post;

  SyncSavedPostStatus({
    required this.postId,
    required this.isSaved,
    this.post,
  });
}
