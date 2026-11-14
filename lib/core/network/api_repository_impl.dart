import 'package:limlit_new/core/network/datasource.dart';
import 'package:limlit_new/core/network/api_repsitory.dart';

class ApiRepositoryImpl implements ApiRepository {
  final CommentRemoteDataSource remoteDataSource;

  ApiRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Map<String, dynamic>> getReplies(String commentId) async {
    return await remoteDataSource.getReplies(commentId);
  }

  @override
  Future<Map<String, dynamic>> setCommentReaction(String commentId) async {
    return await remoteDataSource.setCommentReaction(commentId);
  }

  @override
  Future<Map<String, dynamic>> removeCommentReaction(String commentId) async {
    return await remoteDataSource.removeCommentReaction(commentId);
  }

  @override
  Future<Map<String, dynamic>> getCommentReactions(String commentId) async {
    return await remoteDataSource.getCommentReactions(commentId);
  }
}