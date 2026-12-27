import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

abstract class SavedPostsRepository {
  Future<List<PostModel>> fetchSavedPosts(String userId);
  Future<dynamic> unsavePost(String postId);
}
