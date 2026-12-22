import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';

class GroupDetailController extends GetxController {
  static UserDetails? cachedCurrentUser;

  final GroupModel initialGroup;
  final VoidCallback? onInitialBlocFetch;

  late final Rx<GroupModel> group;
  final RxList<GroupMemberModel> members = <GroupMemberModel>[].obs;
  final RxBool isLoadingMembers = false.obs;
  final RxList<PostModel> groupPosts = <PostModel>[].obs;
  final RxBool isLoadingPosts = false.obs;
  final RxBool isPrivateForbidden = false.obs;
  final RxInt pendingCount = 0.obs;
  final RxList<PostModel> pendingPosts = <PostModel>[].obs;
  final RxBool isLoadingPending = false.obs;
  final RxBool canModerate = false.obs;
  final RxString pendingStatusFilter = 'pending'.obs;
  final Rxn<UserDetails> currentUser = Rxn<UserDetails>(cachedCurrentUser);

  bool _disposed = false;

  GroupDetailController({
    required this.initialGroup,
    this.onInitialBlocFetch,
  }) {
    group = initialGroup.obs;
  }

  String get currentUserId => getIt<AuthLocalDataSource>().getUserIdSync() ?? '';

  bool isOwner(GroupModel g) {
    if (g.isUserOwner) return true;
    if (currentUserId.isEmpty) return false;
    return g.ownerId == currentUserId;
  }

  bool isMember(GroupModel g) {
    if (isOwner(g) || g.isMember) return true;
    if (currentUserId.isEmpty) return false;
    return members.any((m) => m.userId == currentUserId);
  }

  bool isModerator(GroupModel g) {
    if (isOwner(g)) return true;
    final r = g.myRole.toLowerCase();
    return r == 'admin' || r == 'moderator';
  }

  @override
  void onInit() {
    super.onInit();
    onInitialBlocFetch?.call();
    fetchGroupPosts();
    if (isModerator(group.value)) {
      fetchPendingPosts();
    }
    loadCurrentUser();
  }

  @override
  void onClose() {
    _disposed = true;
    super.onClose();
  }

