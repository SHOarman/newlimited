import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class SavedPostsRemoteDs {
  final ApiClient apiClient;

  SavedPostsRemoteDs(this.apiClient);

  Future<List<PostModel>> getAllSavedPosts(
    String accessToken,
    String userId,
  ) async {
    return await apiClient.getSavedPosts(accessToken, userId);
  }

  Future<Map<String, dynamic>> unsavePost(
    String accessToken,
    String postId,
  ) async {
    return await apiClient.unsavePost(accessToken, postId);
  }
}
