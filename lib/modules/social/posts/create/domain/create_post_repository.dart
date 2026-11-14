import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';

abstract class CreatePostRepository {
  Future<bool> createPost(CreatePostRequest request);
  Future<dynamic> getAuthUserDetails();
  Future<List<String>> getTrendingHashtags();
}