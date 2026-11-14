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
  });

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
      isVerified = false;

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      isOnline: json['is_online'] as bool? ?? false,
      friendshipStatus: json['friendship_status'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      friendId: json['friend_id'] as String? ?? '',
      isVerified: json['is_verified'] as bool? ?? false,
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
