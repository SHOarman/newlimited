import 'package:get/get.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class GroupMemberPostsController extends GetxController {
  final String groupId;
  final String userId;

  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final Rxn<Map<String, dynamic>> member = Rxn<Map<String, dynamic>>();
  final RxList<PostModel> posts = <PostModel>[].obs;

  bool _disposed = false;

  GroupMemberPostsController({
    required this.groupId,
    required this.userId,
  });

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  @override
  void onClose() {
    _disposed = true;
    super.onClose();
  }

  Future<void> loadData() async {
    if (_disposed) return;
    isLoading.value = true;
    error.value = null;
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) throw Exception('Not authenticated');
      final res = await getIt<ApiClient>().getGroupMemberPosts(
        token,
        groupId,
        userId,
        page: 1,
        limit: 15,
      );
      if (_disposed) return;
      member.value = res['member'] is Map<String, dynamic>
          ? res['member'] as Map<String, dynamic>
          : null;
      posts.assignAll((res['posts'] as List<PostModel>?) ?? []);
    } catch (e) {
      if (!_disposed) error.value = e.toString();
    } finally {
      if (!_disposed) isLoading.value = false;
    }
  }

  Future<void> togglePostReaction(
    String postId,
    String reaction,
    bool isRemoving,
  ) async {
    final idx = posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;

    final oldPost = posts[idx];
    final oldReaction = oldPost.userReaction.toLowerCase();
    final target = reaction.toLowerCase();
    final newReactions = Map<String, int>.from(oldPost.reactions);
    int newLikeCount = oldPost.totalLikeCount;
    String newReaction = '';

    if (isRemoving) {
      newReaction = '';
      newLikeCount = newLikeCount > 0 ? newLikeCount - 1 : 0;
      if (oldReaction.isNotEmpty) {
        final prev = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prev > 0 ? prev - 1 : 0;
      }
    } else {
      newReaction = target;
      if (oldReaction.isNotEmpty && oldReaction != target) {
        final prev = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prev > 0 ? prev - 1 : 0;
        newReactions[target] = (newReactions[target] ?? 0) + 1;
      } else if (oldReaction.isEmpty) {
        newLikeCount += 1;
        newReactions[target] = (newReactions[target] ?? 0) + 1;
      }
    }

    posts[idx] = oldPost.copyWith(
      userReaction: newReaction,
      totalLikeCount: newLikeCount,
      reactions: newReactions,
    );
    _syncStatsToFeed(
      postId,
      userReaction: newReaction,
      totalLikeCount: newLikeCount,
      reactions: newReactions,
    );

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) throw Exception('No token');
      if (isRemoving) {
        await getIt<ApiClient>().removeReaction(token, postId);
      } else {
        await getIt<ApiClient>().setOrUpdateReaction(
          accessToken: token,
          postId: postId,
          reaction: target,
        );
      }
    } catch (_) {
      if (!_disposed) {
        final curIdx = posts.indexWhere((p) => p.id == postId);
        if (curIdx != -1) posts[curIdx] = oldPost;
      }
      _syncStatsToFeed(
        postId,
        userReaction: oldPost.userReaction,
        totalLikeCount: oldPost.totalLikeCount,
        reactions: oldPost.reactions,
      );
    }
  }

  void updatePostCommentCount(String postId, int delta) {
    final idx = posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final next = (posts[idx].totalCommentCount + delta).clamp(0, 999999);
    posts[idx] = posts[idx].copyWith(totalCommentCount: next);
    _syncStatsToFeed(postId, totalCommentCount: next);
  }

  void setPostCommentCount(String postId, int count) {
    final idx = posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    posts[idx] = posts[idx].copyWith(totalCommentCount: count);
    _syncStatsToFeed(postId, totalCommentCount: count);
  }

  void _syncStatsToFeed(
    String postId, {
    String? userReaction,
    int? totalLikeCount,
    Map<String, int>? reactions,
    int? totalCommentCount,
    int? totalShareCount,
  }) {
    final feedBloc = FeedBloc.activeInstance;
    if (feedBloc != null && !feedBloc.isClosed) {
      feedBloc.add(
        SyncPostStatsInFeed(
          postId,
          userReaction: userReaction,
          totalLikeCount: totalLikeCount,
          reactions: reactions,
          totalCommentCount: totalCommentCount,
          totalShareCount: totalShareCount,
        ),
      );
    }
  }

  Future<String?> sharePost(
    String postId, {
    String caption = '',
    String visibility = 'public',
  }) async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) return 'Not authenticated';
      final res = await getIt<ApiClient>().sharePost(
        token,
        postId,
        caption: caption,
        visibility: visibility,
      );
      if (_disposed) return null;
      int? serverShareCount;
      Map<String, dynamic>? dataMap;
      if (res is Map<String, dynamic>) {
        dataMap = res['data'] is Map<String, dynamic>
            ? res['data'] as Map<String, dynamic>
            : res;
        if (dataMap['share_count'] is num) {
          serverShareCount = (dataMap['share_count'] as num).toInt();
        }
      }
      final idx = posts.indexWhere((p) => p.id == postId);
      if (idx != -1) {
        final nextShare = serverShareCount ?? (posts[idx].totalShareCount + 1);
        posts[idx] = posts[idx].copyWith(
          totalShareCount: nextShare,
        );
        _syncStatsToFeed(postId, totalShareCount: nextShare);
      }
      if (visibility.toLowerCase() != 'private' &&
          dataMap != null &&
          (dataMap['id']?.toString().isNotEmpty ?? false)) {
        try {
          final sharedPost = PostModel.fromJson(dataMap);
          final feedBloc = FeedBloc.activeInstance;
          if (sharedPost.id.isNotEmpty && feedBloc != null && !feedBloc.isClosed) {
            feedBloc.add(PostCreated(sharedPost));
          }
        } catch (_) {}
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to share post';
    }
  }
}
