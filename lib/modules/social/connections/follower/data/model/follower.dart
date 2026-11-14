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
    final userData = json['user'] as Map<String, dynamic>? ?? {};

    return Follower(
      // The user ID is needed for profile navigation
      id: userData['id'] ?? '',

      // The root 'id' is often needed for "Unfollow" or "Remove" API calls
      relationshipId: json['id'] ?? '',

      fullName: userData['full_name'] ?? '',
      username: userData['username'] ?? '',

      // Handle the case where avatar might be an empty string ""
      avatarUrl: (userData['profile_picture'] != null &&
              userData['profile_picture'].toString().isNotEmpty)
          ? userData['profile_picture']
          : (userData['avatar'] != null &&
                  userData['avatar'].toString().isNotEmpty)
              ? userData['avatar']
              : userData['avatar_url'],

      // Maps the root "status" boolean
      isFollowingBack: json['status'] ?? false,
    );
  }
}
