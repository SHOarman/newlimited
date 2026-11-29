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
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? '',
      isOnline: json['is_online'] == true,
      friendshipStatus: json['friendship_status']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      friendId: json['friend_id']?.toString() ?? '',
      isVerified: json['is_verified'] == true,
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
