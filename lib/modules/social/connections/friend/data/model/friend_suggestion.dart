class FriendSuggestion {
  final String id;
  final String fullName;
  final String profilePicture;
  final String city;
  final String country;
  final int totalScore;
  final String? friendshipStatus;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool followRequested;
  final bool isVerified;

  FriendSuggestion({
    required this.id,
    required this.fullName,
    required this.profilePicture,
    required this.city,
    required this.country,
    required this.totalScore,
    this.friendshipStatus,
    required this.isFollowing,
    required this.isFollowedBy,
    required this.followRequested,
    required this.isVerified,
  });

  factory FriendSuggestion.fromJson(Map<String, dynamic> json) {
    return FriendSuggestion(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      profilePicture: json['profile_picture'] as String? ?? '',
      city: json['city'] as String? ?? '',
      country: json['country'] as String? ?? '',
      totalScore: json['total_score'] as int,
      friendshipStatus: json['friendship_status'] as String?,
      isFollowing: json['is_following'] as bool? ?? false,
      isFollowedBy: json['is_followed_by'] as bool? ?? false,
      followRequested: json['follow_requested'] as bool? ?? false,
      isVerified: json['is_verified'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'profile_picture': profilePicture,
      'city': city,
      'country': country,
      'total_score': totalScore,
      'friendship_status': friendshipStatus,
      'is_following': isFollowing,
      'is_followed_by': isFollowedBy,
      'follow_requested': followRequested,
      'is_verified': isVerified,
    };
  }

  FriendSuggestion copyWith({
    String? friendshipStatus,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? followRequested,
  }) {
    return FriendSuggestion(
      id: id,
      fullName: fullName,
      profilePicture: profilePicture,
      city: city,
      country: country,
      totalScore: totalScore,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      followRequested: followRequested ?? this.followRequested,
      isVerified: isVerified,
    );
  }
}
