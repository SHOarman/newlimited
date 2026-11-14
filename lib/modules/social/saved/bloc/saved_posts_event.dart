abstract class SavedPostsEvent {}

class FetchSavedPostsRequested extends SavedPostsEvent {
  final String userId;
  FetchSavedPostsRequested(this.userId);
}
