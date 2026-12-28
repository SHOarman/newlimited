class FriendRequest {
  final String id;
  final String name;
  final String username;
  final String avatarUrl;
  final bool isOnline;
  final String friendshipStatus;
  final String userId;
  final String friendId;
  final bool isVerified; // Added new field

  FriendRequest({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.isOnline,
    required this.friendshipStatus,
    required this.userId,
    required this.friendId,
    required this.isVerified, // Added to constructor
  });

  FriendRequest.empty()
    : id = '',
      name = '',
      username = '',
      avatarUrl = '',
      isOnline = false,
      friendshipStatus = '',
      userId = '',
      friendId = '',
      isVerified = false; // Added default value for empty

  String get profileUserId =>
      userId.trim().isNotEmpty ? userId.trim() : id.trim();

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['sender'] is Map<String, dynamic>
            ? json['sender'] as Map<String, dynamic>
            : null);

    return FriendRequest(
      id: json['id']?.toString() ?? '',
      name: (userMap?['full_name'] ??
              userMap?['name'] ??
              json['full_name'] ??
              json['name'] ??
              '')
          .toString(),
      username: (userMap?['username'] ?? json['username'] ?? '').toString(),
      avatarUrl: (userMap?['profile_picture'] ??
              userMap?['avatar_url'] ??
              json['avatar_url'] ??
              json['profile_picture'] ??
              '')
          .toString(),
      isOnline: json['is_online'] == true || userMap?['is_online'] == true,
      friendshipStatus:
          (json['friendship_status'] ?? json['status'] ?? '').toString(),
      userId: (userMap?['id'] ?? json['user_id'] ?? '').toString(),
      friendId: json['friend_id']?.toString() ?? '',
      isVerified:
          userMap?['is_verified'] == true || json['is_verified'] == true,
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
      'is_verified': isVerified, // Added to JSON export
    };
  }

  FriendRequest copyWith({
    String? id,
    String? name,
    String? username,
    String? avatarUrl,
    bool? isOnline,
    String? friendshipStatus,
    String? userId,
    String? friendId,
    bool? isVerified, // Added to copyWith
  }) {
    return FriendRequest(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isOnline: isOnline ?? this.isOnline,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      userId: userId ?? this.userId,
      friendId: friendId ?? this.friendId,
      isVerified: isVerified ?? this.isVerified, // Added to copyWith
    );
  }
}
