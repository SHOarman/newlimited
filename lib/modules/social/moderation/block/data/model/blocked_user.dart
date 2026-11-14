class BlockedUser {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final bool isVerified;

  BlockedUser({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.isVerified,
  });

  factory BlockedUser.fromJson(Map<String, dynamic> json) {
    return BlockedUser(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
      avatarUrl: json['avatar_url'],
      isVerified: json['is_verified'] ?? false,
    );
  }
}
