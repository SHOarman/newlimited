import 'dart:convert';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';

class CreatePostRemoteDataSource {
  final ApiClient apiClient;
  PostModel? lastCreatedPost;

  CreatePostRemoteDataSource({required this.apiClient});

  Future<bool> createPost(CreatePostRequest request, String accessToken) async {
    lastCreatedPost = null;
    final response = await apiClient.createPost(request, accessToken);
    final isOk = response.statusCode == 200 || response.statusCode == 201;
    if (isOk) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['data'] is Map<String, dynamic>) {
          lastCreatedPost = PostModel.fromJson(decoded['data'] as Map<String, dynamic>);
        }
      } catch (e) {
        print("Failed to parse created post: $e");
      }
    }
    return isOk;
  }
  Future<dynamic> getMyDetails(String accessToken) async {
    return await apiClient.getMyDetails(accessToken);
  }

  Future<List<String>> getTrendingHashtags(String token) async {
    final response = await apiClient.getTrendingHashtags(token);
    if (response.statusCode == 200) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        } else if (decoded is Map && decoded['data'] is List) {
          return (decoded['data'] as List).map((e) {
            if (e is Map) {
              return e['name']?.toString() ?? e['hashtag']?.toString() ?? e['tag']?.toString() ?? '';
            }
            return e.toString();
          }).where((e) => e.isNotEmpty).toList();
        }
      } catch (e) {
        print("Failed to parse trending hashtags: $e");
      }
    }
    return [];
  }
}
