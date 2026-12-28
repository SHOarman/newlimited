class Friend {
  final String id;
  final String name;
  final String username;
  final String avatarUrl;
  final bool isOnline;
  final String friendshipStatus;
  final String userId;
  final String friendId;
  final bool isVerified;
  final String nestedUserId;

  Friend({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.isOnline,
    required this.friendshipStatus,
    required this.userId,
    required this.friendId,
    required this.isVerified,
    this.nestedUserId = '',
  });

  /// Resolves the actual user UUID for navigating to ProfilePage, regardless of
  /// whether the backend returns a nested `user` object or flat friendship DTO.
  String resolveProfileUserId({String? listOwnerId}) {
    if (nestedUserId.trim().isNotEmpty) return nestedUserId.trim();
    final owner = listOwnerId?.trim() ?? '';
    if (owner.isNotEmpty) {
      if (userId.trim() == owner &&
          friendId.trim().isNotEmpty &&
          friendId.trim() != owner) {
        return friendId.trim();
      }
      if (friendId.trim() == owner &&
          userId.trim().isNotEmpty &&
          userId.trim() != owner) {
        return userId.trim();
      }
    }
    if (id.trim().isNotEmpty) return id.trim();
    if (friendId.trim().isNotEmpty) return friendId.trim();
    return userId.trim();
  }

  /// Empty / placeholder constructor
  Friend.empty()
    : id = '',
      name = '',
      username = '',
      avatarUrl = '',
      isOnline = false,
      friendshipStatus = '',
      userId = '',
      friendId = '',
      isVerified = false,
      nestedUserId = '';

  factory Friend.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['friend'] is Map<String, dynamic>
            ? json['friend'] as Map<String, dynamic>
            : null);

    final nestedId = userMap?['id']?.toString() ?? '';
    final resolvedName = (userMap?['full_name'] ??
            userMap?['name'] ??
            json['full_name'] ??
            json['name'] ??
            '')
        .toString();
    final resolvedUsername =
        (userMap?['username'] ?? json['username'] ?? '').toString();
    final resolvedAvatar = (userMap?['profile_picture'] ??
            userMap?['avatar_url'] ??
            userMap?['avatar'] ??
            json['avatar_url'] ??
            json['profile_picture'] ??
            '')
        .toString();

    return Friend(
      id: (json['id'] ?? nestedId).toString(),
      name: resolvedName,
      username: resolvedUsername,
      avatarUrl: resolvedAvatar,
      isOnline: json['is_online'] == true || userMap?['is_online'] == true,
      friendshipStatus:
          (json['friendship_status'] ?? json['status'] ?? '').toString(),
      userId: (json['user_id'] ?? nestedId).toString(),
      friendId: (json['friend_id'] ?? '').toString(),
      isVerified:
          userMap?['is_verified'] == true || json['is_verified'] == true,
      nestedUserId: nestedId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'avatar_url': avatarUrl,
      'is_online': isOnline,
      'friendship_status': friendshipStatus,
      'user_id': userId,
      'friend_id': friendId,
      'is_verified': isVerified,
    };
  }

  // Optional: useful for debugging / logging
  @override
  String toString() {
    return 'Friend('
        'id: $id, '
        'name: "$name", '
        'username: $username, '
        'avatarUrl: $avatarUrl, '
        'isOnline: $isOnline, '
        'friendshipStatus: $friendshipStatus, '
        'userId: $userId, '
        'friendId: $friendId, '
        'isVerified: $isVerified'
        ')';
  }
}
