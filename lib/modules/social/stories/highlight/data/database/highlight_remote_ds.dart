import 'package:limlit_new/core/network/api_client.dart';

class HighlightRemoteDataSource {
  final ApiClient apiClient;

  HighlightRemoteDataSource(this.apiClient);

  /// 1. Fetch Highlight Details from the real API
  Future<Map<String, dynamic>> fetchHighlightDetails({
    required String accessToken,
    required String highlightId,
  }) async {
    try {
      final response = await apiClient.getHighlightDetails(
        accessToken,
        highlightId,
      );
      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception(
        "RemoteDataSource: Failed to fetch highlight details: $e",
      );
    }
  }

  /// 2. Create a New Highlight on the real API
  Future<Map<String, dynamic>> createHighlight({
    required String accessToken,
    required String title,
    required String coverStoryId,
    required bool isPublic,
    required List<String> storyIds,
  }) async {
    try {
      final response = await apiClient.createStoryHighlight(
        accessToken: accessToken,
        title: title,
        coverStoryId: coverStoryId,
        isPublic: isPublic,
        storyIds: storyIds,
      );
      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("RemoteDataSource: Failed to create highlight: $e");
    }
  }

  /// 3. Update an Existing Highlight on the real API
  Future<Map<String, dynamic>> updateHighlight({
    required String accessToken,
    required String highlightId,
    required String title,
    required String coverStoryId,
    required bool isPublic,
    required List<String> storyIds,
  }) async {
    try {
      final response = await apiClient.updateStoryHighlight(
        accessToken: accessToken,
        highlightId: highlightId,
        title: title,
        coverStoryId: coverStoryId,
        isPublic: isPublic,
        storyIds: storyIds,
      );
      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("RemoteDataSource: Failed to update highlight: $e");
    }
  }

  /// 4. Delete a Highlight on the real API
  Future<bool> deleteHighlight({
    required String accessToken,
    required String highlightId,
  }) async {
    try {
      return await apiClient.deleteStoryHighlight(accessToken, highlightId);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("RemoteDataSource: Failed to delete highlight: $e");
    }
  }
}
