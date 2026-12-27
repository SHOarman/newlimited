import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

class FeedRemoteDatasource {
  final ApiClient apiClient;

  FeedRemoteDatasource(this.apiClient);

  Future<List<PostModel>?> getFeed(
    String accessToken, {
    int page = 1,
    int limit = 15,
  }) async {
    return apiClient.getFeed(accessToken, page: page, limit: limit);
  }

  Future<FeedPageResult> getFeedPage(
    String accessToken, {
    String tab = 'all',
    String? type,
    String? cursor,
    int limit = 15,
  }) async {
    return apiClient.getFeedPage(
      accessToken,
      tab: tab,
      type: type,
      cursor: cursor,
      limit: limit,
    );
  }

  Future<List<UserStoryGroup>?> getStories(String accessToken) async {
    return apiClient.getStories(accessToken);
  }

  Future<List<StoryModel?>> getUserStories(String accessToken, String userId) {
    return apiClient.getStoriesById(accessToken, userId);
  }

  // --- NEW: Reaction Methods ---

  Future<dynamic> setPostReaction(
    String accessToken,
    String postId,
    String reaction,
  ) async {
    return apiClient.setOrUpdateReaction(
      accessToken: accessToken,
      postId: postId,
      reaction: reaction,
    );
  }

  Future<dynamic> removePostReaction(String accessToken, String postId) async {
    return apiClient.removeReaction(accessToken, postId);
  }

  Future<dynamic> getPostReactions(String accessToken, String postId) async {
    return apiClient.getPostReactions(accessToken, postId);
  }

  // --- NEW: Comment Methods ---

  Future<dynamic> getComments(String accessToken, String postId) async {
    return apiClient.getComments(accessToken, postId);
  }

  Future<dynamic> createComment(
    String accessToken,
    String postId,
    String message,
  ) async {
    return apiClient.createComment(accessToken, postId, message);
  }

  // --- NEW: Share Method ---

  Future<dynamic> sharePost(String accessToken, String postId, {String caption = '', String visibility = 'public'}) async {
    return apiClient.sharePost(accessToken, postId, caption: caption, visibility: visibility);
  }

  Future<dynamic> getFriedList(String accessToken) async {
    // Implement API call to get friend list
    return await apiClient.getFriendList(accessToken);
  }

  Future<dynamic> savePostById(String accessToken, String postId) async {
    return await apiClient.savePost(accessToken, postId);
  }

  Future<dynamic> unsavePostById(String accessToken, String postId) async {
    return await apiClient.unsavePost(accessToken, postId);
  }

  Future<dynamic> setVotOnPoll(
    String accessToken,
    String pollId,
    String optionId,
  ) async {
    return await apiClient.voteOnPoll(
      accessToken: accessToken,
      pollId: pollId,
      optionId: optionId,
    );
  }

  Future<dynamic> deleteStory(String accessToken, String storyId) async {
    return await apiClient.deleteStory(accessToken, storyId);
  }

  Future<dynamic> getMyDetails(String accessToken) async {
    return await apiClient.getMyDetails(accessToken);
  }

  Future<dynamic> sendReport(
    String accessToken,
    String reportedProId,
    String rMessage,
    String des,
    String fileType,
    String fileUrl,
  ) async {
    return apiClient.createReport(
      accessToken: accessToken,
      reportedProfileId: reportedProId,
      reason: rMessage,
      description: des,
      fileType: fileType,
      fileUrl: fileUrl,
    );
  }

  Future<dynamic> getCommentReplies(
    String accessToken,
    String commentId,
  ) async {
    return await apiClient.getReplies(accessToken, commentId);
  }
}
