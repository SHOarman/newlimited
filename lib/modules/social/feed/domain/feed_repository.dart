import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

abstract class FeedRepository {
  Future<List<PostModel>?> getFeed({int page = 1, int limit = 15});
  Future<FeedPageResult> getFeedPage({
    String tab = 'all',
    String? type,
    String? cursor,
    int limit = 15,
  });
  Future<PollModel> getFeedById(String id);
  Future<String> getUserName();
  Future<String> getUserId();
  Future<List<UserStoryGroup>?> getStories();
  Future<List<StoryModel?>> getUserStories(String userId);


  Future<dynamic> setPostReaction({
    required String postId,
    required String reaction,
  });

  Future<dynamic> removePostReaction(String postId);

  Future<dynamic> getPostReactions(String postId);


  Future<dynamic> getComments(String postId);

  Future<dynamic> getCommentReplies(String commentId);

  Future<dynamic> createComment({
    required String postId,
    required String message,
  });

  Future<dynamic> sharePost(String postId, {String caption = '', String visibility = 'public'});
  Future<dynamic> getFriendList();

  Future<dynamic> savePostById(String postId);

  Future<dynamic> unsavePostById(String postId);

  Future<dynamic> setVotOnPoll(String pollId, String optionId);

  Future<dynamic> deleteStory(String storyId);

  Future<dynamic> getAuthUserDetails();
}
