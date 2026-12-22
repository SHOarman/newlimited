import 'package:limlit_new/core/network/api_client.dart';

class CommentRemoteDs {
  final ApiClient apiClient;
  CommentRemoteDs(this.apiClient);

  Future<dynamic> sendComment(
    String accessToken,
    String postId,
    String comment,
  ) async {
    return apiClient.createComment(accessToken, postId, comment);
  }

  Future<dynamic> sendStoriesComment(
    String accessToken,
    String storyId,
    String comment,
  ) async {
    return apiClient.createStoriesComment(accessToken, storyId, comment);
  }

  Future<dynamic> getStoriesComments(
    String accessToken,
    String commentId,
  ) async {
    return apiClient.getStoriesComments(accessToken, commentId);
  }

  Future<dynamic> getPostComments(
    String accessToken,
    String postId,
  ) async {
    return apiClient.getComments(accessToken, postId);
  }

  Future<dynamic> sendCommentReply(
    String accessToken,
    String commentId,
    String postId,
    String message, {
    bool isStory = false,
  }) async {
    if (isStory) {
      return apiClient.sendStoryCommentReply(
        accessToken,
        commentId,
        postId,
        message,
      );
    }
    return apiClient.sendReplyToComment(
      accessToken,
      commentId,
      postId,
      message,
    );
  }

  Future<dynamic> deleteComment(String accessToken, String commentId) async {
    return apiClient.deleteComment(accessToken, commentId);
  }

  Future<dynamic> deleteStoryComment(
    String accessToken,
    String storyId,
    String commentId,
  ) async {
    return apiClient.deleteStoryComment(accessToken, storyId, commentId);
  }
}
