import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

abstract class StoryRepository {
  Future<List<String>> fetchStories();
  Future<dynamic> fetchStoryDetails(String storyId);
  Future<dynamic> createStory({
    required String filePath,
    List<String>? filePaths,
    required String textMetadata,
  });

  Future<dynamic> deleteStory(String storyId);
  Future<dynamic> sendReaction(String storyId, String reaction);

  Future<dynamic> deleteStoryReaction(String storyId);

  Future<dynamic> sendFollowRequest(String userId);

  Future<dynamic> sendUnfollowRequest(String userId);

  Future<dynamic> sharePost(String storyId);

  Future<dynamic> getFriendList();

  Future<dynamic> markStoryViewed(String storyId, String viewerId);
  Future<List<dynamic>> getStoryViewers(String storyId);
  Future<List<StoryModel>> getUserStories(String userId);
  Future<List<Map<String, dynamic>>> getStoryReactions(String storyId);
}
