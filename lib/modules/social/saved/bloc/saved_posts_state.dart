import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

abstract class SavedPostsState {}

class SavedPostsInitial extends SavedPostsState {}

class SavedPostsLoading extends SavedPostsState {}

class SavedPostsFailure extends SavedPostsState {
  final String error;
  SavedPostsFailure(this.error);
}

class SavedPostsLoaded extends SavedPostsState {
  final List<PostModel> posts;
  SavedPostsLoaded(this.posts);
}
