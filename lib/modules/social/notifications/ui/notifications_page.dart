import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/notifications/data/models/notification_model.dart';
import 'package:limlit_new/modules/social/notifications/notification_badge_controller.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _softPinkBg = Color(0xFFFFF5FA);
  static const Color _pageBg = Color(0xFFF6F7FB);

  final ScrollController _scrollController = ScrollController();

  final List<AppNotification> _notifications = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _isMarkingAllRead = false;
  bool _unreadOnly = false;
  int _page = 1;
  String? _errorMessage;
  String _currentUserId = '';

  final Set<String> _busyActionIds = {};
  final Set<String> _busyNavigatingIds = {};

  int get _localUnreadCount =>
      _notifications.where((n) => !n.isRead).length;

  @override
  void initState() {
    super.initState();
    _currentUserId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
    _loadCurrentUserId();
    _scrollController.addListener(_onScroll);
    _fetchNotifications(refresh: true);
  }

  Future<void> _loadCurrentUserId() async {
    if (_currentUserId.isNotEmpty) return;
    final id = await getIt<AuthLocalDataSource>().getUserId();
    if (mounted && id != null && id.isNotEmpty) {
      setState(() => _currentUserId = id);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 240 &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore) {
      _fetchNotifications(refresh: false);
    }
  }

  Future<String?> _getToken() async {
    return getIt<AuthLocalDataSource>().getToken();
  }

  Future<void> _fetchNotifications({required bool refresh}) async {
    if (refresh && _isLoading) return;
    if (!refresh && (_isLoadingMore || !_hasMore)) return;

    final targetPage = refresh ? 1 : _page + 1;
    setState(() {
      if (refresh) {
        _isLoading = true;
        _errorMessage = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().getNotifications(
        accessToken: token,
        page: targetPage,
        limit: 20,
      );
      if (!mounted) return;
      setState(() {
        if (refresh) {
          _notifications
            ..clear()
            ..addAll(res.items);
        } else {
          final existingIds = _notifications.map((e) => e.id).toSet();
          _notifications.addAll(
            res.items.where((item) => !existingIds.contains(item.id)),
          );
        }
        _page = targetPage;
        _hasMore = res.hasMore && res.items.isNotEmpty;
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = null;
      });

      if (res.unreadCount != null) {
        NotificationBadgeController.instance.setUnreadCount(res.unreadCount!);
      } else if (refresh) {
        NotificationBadgeController.instance.refreshUnreadCount();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        if (refresh && _notifications.isEmpty) {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  // ================= MARK READ / MARK ALL READ / DELETE =================

  Future<void> _markAsReadIfNeeded(AppNotification item) async {
    if (item.isRead) return;
    final idx = _notifications.indexWhere((n) => n.id == item.id);
    if (idx != -1 && mounted) {
      setState(() {
        _notifications[idx] = _notifications[idx].copyWith(
          isRead: true,
          readAt: DateTime.now(),
        );
      });
    }
    NotificationBadgeController.instance.decrementUnread();

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return;
      final serverUnread = await getIt<ApiClient>().markNotificationAsRead(
        token,
        item.id,
      );
      if (serverUnread != null) {
        NotificationBadgeController.instance.setUnreadCount(serverUnread);
      }
    } catch (_) {
      // Keep optimistic read UI; refresh count quietly.
      NotificationBadgeController.instance.refreshUnreadCount();
    }
  }

  Future<void> _markAllAsRead() async {
    if (_isMarkingAllRead) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    setState(() => _isMarkingAllRead = true);
    try {
      await getIt<ApiClient>().markAllNotificationsAsRead(token);
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        for (int i = 0; i < _notifications.length; i++) {
          if (!_notifications[i].isRead) {
            _notifications[i] = _notifications[i].copyWith(
              isRead: true,
              readAt: now,
            );
          }
        }
      });
      NotificationBadgeController.instance.clearUnread();
      Fluttertoast.showToast(msg: 'All notifications marked as read');
    } catch (e) {
      Fluttertoast.showToast(
        msg: e is ApiException ? e.message : 'Failed to mark all as read',
      );
    } finally {
      if (mounted) {
        setState(() => _isMarkingAllRead = false);
      }
    }
  }

  Future<void> _deleteNotification(AppNotification item) async {
    final removedIndex = _notifications.indexWhere((n) => n.id == item.id);
    if (removedIndex == -1) return;

    setState(() {
      _notifications.removeAt(removedIndex);
    });
    if (!item.isRead) {
      NotificationBadgeController.instance.decrementUnread();
    }

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again');
      }
      await getIt<ApiClient>().deleteNotification(token, item.id);
      NotificationBadgeController.instance.refreshUnreadCount();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final insertAt = removedIndex.clamp(0, _notifications.length);
        _notifications.insert(insertAt, item);
      });
      NotificationBadgeController.instance.refreshUnreadCount();
      Fluttertoast.showToast(
        msg: e is ApiException ? e.message : 'Failed to delete notification',
      );
    }
  }

  // ================= DIRECT INLINE ACTIONS =================

  Future<void> _handleFriendRequestAction(
    AppNotification item, {
    required bool accept,
  }) async {
    if (_busyActionIds.contains(item.id)) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    final reqId = item.friendRequestId.isNotEmpty
        ? item.friendRequestId
        : (item.entityId.isNotEmpty ? item.entityId : (item.actor?.id ?? ''));
    final actorId = item.actor?.id ?? '';
    if (reqId.isEmpty) {
      Fluttertoast.showToast(msg: 'Invalid connection request');
      return;
    }

    setState(() => _busyActionIds.add(item.id));
    try {
      if (accept) {
        await getIt<ApiClient>().sendFriendRequestAccept(
          token,
          reqId,
          actorId,
          'PUBLIC',
        );
      } else {
        await getIt<ApiClient>().sendCancleFriendRequest(token, reqId);
      }

      if (!mounted) return;
      final idx = _notifications.indexWhere((n) => n.id == item.id);
      if (idx != -1) {
        setState(() {
          _notifications[idx] = _notifications[idx].copyWith(
            friendRequestStatus: accept ? 'accepted' : 'declined',
            actorIsFollowing: accept ? true : _notifications[idx].actorIsFollowing,
          );
        });
      }

      await _markAsReadIfNeeded(item);
      ProfileBloc.clearCache();
      if (mounted) {
        try {
          context.read<FriendsBloc>().add(FetchFriendsData());
        } catch (_) {}
      }
      Fluttertoast.showToast(
        msg: accept ? 'Connection accepted' : 'Connection request declined',
      );
    } on ApiException catch (e) {
      Fluttertoast.showToast(msg: e.message);
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not update connection request');
    } finally {
      if (mounted) {
        setState(() => _busyActionIds.remove(item.id));
      }
    }
  }

  Future<void> _handleFollowBack(AppNotification item) async {
    final actorId = item.actor?.id ?? '';
    if (actorId.isEmpty || _busyActionIds.contains(item.id)) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    setState(() => _busyActionIds.add(item.id));
    try {
      await getIt<ApiClient>().sendFollowRequest(token, actorId);
      if (!mounted) return;
      setState(() {
        for (int i = 0; i < _notifications.length; i++) {
          if (_notifications[i].actor?.id == actorId) {
            _notifications[i] = _notifications[i].copyWith(
              actorIsFollowing: true,
            );
          }
        }
      });
      await _markAsReadIfNeeded(item);
      ProfileBloc.clearCache();
      FeedBloc.syncUserFollow(
        actorId,
        isFollowing: true,
        invalidateRelationshipTabs: true,
      );
      Fluttertoast.showToast(msg: 'Following ${item.actor?.displayName ?? 'user'}');
    } on ApiException catch (e) {
      Fluttertoast.showToast(msg: e.message);
    } catch (_) {
      Fluttertoast.showToast(msg: 'Failed to follow back');
    } finally {
      if (mounted) {
        setState(() => _busyActionIds.remove(item.id));
      }
    }
  }

  // ================= TAP -> MARK READ + NAVIGATE =================

  Future<void> _onNotificationTap(AppNotification item) async {
    if (_busyNavigatingIds.contains(item.id)) return;
    _markAsReadIfNeeded(item);

    final type = item.normalizedType;
    final actorId = item.actor?.id ?? '';

    // 1. Profile / Connection / Follow notifications
    if (type == 'friend_request' ||
        type == 'friend_accepted' ||
        type == 'follow') {
      final targetUserId = actorId.isNotEmpty ? actorId : item.entityId;
      if (targetUserId.isNotEmpty && mounted) {
        context.push(AppRoutes.profilePath(targetUserId));
      }
      return;
    }

    // 2. Profile Review notification -> own profile Reviews page
    if (type == 'profile_review') {
      await _openOwnReviewsPage(item.id);
      return;
    }

    // 3. Post reaction / share -> fresh GET /api/posts/{id} -> Post Details
    if (type == 'post_reaction' || type == 'post_share') {
      final targetPostId = item.targetPostId;
      if (targetPostId.isNotEmpty) {
        await _openPostDetailsById(item.id, targetPostId);
        return;
      }
    }

    // 4. Post comment / comment reply -> Post Details + auto-open comments + scroll/highlight
    if (type == 'post_comment' ||
        type == 'comment_reply' ||
        item.entityType == 'post') {
      final targetPostId = item.targetPostId;
      if (targetPostId.isNotEmpty) {
        final isCommentNotif =
            type == 'post_comment' || type == 'comment_reply';
        final targetCommentId = item.targetCommentId;
        await _openPostDetailsById(
          item.id,
          targetPostId,
          openComments: isCommentNotif,
          highlightCommentId:
              isCommentNotif && targetCommentId.isNotEmpty ? targetCommentId : null,
          parentCommentId: isCommentNotif ? item.effectiveParentCommentId : null,
        );
        return;
      }
    }

    // Fallback: open actor profile if available
    if (actorId.isNotEmpty && mounted) {
      context.push(AppRoutes.profilePath(actorId));
    }
  }

  PostModel? _findPostInMemory(String postId) {
    try {
      final feedState = context.read<FeedBloc>().state;
      if (feedState is FeedLoaded) {
        for (final p in feedState.allPosts) {
          if (p.id == postId) return p;
        }
        for (final tab in feedState.tabFeeds.values) {
          for (final p in tab.posts) {
            if (p.id == postId) return p;
          }
        }
      }
    } catch (_) {}

    try {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileLoaded && profileState.userPosts != null) {
        for (final p in profileState.userPosts!) {
          if (p != null && p.id == postId) return p;
        }
      }
    } catch (_) {}

    return null;
  }

  Future<void> _openPostDetailsById(
    String notifId,
    String postId, {
    bool openComments = false,
    String? highlightCommentId,
    String? parentCommentId,
  }) async {
    setState(() => _busyNavigatingIds.add(notifId));
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        Fluttertoast.showToast(msg: 'Please sign in again');
        return;
      }

      // Always fetch fresh post via GET /api/posts/{id} (or /api/post/{id}) so
      // Post Details shows live stats & user_interaction; fall back to memory/own posts.
      PostModel? resolved;
      try {
        resolved = await getIt<ApiClient>().getPostById(token, postId);
      } catch (_) {}

      resolved ??= _findPostInMemory(postId);

      // Fallback: check current user's own posts list (most notifications are on own posts)
      if (resolved == null && _currentUserId.isNotEmpty) {
        try {
          final ownPosts = await getIt<ApiClient>().getProfilePosts(
            accessToken: token,
            userId: _currentUserId,
            tabType: 'all',
            page: 1,
            limit: 30,
          );
          if (ownPosts != null) {
            for (final p in ownPosts.posts) {
              if (p.id == postId) {
                resolved = p;
                break;
              }
            }
          }
        } catch (_) {}
      }

      if (!mounted) return;
      if (resolved != null) {
        context.push(
          AppRoutes.postPath(resolved.id),
          extra: {
            'post': resolved,
            'openComments': openComments,
            if (highlightCommentId != null && highlightCommentId.isNotEmpty)
              'highlightCommentId': highlightCommentId,
            if (parentCommentId != null && parentCommentId.isNotEmpty)
              'parentCommentId': parentCommentId,
          },
        );
      } else if (_currentUserId.isNotEmpty) {
        context.push(
          AppRoutes.profilePath(_currentUserId, focusPostId: postId),
        );
      } else {
        Fluttertoast.showToast(msg: 'Post is no longer available');
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not open post');
    } finally {
      if (mounted) {
        setState(() => _busyNavigatingIds.remove(notifId));
      }
    }
  }

  Future<void> _openOwnReviewsPage(String notifId) async {
    ProfileModel? ownProfile;
    try {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileLoaded &&
          (_currentUserId.isEmpty || profileState.user.id == _currentUserId)) {
        ownProfile = profileState.user;
      }
    } catch (_) {}

    if (ownProfile == null) {
      setState(() => _busyNavigatingIds.add(notifId));
      try {
        ownProfile = await getIt<ProfileRepository>().getProfileData();
      } catch (_) {} finally {
        if (mounted) {
          setState(() => _busyNavigatingIds.remove(notifId));
        }
      }
    }

    if (!mounted) return;
    if (ownProfile != null && ownProfile.id.isNotEmpty) {
      final changed = await context.push<bool>(
        AppRoutes.profileReviews,
        extra: ownProfile,
      );
      if (changed == true && mounted) {
        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
      }
    } else if (_currentUserId.isNotEmpty) {
      context.push(AppRoutes.profilePath(_currentUserId));
    } else {
      Fluttertoast.showToast(msg: 'Could not open reviews');
    }
  }

  // ================= UI HELPERS =================

  Widget _buildTypeAvatarBadge(AppNotification item) {
    if (item.normalizedType == 'post_reaction') {
      final assetPath =
          notificationReactionAssetPath(item.effectiveReactionType);
      if (assetPath != null) {
        return Container(
          width: 23,
          height: 23,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFE11D48),
              size: 13,
            ),
          ),
        );
      }
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: const Color(0xFFE11D48),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.8),
        ),
        child: const Icon(
          Icons.favorite_rounded,
          color: Colors.white,
          size: 11.5,
        ),
      );
    }

    final badge = _badgeStyleForType(item.normalizedType);
    return Container(
      width: 21,
      height: 21,
      decoration: BoxDecoration(
        color: badge.bg,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.8),
      ),
      child: Icon(badge.icon, color: badge.fg, size: 11.5),
    );
  }

  ({IconData icon, Color bg, Color fg}) _badgeStyleForType(String type) {
    switch (type) {
      case 'friend_request':
        return (
          icon: Icons.person_add_alt_1_rounded,
          bg: _primaryColor,
          fg: Colors.white,
        );
      case 'friend_accepted':
        return (
          icon: Icons.how_to_reg_rounded,
          bg: const Color(0xFF059669),
          fg: Colors.white,
        );
      case 'follow':
        return (
          icon: Icons.person_add_rounded,
          bg: const Color(0xFF2563EB),
          fg: Colors.white,
        );
      case 'post_reaction':
        return (
          icon: Icons.favorite_rounded,
          bg: const Color(0xFFE11D48),
          fg: Colors.white,
        );
      case 'post_comment':
      case 'comment_reply':
        return (
          icon: Icons.chat_bubble_rounded,
          bg: const Color(0xFF7C3AED),
          fg: Colors.white,
        );
      case 'post_share':
        return (
          icon: Icons.share_rounded,
          bg: const Color(0xFF0891B2),
          fg: Colors.white,
        );
      case 'profile_review':
        return (
          icon: Icons.star_rounded,
          bg: const Color(0xFFF59E0B),
          fg: Colors.white,
        );
      default:
        return (
          icon: Icons.notifications_rounded,
          bg: _primaryColor,
          fg: Colors.white,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _unreadOnly
        ? _notifications.where((n) => !n.isRead).toList()
        : _notifications;

    return WebPageFrame(
      maxWidth: 780,
      child: Scaffold(
        backgroundColor: _pageBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _primaryColor,
              size: 21,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.home);
              }
            },
          ),
          title: ValueListenableBuilder<int>(
            valueListenable: NotificationBadgeController.instance.unreadCount,
            builder: (context, liveUnread, _) {
              final count = liveUnread > 0 ? liveUnread : _localUnreadCount;
              return Row(
                children: [
                  const Flexible(
                    child: Text(
                      'Notifications',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4F1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$count new',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 4, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                ),
              ),
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All',
                    selected: !_unreadOnly,
                    onTap: () => setState(() => _unreadOnly = false),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Unread',
                    selected: _unreadOnly,
                    onTap: () => setState(() => _unreadOnly = true),
                  ),
                  const Spacer(),
                  ValueListenableBuilder<int>(
                    valueListenable:
                        NotificationBadgeController.instance.unreadCount,
                    builder: (context, liveUnread, _) {
                      final hasUnread = liveUnread > 0 || _localUnreadCount > 0;
                      return TextButton.icon(
                        onPressed: (!hasUnread || _isMarkingAllRead)
                            ? null
                            : _markAllAsRead,
                        icon: _isMarkingAllRead
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _primaryColor,
                                ),
                              )
                            : const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text(
                          'Mark all read',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryColor,
                          disabledForegroundColor: const Color(0xFF9CA3AF),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        body: _buildBody(visibleItems),
      ),
    );
  }

  Widget _buildBody(List<AppNotification> visibleItems) {
    if (_isLoading && _notifications.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }

    if (_errorMessage != null && _notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 46,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4B5563),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () => _fetchNotifications(refresh: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (visibleItems.isEmpty) {
      return RefreshIndicator(
        color: _primaryColor,
        onRefresh: () => _fetchNotifications(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 60),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFE4F1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 34,
                      color: _primaryColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _unreadOnly
                        ? 'All caught up!'
                        : 'No notifications yet',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _unreadOnly
                        ? 'You have no unread notifications right now.'
                        : 'When someone interacts with your profile or posts, you will see it here.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: () => _fetchNotifications(refresh: true),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        itemCount: visibleItems.length + (_isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index >= visibleItems.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  color: _primaryColor,
                  strokeWidth: 2.4,
                ),
              ),
            );
          }
          return _buildDismissibleCard(visibleItems[index]);
        },
      ),
    );
  }

  Widget _buildDismissibleCard(AppNotification item) {
    return Dismissible(
      key: ValueKey('notif_${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
            SizedBox(width: 6),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) => _deleteNotification(item),
      child: _buildNotificationCard(item),
    );
  }

  Widget _buildNotificationCard(AppNotification item) {
    final actor = item.actor;
    final actorName = actor?.displayName ?? '';
    final avatarUrl = actor?.profilePicture ?? '';
    final isVerified = actor?.isVerified == true;
    final isBusyAction = _busyActionIds.contains(item.id);
    final isNavigating = _busyNavigatingIds.contains(item.id);
    final timeText =
        item.createdAt != null ? formatShortTimeAgo(item.createdAt!) : '';

    // Avoid duplicating actor name if backend message already starts with it
    String bodyText = item.message;
    if (actorName.isNotEmpty &&
        bodyText.toLowerCase().startsWith(actorName.toLowerCase())) {
      bodyText = bodyText.substring(actorName.length).trimLeft();
    }
    if (bodyText.isEmpty && item.title.isNotEmpty) {
      bodyText = item.title;
    }

    final snippet = item.effectiveCommentSnippet;
    final showMetadataSnippet = snippet.isNotEmpty &&
        !item.message.toLowerCase().contains(snippet.toLowerCase()) &&
        (item.normalizedType == 'post_comment' ||
            item.normalizedType == 'comment_reply' ||
            item.normalizedType == 'profile_review');

    final isSelfActor =
        _currentUserId.isNotEmpty && actor?.id == _currentUserId;

    return Material(
      color: item.isRead ? Colors.white : _softPinkBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.isRead
              ? const Color(0xFFE5E7EB)
              : _primaryColor.withValues(alpha: 0.24),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _onNotificationTap(item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Actor Avatar + Type Badge
              GestureDetector(
                onTap: (actor != null && actor.id.isNotEmpty)
                    ? () => context.push(AppRoutes.profilePath(actor.id))
                    : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFFF3F4F6),
                      backgroundImage: avatarUrl.isNotEmpty
                          ? CachedNetworkImageProvider(avatarUrl)
                          : null,
                      child: avatarUrl.isEmpty
                          ? const Icon(
                              Icons.person_rounded,
                              color: Color(0xFF9CA3AF),
                              size: 24,
                            )
                          : null,
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: _buildTypeAvatarBadge(item),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Message, Metadata, Time & Inline Actions
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 13.8,
                          height: 1.38,
                          color: Color(0xFF1F2937),
                        ),
                        children: [
                          if (actorName.isNotEmpty)
                            TextSpan(
                              text: actorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                          if (actorName.isNotEmpty && isVerified)
                            const WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: VerifiedBadge(size: 15),
                              ),
                            ),
                          if (bodyText.isNotEmpty)
                            TextSpan(
                              text: actorName.isNotEmpty
                                  ? ' $bodyText'
                                  : bodyText,
                              style: TextStyle(
                                fontWeight: item.isRead
                                    ? FontWeight.w400
                                    : FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (showMetadataSnippet) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: item.isRead
                              ? const Color(0xFFF9FAFB)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Text(
                          snippet,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF4B5563),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                    if (timeText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            timeText,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: item.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              color: item.isRead
                                  ? const Color(0xFF6B7280)
                                  : _primaryColor,
                            ),
                          ),
                          if (isNavigating) ...[
                            const SizedBox(width: 8),
                            const SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: _primaryColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],

                    // Inline Accept / Decline for pending friend_request
                    if (item.isPendingFriendRequest && !isSelfActor) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _NotifInlineButton(
                            label: 'Accept',
                            icon: Icons.check_rounded,
                            filled: true,
                            busy: isBusyAction,
                            onTap: () => _handleFriendRequestAction(
                              item,
                              accept: true,
                            ),
                          ),
                          _NotifInlineButton(
                            label: 'Decline',
                            icon: Icons.close_rounded,
                            filled: false,
                            busy: isBusyAction,
                            onTap: () => _handleFriendRequestAction(
                              item,
                              accept: false,
                            ),
                          ),
                        ],
                      ),
                    ] else if (item.normalizedType == 'friend_request' &&
                        (item.normalizedFriendRequestStatus == 'accepted' ||
                            item.normalizedFriendRequestStatus == 'declined')) ...[
                      const SizedBox(height: 8),
                      _StatusChip(
                        label: item.normalizedFriendRequestStatus == 'accepted'
                            ? 'Connection accepted'
                            : 'Request declined',
                        isPositive:
                            item.normalizedFriendRequestStatus == 'accepted',
                      ),
                    ],

                    // Inline Follow Back for follow notifications
                    if (item.canFollowBack && !isSelfActor) ...[
                      const SizedBox(height: 10),
                      _NotifInlineButton(
                        label: 'Follow Back',
                        icon: Icons.person_add_alt_1_rounded,
                        filled: true,
                        busy: isBusyAction,
                        onTap: () => _handleFollowBack(item),
                      ),
                    ] else if (item.normalizedType == 'follow' &&
                        item.actorIsFollowing &&
                        !isSelfActor) ...[
                      const SizedBox(height: 8),
                      const _StatusChip(label: 'Following', isPositive: true),
                    ],
                  ],
                ),
              ),

              if (item.postThumbnail.isNotEmpty) ...[
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: item.postThumbnail,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ],

              // Unread dot + overflow menu (Mark Read / Delete)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!item.isRead)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(right: 2),
                          decoration: const BoxDecoration(
                            color: _primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      PopupMenuButton<String>(
                        tooltip: 'Notification options',
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          size: 19,
                          color: Color(0xFF6B7280),
                        ),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: (value) {
                          if (value == 'read') {
                            _markAsReadIfNeeded(item);
                          } else if (value == 'delete') {
                            _deleteNotification(item);
                          }
                        },
                        itemBuilder: (_) => [
                          if (!item.isRead)
                            const PopupMenuItem(
                              value: 'read',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.mark_email_read_outlined,
                                    size: 18,
                                    color: Color(0xFF374151),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Mark as read',
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: Color(0xFFDC2626),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFF50083);
    return Material(
      color: selected ? const Color(0xFFFFE4F1) : const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? primary : const Color(0xFF4B5563),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotifInlineButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final bool busy;
  final VoidCallback onTap;

  const _NotifInlineButton({
    required this.label,
    required this.icon,
    required this.filled,
    this.busy = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFF50083);
    return Material(
      color: filled ? primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: filled
            ? BorderSide.none
            : const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: filled ? Colors.white : const Color(0xFF374151),
                  ),
                )
              else
                Icon(
                  icon,
                  size: 15,
                  color: filled ? Colors.white : const Color(0xFF374151),
                ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: filled ? Colors.white : const Color(0xFF374151),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool isPositive;

  const _StatusChip({required this.label, required this.isPositive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPositive
            ? const Color(0xFFECFDF5)
            : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isPositive
              ? const Color(0xFF059669)
              : const Color(0xFF6B7280),
        ),
      ),
    );
  }
}
