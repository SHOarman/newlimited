class Follower {
  final String id; // The ID of the user (from user.id)
  final String
  relationshipId; // The ID of the follow relationship (from root id)
  final String fullName;
  final String username;
  final String? avatarUrl;
  final bool isFollowingBack; // Maps to "status" in your JSON

  Follower({
    required this.id,
    required this.relationshipId,
    required this.fullName,
    required this.username,
    this.avatarUrl,
    required this.isFollowingBack,
  });

  factory Follower.fromJson(Map<String, dynamic> json) {
    // Safely extract the nested user object
    final userData = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : <String, dynamic>{};

    final avatarCandidates = [
      userData['profile_picture'],
      userData['avatar'],
      userData['avatar_url'],
    ];
    String? resolvedAvatar;
    for (final candidate in avatarCandidates) {
      final str = candidate?.toString() ?? '';
      if (str.isNotEmpty) {
        resolvedAvatar = str;
        break;
      }
    }

    return Follower(
      // The user ID is needed for profile navigation
      id: userData['id']?.toString() ?? '',

      // The root 'id' is often needed for "Unfollow" or "Remove" API calls
      relationshipId: json['id']?.toString() ?? '',

      fullName: userData['full_name']?.toString() ?? '',
      username: userData['username']?.toString() ?? '',
      avatarUrl: resolvedAvatar,

      // Prefer explicit is_following if backend provides it, otherwise fall back to status
      isFollowingBack: json['is_following'] is bool
          ? json['is_following'] as bool
          : (json['status'] == true),
    );
  }

  Follower copyWith({
    String? id,
    String? relationshipId,
    String? fullName,
    String? username,
    String? avatarUrl,
    bool? isFollowingBack,
  }) {
    return Follower(
      id: id ?? this.id,
      relationshipId: relationshipId ?? this.relationshipId,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isFollowingBack: isFollowingBack ?? this.isFollowingBack,
    );
  }
}
