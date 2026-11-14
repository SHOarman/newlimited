import 'dart:convert';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';

class CreatePostRemoteDataSource {
  final ApiClient apiClient;
  CreatePostRemoteDataSource({required this.apiClient});

  Future<bool> createPost(CreatePostRequest request, String accessToken) async {

    final response = await apiClient.createPost(request, accessToken);
    return response.statusCode ==
        200;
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
