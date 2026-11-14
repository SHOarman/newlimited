import 'package:limlit_new/core/network/api_client.dart';

class SavedPostsRemoteDs {
  final ApiClient apiClient;

  SavedPostsRemoteDs(this.apiClient);

  Future<List<dynamic>> getAllSavedPosts(
    String accessToken,
    String userId,
  ) async {
    return await apiClient.getSavedPosts(accessToken, userId);
  }
}
