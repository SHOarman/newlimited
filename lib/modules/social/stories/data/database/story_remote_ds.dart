import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

class StoryRemoteDataSource {
  final ApiClient apiClient;
  StoryRemoteDataSource(this.apiClient);

  Future<dynamic> createStory({
    required String accessToken,
    required String filePath,
    List<String>? filePaths,
    required String textMetadata,
  }) async {
    // Implement API call to create a story (single or multi-image)
    return await apiClient.createStories(
      accessToken: accessToken,
      filePath: filePath,
      filePaths: filePaths,
      textMetadata: textMetadata,
    );
  }

  // Future<dynamic> deleteStory({
  //   required String accessToken,
  //   required String storyId,
  // }) async {
  //   // Implement API call to delete a story
  //   await apiClient.deleteStory(
  //     accessToken: accessToken,
  //     storyId: storyId,
  //   );
  // }

  Future<dynamic> sendReaction(
    String accessToken,
    String storyId,
    String reaction,
  ) async {
    // Implement API call to send a reaction to a story
    dynamic response = await apiClient.sendReactionToStories(
      accessToken,
      storyId,
      reaction,
    );
    return response;
  }

  Future<dynamic> deleteStoryReaction({
    required String accessToken,
    required String storyId,
  }) async {
    // Implement API call to delete a story
    return await apiClient.deleteReactionToStories(accessToken, storyId);
  }

  Future<dynamic> sendFollowRequest(String accessToken, String userId) async {
    // Implement API call to send a follow request
    return await apiClient.sendFollowRequest(accessToken, userId);
  }

  Future<dynamic> sendUnfollowRequest(String accessToken, String userId) async {
    // Implement API call to send an unfollow request
    return await apiClient.sendUnfollowRequest(accessToken, userId);
  }

  Future<dynamic> shareStory(String accessToken, String storyId) async {
    // Implement API call to share a story
    return await apiClient.sharePost(accessToken, storyId);
  }

  Future<dynamic> getFriedList(String accessToken) async {
    // Implement API call to get friend list
    return await apiClient.getFriendList(accessToken);
  }

  Future<dynamic> markStoryViewed(String accessToken, String storyId, String viewerId) async {
    return await apiClient.markStoryViewed(accessToken, storyId, viewerId);
  }

  Future<List<dynamic>> getStoryViewers(String accessToken, String storyId) async {
    return await apiClient.getStoryViewers(accessToken, storyId);
  }

  Future<List<StoryModel>> getUserStories(String accessToken, String userId) async {
    return await apiClient.getUserStoriesById(accessToken, userId);
  }

  Future<List<Map<String, dynamic>>> getStoryReactions(
    String accessToken,
    String storyId,
  ) async {
    return await apiClient.getStoryReactions(accessToken, storyId);
  }
}
