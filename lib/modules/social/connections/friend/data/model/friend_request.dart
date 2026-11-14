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

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String? ?? '',
      isOnline: json['is_online'] as bool? ?? false,
      friendshipStatus: json['friendship_status'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      friendId: json['friend_id'] as String? ?? '',
      isVerified:
          json['is_verified'] as bool? ?? false, // Added JSON parsing safely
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
