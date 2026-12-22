abstract class CommentRepository {
  Future<dynamic> sendComment(String postId, String comment);

  Future<dynamic> sendStoriesComment(String storyId, String comment);

  Future<dynamic> getStoriesComments(String commentId);

  Future<dynamic> getPostComments(String postId, {bool forceRefresh = false});

  Future<dynamic> sendCommentReply(
    String commentId,
    String postId,
    String message, {
    bool isStory = false,
  });

  Future<dynamic> deleteComment(String commentId);

  Future<dynamic> deleteStoryComment(String storyId, String commentId);

  Future<dynamic> getCommentReplies(
    String commentId, {
    bool forceRefresh = false,
    bool isStory = false,
  });
  
  Future<dynamic> getCommentReactions(String commentId, {bool forceRefresh = false});

  Future<Map<String, dynamic>> getAuthUserDetails();

  Future<dynamic> toggleCommentLike(
    String commentId,
    bool isLiked, {
    bool isStory = false,
    String reaction = 'love',
  });

  Future<void> prefetchCommentsForPost(String postId);

  void clearCache();
}
