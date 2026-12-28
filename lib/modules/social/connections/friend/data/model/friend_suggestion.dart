class FriendSuggestion {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final String city;
  final String country;
  final int totalScore;
  final int mutualFriendsCount;
  final int commonGroupsCount;
  final String suggestionReason;
  final String? friendshipStatus;
  final String friendRequestDirection;
  final String friendRequestId;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool followRequested;
  final bool isVerified;

  FriendSuggestion({
    required this.id,
    required this.fullName,
    this.username = '',
    required this.profilePicture,
    required this.city,
    required this.country,
    required this.totalScore,
    this.mutualFriendsCount = 0,
    this.commonGroupsCount = 0,
    this.suggestionReason = '',
    this.friendshipStatus,
    this.friendRequestDirection = '',
    this.friendRequestId = '',
    required this.isFollowing,
    required this.isFollowedBy,
    required this.followRequested,
    required this.isVerified,
  });

  String get normalizedFriendshipStatus =>
      (friendshipStatus ?? 'none').trim().toLowerCase();

  /// Human-readable subtitle for Suggested for You cards (never shows total_score).
  String get displaySubtitle {
    final reason = suggestionReason.trim();
    if (reason.isNotEmpty) return reason;
    if (mutualFriendsCount > 0) {
      return '$mutualFriendsCount mutual ${mutualFriendsCount == 1 ? 'connection' : 'connections'}';
    }
    if (commonGroupsCount > 0) {
      return 'In $commonGroupsCount shared ${commonGroupsCount == 1 ? 'group' : 'groups'}';
    }
    return 'Suggested for you';
  }

  factory FriendSuggestion.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : null;

    return FriendSuggestion(
      id: (userMap?['id'] ?? json['user_id'] ?? json['id'] ?? '').toString(),
      fullName: (userMap?['full_name'] ??
              userMap?['name'] ??
              json['full_name'] ??
              json['name'] ??
              '')
          .toString(),
      username: (userMap?['username'] ?? json['username'] ?? '').toString(),
      profilePicture: (userMap?['profile_picture'] ??
              userMap?['avatar_url'] ??
              json['profile_picture'] ??
              json['avatar_url'] ??
              '')
          .toString(),
      city: (userMap?['city'] ?? json['city'] ?? '').toString(),
      country: (userMap?['country'] ?? json['country'] ?? '').toString(),
      totalScore: (json['total_score'] as num?)?.toInt() ?? 0,
      mutualFriendsCount: (json['mutual_friends_count'] as num?)?.toInt() ?? 0,
      commonGroupsCount: (json['common_groups_count'] as num?)?.toInt() ?? 0,
      suggestionReason: (json['suggestion_reason'] ?? '').toString().trim(),
      friendshipStatus: json['friendship_status']?.toString(),
      friendRequestDirection:
          (json['friend_request_direction'] ?? '').toString(),
      friendRequestId: json['friend_request_id'] == null
          ? ''
          : json['friend_request_id'].toString(),
      isFollowing: json['is_following'] == true,
      isFollowedBy: json['is_followed_by'] == true,
      followRequested: json['follow_requested'] == true,
      isVerified:
          userMap?['is_verified'] == true || json['is_verified'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'profile_picture': profilePicture,
      'city': city,
      'country': country,
      'total_score': totalScore,
      'mutual_friends_count': mutualFriendsCount,
      'common_groups_count': commonGroupsCount,
      'suggestion_reason': suggestionReason,
      'friendship_status': friendshipStatus,
      'friend_request_direction': friendRequestDirection,
      'friend_request_id': friendRequestId,
      'is_following': isFollowing,
      'is_followed_by': isFollowedBy,
      'follow_requested': followRequested,
      'is_verified': isVerified,
    };
  }

  FriendSuggestion copyWith({
    String? friendshipStatus,
    String? friendRequestDirection,
    String? friendRequestId,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? followRequested,
  }) {
    return FriendSuggestion(
      id: id,
      fullName: fullName,
      username: username,
      profilePicture: profilePicture,
      city: city,
      country: country,
      totalScore: totalScore,
      mutualFriendsCount: mutualFriendsCount,
      commonGroupsCount: commonGroupsCount,
      suggestionReason: suggestionReason,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      friendRequestDirection:
          friendRequestDirection ?? this.friendRequestDirection,
      friendRequestId: friendRequestId ?? this.friendRequestId,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      followRequested: followRequested ?? this.followRequested,
      isVerified: isVerified,
    );
  }
}
