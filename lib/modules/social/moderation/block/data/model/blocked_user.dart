class BlockedUser {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final bool isVerified;
  final DateTime? blockedAt;

  BlockedUser({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.isVerified,
    this.blockedAt,
  });

  factory BlockedUser.fromJson(Map<String, dynamic> json) {
    final nested = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : (json['blocked_user'] is Map
            ? Map<String, dynamic>.from(json['blocked_user'] as Map)
            : null);
    final src = nested ?? json;

    String pickNonEmpty(List<dynamic> candidates) {
      for (final candidate in candidates) {
        final value = (candidate ?? '').toString().trim();
        if (value.isNotEmpty && value.toLowerCase() != 'null') {
          return value;
        }
      }
      return '';
    }

    final id = pickNonEmpty([
      src['id'],
      src['user_id'],
      json['blocked_user_id'],
      json['blocked_id'],
      json['id'],
    ]);
    final username = pickNonEmpty([
      src['username'],
      src['handle'],
      json['username'],
    ]);
    final fullName = pickNonEmpty([
      src['full_name'],
      src['name'],
      json['full_name'],
    ]);
    final resolvedAvatar = pickNonEmpty([
      src['profile_picture'],
      src['avatar_url'],
      json['profile_picture'],
      json['avatar_url'],
    ]);
    final isVerified =
        src['is_verified'] == true || json['is_verified'] == true;
    final blockedAtRaw = pickNonEmpty([
      json['blocked_at'],
      json['created_at'],
      src['blocked_at'],
    ]);

    return BlockedUser(
      id: id,
      username: username,
      fullName: fullName.isNotEmpty
          ? fullName
          : (username.isNotEmpty ? username : 'Unknown User'),
      avatarUrl: resolvedAvatar.isNotEmpty ? resolvedAvatar : null,
      isVerified: isVerified,
      blockedAt:
          blockedAtRaw.isNotEmpty ? DateTime.tryParse(blockedAtRaw) : null,
    );
  }
}
