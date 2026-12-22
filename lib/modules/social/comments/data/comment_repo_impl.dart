import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/comments/data/comment_remote_ds.dart';
import 'package:limlit_new/modules/social/comments/domain/comment_repository.dart';

class CommentRepoImpl implements CommentRepository {
  final CommentRemoteDs remoteDs;
  final AuthLocalDataSource localDataSource;
  Map<String, dynamic>? _cachedUserDetails;

  // In-memory cache maps
  final Map<String, dynamic> _cachedPostComments = {};
  final Map<String, dynamic> _cachedCommentReplies = {};
  final Map<String, dynamic> _cachedCommentReactions = {};

  CommentRepoImpl({required this.remoteDs, required this.localDataSource});

  @override
  Future<dynamic> sendComment(String postId, String comment) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = await remoteDs.sendComment(accessToken, postId, comment);
      _cachedPostComments.remove(postId); // Invalidate cache
      return res;
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendStoriesComment(String storyId, String comment) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDs.sendStoriesComment(accessToken, storyId, comment);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getStoriesComments(String commentId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDs.getStoriesComments(accessToken, commentId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getPostComments(String postId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedPostComments.containsKey(postId)) {
      return _cachedPostComments[postId];
    }
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = await remoteDs.getPostComments(accessToken, postId);
      _cachedPostComments[postId] = res;
      return res;
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendCommentReply(
    String commentId,
    String postId,
    String message, {
    bool isStory = false,
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = await remoteDs.sendCommentReply(
        accessToken,
        commentId,
        postId,
        message,
        isStory: isStory,
      );
      _cachedCommentReplies.remove(commentId); // Invalidate replies cache for parent comment
      _cachedPostComments.remove(postId); // Invalidate parent comments cache to update count
      return res;
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> deleteComment(String commentId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = await remoteDs.deleteComment(accessToken, commentId);
      // Clear all comments-related caches since parent/reply structures can change
      _cachedPostComments.clear();
      _cachedCommentReplies.clear();
      _cachedCommentReactions.clear();
      return res;
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> deleteStoryComment(String storyId, String commentId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      return remoteDs.deleteStoryComment(accessToken, storyId, commentId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getCommentReplies(
    String commentId, {
    bool forceRefresh = false,
    bool isStory = false,
  }) async {
    final cacheKey = isStory ? 'story_$commentId' : commentId;
    if (!forceRefresh && _cachedCommentReplies.containsKey(cacheKey)) {
      return _cachedCommentReplies[cacheKey];
    }
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = isStory
          ? await remoteDs.apiClient.getStoryCommentReplies(accessToken, commentId)
          : await remoteDs.apiClient.getReplies(accessToken, commentId);
      _cachedCommentReplies[cacheKey] = res;
      return res;
    }
    return null;
  }

  @override
  Future<dynamic> getCommentReactions(String commentId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCommentReactions.containsKey(commentId)) {
      return _cachedCommentReactions[commentId];
    }
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      final res = await remoteDs.apiClient.getCommentReactions(accessToken, commentId);
      _cachedCommentReactions[commentId] = res;
      return res;
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>> getAuthUserDetails() async {
    if (_cachedUserDetails != null) {
      return _cachedUserDetails!;
    }

    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      try {
        final userDetails = await remoteDs.apiClient.getMyDetails(accessToken);
        _cachedUserDetails = {
          'userId': userDetails.id,
          'fullName': userDetails.fullName.isNotEmpty ? userDetails.fullName : userDetails.username,
          'username': userDetails.username,
          'profilePicture': userDetails.profilePicture,
        };
        return _cachedUserDetails!;
      } catch (e) {
        final username = await localDataSource.getUsername();
        return {
          'userId': '',
          'fullName': username ?? '',
          'username': username ?? '',
          'profilePicture': '',
        };
      }
    }
    
    final username = await localDataSource.getUsername();
    return {
      'userId': '',
      'fullName': username ?? '',
      'username': username ?? '',
      'profilePicture': '',
    };
  }

  @override
  Future<dynamic> toggleCommentLike(
    String commentId,
    bool newIsLiked, {
    bool isStory = false,
    String reaction = 'love',
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      _cachedCommentReactions.remove(commentId); // Invalidate reactions cache
      if (isStory) {
        if (newIsLiked) {
          return remoteDs.apiClient.setStoryCommentReaction(
            accessToken,
            commentId,
            reaction: reaction,
          );
        } else {
          return remoteDs.apiClient.removeStoryCommentReaction(
            accessToken,
            commentId,
          );
        }
      }
      if (newIsLiked) {
        return remoteDs.apiClient.setCommentReaction(
          accessToken,
          commentId,
          reaction: reaction,
        );
      } else {
        return remoteDs.apiClient.removeCommentReaction(accessToken, commentId);
      }
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<void> prefetchCommentsForPost(String postId) async {
    try {
      final commentsResponse = await getPostComments(postId, forceRefresh: true);
      List<dynamic> commentsList = [];
      if (commentsResponse is List) {
        commentsList = commentsResponse;
      } else if (commentsResponse is Map) {
        if (commentsResponse['comments'] != null) {
          commentsList = commentsResponse['comments'];
        } else if (commentsResponse['data'] != null && commentsResponse['data'] is List) {
          commentsList = commentsResponse['data'];
        } else if (commentsResponse.containsKey('id') || commentsResponse.containsKey('text')) {
          commentsList = [commentsResponse];
        }
      }

      // Prefetch replies and reactions for each comment concurrently, forcing fresh fetch from server
      await Future.wait(commentsList.map((c) async {
        if (c is Map && c['id'] != null) {
          final commentId = c['id'].toString();
          await Future.wait([
            getCommentReplies(commentId, forceRefresh: true),
            getCommentReactions(commentId, forceRefresh: true),
          ]);
        }
      }));
    } catch (_) {}
  }

  @override
  void clearCache() {
    _cachedPostComments.clear();
    _cachedCommentReplies.clear();
    _cachedCommentReactions.clear();
    _cachedUserDetails = null;
  }
}
