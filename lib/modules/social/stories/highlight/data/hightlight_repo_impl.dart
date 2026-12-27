import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/database/highlight_remote_ds.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';

class HighlightRepositoryImpl implements HighlightRepository {
  final AuthLocalDataSource localDataSource;
  final HighlightRemoteDataSource remoteDataSource;

  HighlightRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<StoryHighlight> fetchHighlightDetails(String id) async {
    // Implementation for fetching highlight details
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource
          .fetchHighlightDetails(accessToken: accessToken, highlightId: id)
          .then((data) => StoryHighlight.fromJson(data['data'] ?? data));
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> createHighlight(
    String title,
    List<String> storyIds, {
    String? coverStoryId,
    bool isPublic = true,
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final resolvedCoverId = (coverStoryId != null && coverStoryId.trim().isNotEmpty)
          ? coverStoryId.trim()
          : (storyIds.isNotEmpty ? storyIds.first : '');
      return remoteDataSource.createHighlight(
        accessToken: accessToken,
        title: title,
        coverStoryId: resolvedCoverId,
        isPublic: isPublic,
        storyIds: storyIds,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<void> updateHighlight(String highlightId, String title, List<String> storyIds) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      await remoteDataSource.updateHighlight(
        accessToken: accessToken,
        highlightId: highlightId,
        title: title,
        coverStoryId: storyIds.isNotEmpty ? storyIds.first : '',
        isPublic: false,
        storyIds: storyIds,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<bool> deleteHighlight(String highlightId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.deleteHighlight(
        accessToken: accessToken,
        highlightId: highlightId,
      );
    } else {
      throw Exception('No access token found');
    }
  }
}
