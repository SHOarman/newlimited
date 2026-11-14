
import 'package:limlit_new/core/network/api_client.dart';

class CommentRemoteDataSource {
  final ApiClient _apiClient;
  final String _token;

  CommentRemoteDataSource(this._apiClient, this._token);

  Future<Map<String, dynamic>> getReplies(String commentId) async {
    return await _apiClient.getReplies(_token, commentId);
  }

  Future<Map<String, dynamic>> setCommentReaction(String commentId) async {
    return await _apiClient.setCommentReaction(_token, commentId);
  }

  Future<Map<String, dynamic>> removeCommentReaction(String commentId) async {
    return await _apiClient.removeCommentReaction(_token, commentId);
  }

  Future<Map<String, dynamic>> getCommentReactions(String commentId) async {
    return await _apiClient.getCommentReactions(_token, commentId);
  }
}