  Future<void> loadCurrentUser() async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final me = await getIt<ApiClient>().getMyDetails(token);
        cachedCurrentUser = me;
        if (!_disposed) currentUser.value = me;
      }
    } catch (e) {
      debugPrint("GroupDetailController loadCurrentUser error: $e");
    }
  }

  Future<void> fetchGroupPosts() async {
    if (_disposed) return;
    isLoadingPosts.value = true;
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final res = await getIt<ApiClient>().getGroupPostsPage(
          token,
          group.value.id,
          page: 1,
          limit: 15,
        );
        if (_disposed) return;

        if (res['forbidden'] == true) {
          isPrivateForbidden.value = true;
          groupPosts.clear();
          return;
        }

        isPrivateForbidden.value = false;
        if (res['pending_count'] is num) {
          pendingCount.value = (res['pending_count'] as num).toInt();
        }

        if (res['group'] is Map<String, dynamic>) {
          final parsedGroup =
              GroupModel.fromJson(res['group'] as Map<String, dynamic>);
          if (parsedGroup.id.isNotEmpty) {
            group.value = group.value.copyWith(
              membersCount: parsedGroup.membersCount,
              allowPostApproval: parsedGroup.allowPostApproval,
              isOwner: parsedGroup.isOwner,
              isMember: parsedGroup.isMember,
              myRole: parsedGroup.myRole,
              canJoin: parsedGroup.canJoin,
              canLeave: parsedGroup.canLeave,
            );
            final feedBloc = FeedBloc.activeInstance;
            if (feedBloc != null && !feedBloc.isClosed) {
              feedBloc.add(
                SyncGroupMembershipInFeed(
                  parsedGroup.id,
                  isMember: parsedGroup.isOwner || parsedGroup.isMember,
                ),
              );
            }
          }
        }

        groupPosts.assignAll((res['posts'] as List<PostModel>?) ?? []);

        if (isModerator(group.value) && pendingPosts.isEmpty && !isLoadingPending.value) {
          fetchPendingPosts();
        }
      }
    } catch (e) {
      debugPrint("Error fetching group posts: $e");
    } finally {
      if (!_disposed) isLoadingPosts.value = false;
    }
  }

  Future<void> fetchPendingPosts({String? status}) async {
    if (_disposed) return;
    final targetStatus = status ?? pendingStatusFilter.value;
    if (status != null) pendingStatusFilter.value = status;
    isLoadingPending.value = true;
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final res = await getIt<ApiClient>().getGroupPendingPosts(
          token,
          group.value.id,
          status: targetStatus,
          page: 1,
          limit: 15,
        );
        if (_disposed) return;
        final posts = (res['posts'] as List<PostModel>?) ?? [];
        canModerate.value = res['can_moderate'] == true;
        pendingPosts.assignAll(posts);
        if (targetStatus == 'pending') {
          pendingCount.value = (res['total_count'] is num)
              ? (res['total_count'] as num).toInt()
              : posts.length;
        }
      }
    } catch (e) {
      debugPrint("Error fetching pending posts: $e");
    } finally {
      if (!_disposed) isLoadingPending.value = false;
    }
  }

  Future<bool> approvePendingPost(PostModel post) async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) return false;
      await getIt<ApiClient>().approveGroupPost(token, group.value.id, post.id);
      if (_disposed) return true;
      pendingPosts.removeWhere((p) => p.id == post.id);
      if (pendingCount.value > 0) pendingCount.value -= 1;
      fetchGroupPosts();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rejectPendingPost(PostModel post, {String? reason}) async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) return false;
      await getIt<ApiClient>().rejectGroupPost(
        token,
        group.value.id,
        post.id,
        reason: reason,
      );
      if (_disposed) return true;
      pendingPosts.removeWhere((p) => p.id == post.id);
      if (pendingCount.value > 0) pendingCount.value -= 1;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool?> togglePinPost(PostModel post) async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) return null;
      final nextPinned = !post.isPinned;
      await getIt<ApiClient>()
          .pinGroupPost(token, group.value.id, post.id, pinned: nextPinned);
      if (_disposed) return nextPinned;
      final updated = groupPosts
          .map((p) => p.id == post.id ? p.copyWith(isPinned: nextPinned) : p)
          .toList()
        ..sort((a, b) {
          if (a.isPinned == b.isPinned) return 0;
          return a.isPinned ? -1 : 1;
        });
      groupPosts.assignAll(updated);
      return nextPinned;
    } catch (_) {
      return null;
    }
  }

  void handleCreatedPostResult(dynamic result) {
    if (_disposed) return;
    if (result is Map && result['pending'] == true) {
      pendingCount.value += 1;
      fetchPendingPosts(status: 'pending');
    } else if (result is PostModel) {
      groupPosts.removeWhere((p) => p.id == result.id);
      groupPosts.insert(0, result);
    }
  }

  Future<void> togglePostReaction(
    String postId,
    String reaction,
    bool isRemoving,
  ) async {
    final idx = groupPosts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;

    final oldPost = groupPosts[idx];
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

    groupPosts[idx] = oldPost.copyWith(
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
        final curIdx = groupPosts.indexWhere((p) => p.id == postId);
        if (curIdx != -1) groupPosts[curIdx] = oldPost;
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
    final idx = groupPosts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final next = (groupPosts[idx].totalCommentCount + delta).clamp(0, 999999);
    groupPosts[idx] = groupPosts[idx].copyWith(totalCommentCount: next);
    _syncStatsToFeed(postId, totalCommentCount: next);
  }

  void setPostCommentCount(String postId, int count) {
    final idx = groupPosts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    groupPosts[idx] = groupPosts[idx].copyWith(totalCommentCount: count);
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

  Future<String?> shareGroupPost(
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
      final idx = groupPosts.indexWhere((p) => p.id == postId);
      if (idx != -1) {
        final nextShare = serverShareCount ?? (groupPosts[idx].totalShareCount + 1);
        groupPosts[idx] = groupPosts[idx].copyWith(
          totalShareCount: nextShare,
        );
        _syncStatsToFeed(postId, totalShareCount: nextShare);
      }
      // Prepend newly created share post to Home Feed (same as Feed share)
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
      debugPrint("shareGroupPost ApiException: ${e.message}");
      return e.message;
    } catch (e) {
      debugPrint("shareGroupPost error: $e");
      return 'Failed to share post';
    }
  }
}
