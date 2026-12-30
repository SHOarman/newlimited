String _cleanText(dynamic value) {
  if (value == null) return '';
  final s = value.toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return '';
  return s;
}

String _cleanUuid(dynamic value) {
  final s = _cleanText(value);
  if (s == '00000000-0000-0000-0000-000000000000') return '';
  return s;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

class NotificationActor {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final bool isVerified;

  const NotificationActor({
    this.id = '',
    this.fullName = '',
    this.username = '',
    this.profilePicture = '',
    this.isVerified = false,
  });

  String get displayName =>
      fullName.isNotEmpty ? fullName : (username.isNotEmpty ? username : 'Someone');

  factory NotificationActor.fromJson(Map<String, dynamic> json) {
    return NotificationActor(
      id: _cleanUuid(json['id'] ?? json['user_id']),
      fullName: _cleanText(json['full_name'] ?? json['name']),
      username: _cleanText(json['username'] ?? json['handle']),
      profilePicture: _cleanText(
        json['profile_picture'] ?? json['avatar_url'] ?? json['avatar'],
      ),
      isVerified: json['is_verified'] == true,
    );
  }
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String message;
  final String entityType;
  final String entityId;
  final String referenceId;
  final String metadata;
  final NotificationActor? actor;
  final bool actorIsFollowing;
  final String friendRequestId;
  final String friendRequestStatus; // 'pending' | 'accepted' | 'declined' | ''
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  const AppNotification({
    this.id = '',
    this.type = '',
    this.title = '',
    this.message = '',
    this.entityType = '',
    this.entityId = '',
    this.referenceId = '',
    this.metadata = '',
    this.actor,
    this.actorIsFollowing = false,
    this.friendRequestId = '',
    this.friendRequestStatus = '',
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  String get normalizedType => type.trim().toLowerCase();

  String get normalizedFriendRequestStatus =>
      friendRequestStatus.trim().toLowerCase();

  bool get isPendingFriendRequest =>
      normalizedType == 'friend_request' &&
      normalizedFriendRequestStatus == 'pending';

  bool get canFollowBack =>
      normalizedType == 'follow' &&
      !actorIsFollowing &&
      (actor?.id.isNotEmpty == true);

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final actorMap = json['actor'] is Map<String, dynamic>
        ? json['actor'] as Map<String, dynamic>
        : (json['sender'] is Map<String, dynamic>
            ? json['sender'] as Map<String, dynamic>
            : null);

    final rawCreated = _cleanText(json['created_at'] ?? json['createdAt']);
    final rawReadAt = _cleanText(json['read_at'] ?? json['readAt']);

    return AppNotification(
      id: _cleanUuid(json['id']),
      type: _cleanText(json['type']).toLowerCase(),
      title: _cleanText(json['title']),
      message: _cleanText(json['message'] ?? json['body']),
      entityType: _cleanText(json['entity_type'] ?? json['entityType']).toLowerCase(),
      entityId: _cleanUuid(json['entity_id'] ?? json['entityId']),
      referenceId: _cleanUuid(json['reference_id'] ?? json['referenceId']),
      metadata: _cleanText(json['metadata']),
      actor: actorMap != null ? NotificationActor.fromJson(actorMap) : null,
      actorIsFollowing: json['actor_is_following'] == true ||
          json['is_following'] == true,
      friendRequestId: _cleanUuid(
        json['friend_request_id'] ?? json['friendRequestId'],
      ),
      friendRequestStatus: _cleanText(
        json['friend_request_status'] ?? json['friendRequestStatus'],
      ).toLowerCase(),
      isRead: json['is_read'] == true || json['isRead'] == true,
      readAt: rawReadAt.isNotEmpty ? DateTime.tryParse(rawReadAt) : null,
      createdAt: rawCreated.isNotEmpty ? DateTime.tryParse(rawCreated) : null,
    );
  }

  AppNotification copyWith({
    String? id,
    String? type,
    String? title,
    String? message,
    String? entityType,
    String? entityId,
    String? referenceId,
    String? metadata,
    NotificationActor? actor,
    bool? actorIsFollowing,
    String? friendRequestId,
    String? friendRequestStatus,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      referenceId: referenceId ?? this.referenceId,
      metadata: metadata ?? this.metadata,
      actor: actor ?? this.actor,
      actorIsFollowing: actorIsFollowing ?? this.actorIsFollowing,
      friendRequestId: friendRequestId ?? this.friendRequestId,
      friendRequestStatus: friendRequestStatus ?? this.friendRequestStatus,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NotificationsPageResult {
  final List<AppNotification> items;
  final int page;
  final int limit;
  final int total;
  final int? unreadCount;
  final bool hasMore;

  const NotificationsPageResult({
    required this.items,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.unreadCount,
    this.hasMore = false,
  });

  factory NotificationsPageResult.fromJson(
    Map<String, dynamic> body, {
    required int page,
    required int limit,
  }) {
    final rawList = _extractList(body);
    final items = rawList
        .map(AppNotification.fromJson)
        .where((n) => n.id.isNotEmpty)
        .toList();

    final paging = body['pagination'] is Map<String, dynamic>
        ? body['pagination'] as Map<String, dynamic>
        : (body['meta'] is Map<String, dynamic>
            ? body['meta'] as Map<String, dynamic>
            : null);

    int total = 0;
    for (final raw in [
      body['total'],
      body['total_count'],
      paging?['total'],
      paging?['total_count'],
    ]) {
      if (raw is num) {
        total = raw.toInt();
        break;
      }
    }

    int? unreadCount;
    for (final raw in [
      body['unread_count'],
      paging?['unread_count'],
      (body['data'] is Map ? (body['data'] as Map)['unread_count'] : null),
    ]) {
      if (raw is num) {
        unreadCount = raw.toInt();
        break;
      }
    }

    bool? explicitHasMore;
    for (final raw in [
      body['has_next_page'],
      body['has_more'],
      paging?['has_next_page'],
      paging?['has_more'],
    ]) {
      if (raw is bool) {
        explicitHasMore = raw;
        break;
      }
    }

    if (explicitHasMore == null) {
      final totalPages = _parseInt(body['total_pages'] ?? paging?['total_pages']);
      if (totalPages > 0) {
        explicitHasMore = page < totalPages;
      }
    }

    final hasMore = explicitHasMore ??
        (total > 0 ? (page * limit) < total : items.length >= limit);

    return NotificationsPageResult(
      items: items,
      page: page,
      limit: limit,
      total: total > 0 ? total : items.length,
      unreadCount: unreadCount,
      hasMore: hasMore,
    );
  }

  static List<Map<String, dynamic>> _extractList(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    if (data is Map<String, dynamic>) {
      for (final key in ['notifications', 'items', 'data', 'results']) {
        final v = data[key];
        if (v is List) {
          return v.whereType<Map<String, dynamic>>().toList();
        }
      }
    }
    for (final key in ['notifications', 'items', 'results']) {
      final v = body[key];
      if (v is List) {
        return v.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }
}
