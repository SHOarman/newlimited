import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';

abstract class CreatePostRepository {
  PostModel? get lastCreatedPost;
  Future<bool> createPost(CreatePostRequest request);
  Future<dynamic> getAuthUserDetails();
  Future<List<String>> getTrendingHashtags();
}