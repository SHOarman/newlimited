import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

/// App-wide singleton controller that keeps the top-bar notification bell badge
/// in sync via `GET /api/notifications/unread-count` with periodic refresh.
class NotificationBadgeController {
  NotificationBadgeController._();

  static final NotificationBadgeController instance =
      NotificationBadgeController._();

  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);
  Timer? _pollTimer;
  bool _isFetching = false;
  DateTime? _lastFetchedAt;

  void startPolling({Duration interval = const Duration(seconds: 60)}) {
    if (_pollTimer != null && _pollTimer!.isActive) {
      return;
    }
    refreshUnreadCount();
    _pollTimer = Timer.periodic(interval, (_) {
      refreshUnreadCount();
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void reset() {
    stopPolling();
    _lastFetchedAt = null;
    unreadCount.value = 0;
  }

  void setUnreadCount(int count) {
    final safe = count < 0 ? 0 : count;
    _lastFetchedAt = DateTime.now();
    if (unreadCount.value != safe) {
      unreadCount.value = safe;
    }
  }

  void decrementUnread() {
    if (unreadCount.value > 0) {
      unreadCount.value = unreadCount.value - 1;
    }
  }

  void clearUnread() {
    _lastFetchedAt = DateTime.now();
    if (unreadCount.value != 0) {
      unreadCount.value = 0;
    }
  }

  Future<void> refreshUnreadCount({bool force = false}) async {
    if (_isFetching) return;
    if (!force &&
        _lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) < const Duration(seconds: 10)) {
      return;
    }
    final token =
        getIt<AuthLocalDataSource>().cachedToken ??
        await getIt<AuthLocalDataSource>().getToken();
    if (token == null || token.isEmpty) {
      unreadCount.value = 0;
      return;
    }
    _isFetching = true;
    try {
      final count = await getIt<ApiClient>().getNotificationUnreadCount(token);
      setUnreadCount(count);
    } catch (_) {
      // Silent background poll failure; keep last known value.
    } finally {
      _isFetching = false;
    }
  }
}
