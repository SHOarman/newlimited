class FollowerListResult {
  final List<Follower> users;
  final int otherCount;
  final int totalCount;

  const FollowerListResult({
    this.users = const [],
    this.otherCount = 0,
    this.totalCount = 0,
  });
}

class Follower {
  final String id; // The ID of the user (from user.id)
  final String
  relationshipId; // The ID of the follow relationship (from root id)
  final String fullName;
  final String username;
  final String email;
  final String? avatarUrl;
  final bool isFollowingBack; // Maps to "status" in your JSON
  final bool isVerified;
  final bool isSystemUser;

  Follower({
    required this.id,
    required this.relationshipId,
    required this.fullName,
    required this.username,
    this.email = '',
    this.avatarUrl,
    required this.isFollowingBack,
    this.isVerified = false,
    this.isSystemUser = false,
  });

  factory Follower.fromJson(Map<String, dynamic> json) {
    // Safely extract the nested user object
    final userData = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['user'] is Map
            ? Map<String, dynamic>.from(json['user'] as Map)
            : <String, dynamic>{});

    final avatarCandidates = [
      userData['profile_picture'],
      userData['avatar'],
      userData['avatar_url'],
      json['profile_picture'],
      json['avatar_url'],
    ];
    String? resolvedAvatar;
    for (final candidate in avatarCandidates) {
      final str = candidate?.toString().trim() ?? '';
      if (str.isNotEmpty && str.toLowerCase() != 'null') {
        resolvedAvatar = str;
        break;
      }
    }

    final nestedUserId = userData['id']?.toString().trim() ?? '';
    final resolvedUserId = nestedUserId.isNotEmpty
        ? nestedUserId
        : (json['user_id']?.toString().trim() ??
            json['id']?.toString().trim() ??
            '');

    final resolvedFullName = (userData['full_name'] ??
            userData['name'] ??
            json['full_name'] ??
            json['name'] ??
            '')
        .toString()
        .trim();
    final resolvedUsername =
        (userData['username'] ?? json['username'] ?? '').toString().trim();
    final resolvedEmail =
        (userData['email'] ?? json['email'] ?? '').toString().trim();

    final bool explicitSystemFlag = userData['is_system'] == true ||
        userData['is_fake'] == true ||
        userData['is_bot'] == true ||
        userData['is_manual'] == true ||
        json['is_system'] == true ||
        json['is_fake'] == true ||
        json['is_bot'] == true ||
        json['is_manual'] == true;

    final bool isSystemUser = explicitSystemFlag ||
        resolvedEmail.toLowerCase().endsWith('@system.local') ||
        (resolvedFullName.toLowerCase() == 'system user' &&
            resolvedUsername.toLowerCase().startsWith('user_'));

    return Follower(
      // The user ID is needed for profile navigation (always prefer item.user.id)
      id: resolvedUserId,

      // The root 'id' is often needed for "Unfollow" or "Remove" API calls
      relationshipId: json['id']?.toString() ?? '',

      fullName: resolvedFullName,
      username: resolvedUsername,
      email: resolvedEmail,
      avatarUrl: resolvedAvatar,

      // Prefer explicit is_following if backend provides it, otherwise fall back to status
      isFollowingBack: json['is_following'] is bool
          ? json['is_following'] as bool
          : (json['status'] == true),
      isVerified:
          userData['is_verified'] == true || json['is_verified'] == true,
      isSystemUser: isSystemUser,
    );
  }

  Follower copyWith({
    String? id,
    String? relationshipId,
    String? fullName,
    String? username,
    String? email,
    String? avatarUrl,
    bool? isFollowingBack,
    bool? isVerified,
    bool? isSystemUser,
  }) {
    return Follower(
      id: id ?? this.id,
      relationshipId: relationshipId ?? this.relationshipId,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isFollowingBack: isFollowingBack ?? this.isFollowingBack,
      isVerified: isVerified ?? this.isVerified,
      isSystemUser: isSystemUser ?? this.isSystemUser,
    );
  }
}
