import 'package:limlit_new/modules/social/profiles/data/model/review_model.dart';

class ProfileModel {
  final String id;
  final String fullName;
  final String username;
  final String bio;
  final String about;
  final String city;
  final String country;
  final String profilePicture;
  final String coverPhoto;
  final int profileViews;
  final bool isProfileLocked;
  final bool isActive;
  final bool isVerified;
  final String friendshipStatus;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool followRequested;
  final int followerCount;
  final int followingCount;
  final int totalReviewCount;
  final double overallRating;
  final DateTime? dob;
  final String email;
  final String phone;
  final String friendRequestId;
  final String role;
  final bool isAdmin;
  final ReviewModel? latestReview;

  ProfileModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.bio,
    required this.about,
    required this.city,
    required this.country,
    required this.profilePicture,
    required this.coverPhoto,
    required this.profileViews,
    required this.isProfileLocked,
    required this.isActive,
    required this.isVerified,
    required this.friendshipStatus,
    required this.isFollowing,
    required this.isFollowedBy,
    required this.followRequested,
    required this.followerCount,
    required this.followingCount,
    required this.totalReviewCount,
    required this.overallRating,
    this.dob,
    this.email = '',
    this.phone = '',
    this.friendRequestId = '',
    this.role = 'user',
    this.isAdmin = false,
    this.latestReview,
  });

  ProfileModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? bio,
    String? about,
    String? city,
    String? country,
    String? profilePicture,
    String? coverPhoto,
    int? profileViews,
    bool? isProfileLocked,
    bool? isActive,
    bool? isVerified,
    String? friendshipStatus,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? followRequested,
    int? followerCount,
    int? followingCount,
    int? totalReviewCount,
    double? overallRating,
    DateTime? dob,
    String? email,
    String? phone,
    String? friendRequestId,
    String? role,
    bool? isAdmin,
    ReviewModel? latestReview,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      about: about ?? this.about,
      city: city ?? this.city,
      country: country ?? this.country,
      profilePicture: profilePicture ?? this.profilePicture,
      coverPhoto: coverPhoto ?? this.coverPhoto,
      profileViews: profileViews ?? this.profileViews,
      isProfileLocked: isProfileLocked ?? this.isProfileLocked,
      isActive: isActive ?? this.isActive,
      isVerified: isVerified ?? this.isVerified,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      followRequested: followRequested ?? this.followRequested,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      totalReviewCount: totalReviewCount ?? this.totalReviewCount,
      overallRating: overallRating ?? this.overallRating,
      dob: dob ?? this.dob,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      friendRequestId: friendRequestId ?? this.friendRequestId,
      role: role ?? this.role,
      isAdmin: isAdmin ?? this.isAdmin,
      latestReview: latestReview ?? this.latestReview,
    );
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] ?? '',
      fullName: json['full_name'] ?? '',
      username: json['username'] ?? '',
      bio: json['bio'] ?? '',
      about: json['about'] ?? '',
      city: json['city'] ?? '',
      country: json['country'] ?? '',
      profilePicture: json['profile_picture'] ?? '',
      coverPhoto: json['cover_photo'] ?? '',
      profileViews: json['profile_views'] ?? 0,
      isProfileLocked: json['is_profile_locked'] ?? false,
      isActive: json['is_active'] ?? false,
      isVerified: json['is_verified'] ?? false,
      friendshipStatus: json['friendship_status'] ?? '',
      isFollowing: json['is_following'] ?? false,
      isFollowedBy: json['is_followed_by'] ?? false,
      followRequested: json['follow_requested'] ?? false,
      followerCount: json['follower_count'] ?? 0,
      followingCount: json['following_count'] ?? 0,
      totalReviewCount: json['total_review_count'] ?? 0,
      overallRating: (json['overall_rating'] as num?)?.toDouble() ?? 0.0,

      // Safe DOB parsing
      dob: (json['dob'] != null &&
              json['dob'] != "0001-01-01T00:00:00Z")
          ? DateTime.tryParse(json['dob'])
          : null,
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      friendRequestId: json['friend_request_id'] ?? '',
      role: json['role'] ?? json['Role'] ?? 'user',
      isAdmin: json['isAdmin'] ?? json['is_admin'] ?? (
        json['role'] == 'admin' || json['Role'] == 'admin' ||
        json['role'] == 'super_admin' || json['Role'] == 'super_admin' ||
        json['role'] == 'superadmin' || json['Role'] == 'superadmin'
      ),
      latestReview: json['latest_review'] != null 
          ? ReviewModel.fromJson(json['latest_review']) 
          : (json['review'] != null ? ReviewModel.fromJson(json['review']) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'bio': bio,
      'about': about,
      'city': city,
      'country': country,
      'profile_picture': profilePicture,
      'cover_photo': coverPhoto,
      'profile_views': profileViews,
      'is_profile_locked': isProfileLocked,
      'is_active': isActive,
      'is_verified': isVerified,
      'friendship_status': friendshipStatus,
      'is_following': isFollowing,
      'is_followed_by': isFollowedBy,
      'follow_requested': followRequested,
      'follower_count': followerCount,
      'following_count': followingCount,
      'total_review_count': totalReviewCount,
      'overall_rating': overallRating,
      'dob': dob?.toIso8601String(),
      'email': email,
      'phone': phone,
      'friend_request_id': friendRequestId,
      'role': role,
      'isAdmin': isAdmin,
    };
  }
}