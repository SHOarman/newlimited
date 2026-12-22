import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/stories/data/database/story_remote_ds.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/domain/story_repository.dart';

class StoryRepoImpl extends StoryRepository {
  final AuthLocalDataSource localDataSource;
  final StoryRemoteDataSource remoteDataSource;
  StoryRepoImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });
  @override
  Future<List<String>> fetchStories() {
    // TODO: implement fetchStories
    throw UnimplementedError();
  }

  @override
  Future<dynamic> fetchStoryDetails(String storyId) {
    // TODO: implement fetchStoryDetails
    throw UnimplementedError();
  }

  @override
  Future<void> createStory({
    required String filePath,
    List<String>? filePaths,
    required String textMetadata,
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      await remoteDataSource.createStory(
        accessToken: accessToken,
        filePath: filePath,
        filePaths: filePaths,
        textMetadata: textMetadata,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> deleteStory(String storyId) async {
    // TODO: implement deleteStory
    throw UnimplementedError();
  }

  @override
  Future<dynamic> sendReaction(String storyId, String reaction) async {
    // TODO: implement sendReaction
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.sendReaction(accessToken, storyId, reaction);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> deleteStoryReaction(String storyId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.deleteStoryReaction(
        accessToken: accessToken,
        storyId: storyId,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendFollowRequest(String userId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.sendFollowRequest(accessToken, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendUnfollowRequest(String userId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.sendUnfollowRequest(accessToken, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sharePost(String storyId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.shareStory(accessToken, storyId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getFriendList() async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.getFriedList(accessToken);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> markStoryViewed(String storyId, String viewerId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.markStoryViewed(accessToken, storyId, viewerId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<dynamic>> getStoryViewers(String storyId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.getStoryViewers(accessToken, storyId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<StoryModel>> getUserStories(String userId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.getUserStories(accessToken, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getStoryReactions(String storyId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDataSource.getStoryReactions(accessToken, storyId);
    } else {
      throw Exception('No access token found');
    }
  }
}
