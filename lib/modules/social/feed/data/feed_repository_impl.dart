import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/feed_remote_datasource.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

class FeedRepositoryImpl implements FeedRepository {
  final FeedRemoteDatasource remoteDatasource;
  final AuthLocalDataSource localDataSource;

  FeedRepositoryImpl({
    required this.remoteDatasource,
    required this.localDataSource,
  });

  @override
  Future<List<PostModel>?> getFeed({int page = 1, int limit = 15}) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDatasource.getFeed(accessToken, page: page, limit: limit);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<FeedPageResult> getFeedPage({
    String tab = 'all',
    String? type,
    String? cursor,
    int limit = 15,
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDatasource.getFeedPage(
        accessToken,
        tab: tab,
        type: type,
        cursor: cursor,
        limit: limit,
      );
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<PollModel> getFeedById(String id) {
    throw UnimplementedError();
  }

  @override
  Future<String> getUserId() async {
    final userId = await localDataSource.getUserId();
    if (userId != null) {
      return userId;
    } else {
      localDataSource.clearAll();
      throw Exception('No user ID found');
    }
  }

  @override
  Future<String> getUserName() async {
    final userName = await localDataSource.getUsername();
    if (userName != null) {
      return userName;
    } else {
      localDataSource.clearAll();
      throw Exception('No user name found');
    }
  }

  @override
  Future<List<UserStoryGroup>?> getStories() async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDatasource.getStories(accessToken);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<StoryModel?>> getUserStories(String userId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.getUserStories(token, userId);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }


  @override
  Future<dynamic> setPostReaction({
    required String postId,
    required String reaction,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.setPostReaction(token, postId, reaction);
    }else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> removePostReaction(String postId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.removePostReaction(token, postId);
    }else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
    
  }

  @override
  Future<dynamic> getPostReactions(String postId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.getPostReactions(token, postId);
    }else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
    
  }


  @override
  Future<dynamic> getComments(String postId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.getComments(token, postId);
    }
    throw Exception('No access token found');
  }

  @override
  Future<dynamic> getCommentReplies(String commentId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.getCommentReplies(token, commentId);
    }
    throw Exception('No access token found');
  }

  @override
  Future<dynamic> createComment({
    required String postId,
    required String message,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.createComment(token, postId, message);
    }
    throw Exception('No access token found');
  }


  @override
  Future<dynamic> sharePost(String postId, {String caption = '', String visibility = 'public'}) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.sharePost(token, postId, caption: caption, visibility: visibility);
    }
    throw Exception('No access token found');
  }

  @override
  Future<dynamic> getFriendList() async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDatasource.getFriedList(accessToken);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> savePostById(String postId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.savePostById(token, postId);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> unsavePostById(String postId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.unsavePostById(token, postId);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> setVotOnPoll(String pollId, String optionId) async {
    // TODO: implement setVotOnPoll
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.setVotOnPoll(token, pollId, optionId);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> deleteStory(String storyId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDatasource.deleteStory(token, storyId);
    } else {
      localDataSource.clearAll();
      throw Exception('No access token found');
    }
  }
  
  @override
  Future<dynamic> getAuthUserDetails() async{
    final token = await localDataSource.getToken();
    if (token != null){
      return remoteDatasource.getMyDetails(token);
    }else {
      localDataSource.clearAll();
      throw Exception("No access token found");
    }
  }

  
}
