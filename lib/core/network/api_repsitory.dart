
abstract class ApiRepository {
  Future<Map<String, dynamic>> getReplies(String commentId);
  Future<Map<String, dynamic>> setCommentReaction(String commentId);
  Future<Map<String, dynamic>> removeCommentReaction(String commentId);
  Future<Map<String, dynamic>> getCommentReactions(String commentId);
  
}