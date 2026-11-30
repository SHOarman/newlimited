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
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      profilePicture: json['profile_picture']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      totalScore: (json['total_score'] as num?)?.toInt() ?? 0,
      friendshipStatus: json['friendship_status']?.toString(),
      isFollowing: json['is_following'] == true,
      isFollowedBy: json['is_followed_by'] == true,
      followRequested: json['follow_requested'] == true,
      isVerified: json['is_verified'] == true,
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
