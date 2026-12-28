import 'dart:convert';
import 'package:limlit_new/modules/social/profiles/data/model/review_model.dart';

class WorkExperienceModel {
  final String company;
  final String role;
  final String startDate;
  final String endDate;

  const WorkExperienceModel({
    this.company = '',
    this.role = '',
    this.startDate = '',
    this.endDate = '',
  });

  factory WorkExperienceModel.fromJson(Map<String, dynamic> json) {
    return WorkExperienceModel(
      company: (json['company'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      startDate: (json['start_date'] ?? json['startDate'] ?? '').toString(),
      endDate: (json['end_date'] ?? json['endDate'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'company': company,
        'role': role,
        'start_date': startDate,
        'end_date': endDate,
      };
}

class EducationDetailModel {
  final String school;
  final String college;
  final String startDate;
  final String endDate;

  const EducationDetailModel({
    this.school = '',
    this.college = '',
    this.startDate = '',
    this.endDate = '',
  });

  factory EducationDetailModel.fromJson(Map<String, dynamic> json) {
    return EducationDetailModel(
      school: (json['school'] ?? '').toString(),
      college: (json['college'] ?? '').toString(),
      startDate: (json['start_date'] ?? json['startDate'] ?? '').toString(),
      endDate: (json['end_date'] ?? json['endDate'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'school': school,
        'college': college,
        'start_date': startDate,
        'end_date': endDate,
      };
}

class ProfileModel {
  final String id;
  final String fullName;
  final String username;
  final String bio;
  final String about;
  final String city;
  final String country;
  final String gender;
  final String relationshipStatus;
  final String familyMembers;
  final String resume;
  final List<WorkExperienceModel> workExperience;
  final List<EducationDetailModel> educationDetails;
  final String profilePicture;
  final String coverPhoto;
  final int profileViews;
  final bool isProfileLocked;
  final bool isActive;
  final bool isVerified;
  final String friendshipStatus;
  final String friendRequestDirection;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool followRequested;
  final int followerCount;
  final int followingCount;
  final int friendsCount;
  final int totalReviewCount;
  final double overallRating;
  final DateTime? dob;
  final String email;
  final String phone;
  final String friendRequestId;
  final String role;
  final bool isAdmin;
  final ReviewModel? latestReview;

  String get normalizedFriendshipStatus => friendshipStatus.trim().toLowerCase();
  String get normalizedFriendRequestDirection =>
      friendRequestDirection.trim().toLowerCase();
  bool get isFriendAccepted =>
      normalizedFriendshipStatus == 'accepted' ||
      normalizedFriendshipStatus == 'friends';
  bool get isFriendRequestReceived =>
      (normalizedFriendshipStatus == 'pending' &&
          normalizedFriendRequestDirection == 'received') ||
      normalizedFriendshipStatus == 'pending_received';
  bool get isFriendRequestSent =>
      normalizedFriendshipStatus == 'pending' && !isFriendRequestReceived;
  String get effectiveFriendRequestTargetId =>
      friendRequestId.trim().isNotEmpty ? friendRequestId.trim() : id;

  ProfileModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.bio,
    required this.about,
    required this.city,
    required this.country,
    this.gender = '',
    this.relationshipStatus = '',
    this.familyMembers = '',
    this.resume = '',
    this.workExperience = const [],
    this.educationDetails = const [],
    required this.profilePicture,
    required this.coverPhoto,
    required this.profileViews,
    required this.isProfileLocked,
    required this.isActive,
    required this.isVerified,
    required this.friendshipStatus,
    this.friendRequestDirection = '',
    required this.isFollowing,
    required this.isFollowedBy,
    required this.followRequested,
    required this.followerCount,
    required this.followingCount,
    this.friendsCount = 0,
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
    String? gender,
    String? relationshipStatus,
    String? familyMembers,
    String? resume,
    List<WorkExperienceModel>? workExperience,
    List<EducationDetailModel>? educationDetails,
    String? profilePicture,
    String? coverPhoto,
    int? profileViews,
    bool? isProfileLocked,
    bool? isActive,
    bool? isVerified,
    String? friendshipStatus,
    String? friendRequestDirection,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? followRequested,
    int? followerCount,
    int? followingCount,
    int? friendsCount,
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
      gender: gender ?? this.gender,
      relationshipStatus: relationshipStatus ?? this.relationshipStatus,
      familyMembers: familyMembers ?? this.familyMembers,
      resume: resume ?? this.resume,
      workExperience: workExperience ?? this.workExperience,
      educationDetails: educationDetails ?? this.educationDetails,
      profilePicture: profilePicture ?? this.profilePicture,
      coverPhoto: coverPhoto ?? this.coverPhoto,
      profileViews: profileViews ?? this.profileViews,
      isProfileLocked: isProfileLocked ?? this.isProfileLocked,
      isActive: isActive ?? this.isActive,
      isVerified: isVerified ?? this.isVerified,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      friendRequestDirection:
          friendRequestDirection ?? this.friendRequestDirection,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      followRequested: followRequested ?? this.followRequested,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      friendsCount: friendsCount ?? this.friendsCount,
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

  static List<dynamic> _decodeList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded;
      } catch (_) {}
    }
    return const [];
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final workList = _decodeList(json['work_experience'] ?? json['workExperience'])
        .whereType<Map<String, dynamic>>()
        .map(WorkExperienceModel.fromJson)
        .toList();
    final eduList = _decodeList(json['education_details'] ?? json['educationDetails'])
        .whereType<Map<String, dynamic>>()
        .map(EducationDetailModel.fromJson)
        .toList();

    return ProfileModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      about: (json['about'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      relationshipStatus: (json['relationship_status'] ?? json['relationshipStatus'] ?? '').toString(),
      familyMembers: (json['family_members'] ?? json['familyMembers'] ?? '').toString(),
      resume: (json['resume'] ?? '').toString(),
      workExperience: workList,
      educationDetails: eduList,
      profilePicture: (json['profile_picture'] ?? '').toString(),
      coverPhoto: (json['cover_photo'] ?? '').toString(),
      profileViews: json['profile_views'] ?? 0,
      isProfileLocked: json['is_profile_locked'] ?? false,
      isActive: json['is_active'] ?? false,
      isVerified: json['is_verified'] ?? false,
      friendshipStatus: (json['friendship_status'] ?? 'none').toString(),
      friendRequestDirection:
          (json['friend_request_direction'] ?? '').toString(),
      isFollowing: json['is_following'] == true,
      isFollowedBy: json['is_followed_by'] == true,
      followRequested: json['follow_requested'] == true,
      followerCount: (json['follower_count'] as num?)?.toInt() ?? 0,
      followingCount: (json['following_count'] as num?)?.toInt() ?? 0,
      friendsCount: (json['friends_count'] as num?)?.toInt() ?? 0,
      totalReviewCount: ((json['total_review_count'] ?? json['total_count']) as num?)?.toInt() ?? 0,
      overallRating: ((json['overall_rating'] ?? json['average_rating']) as num?)?.toDouble() ?? 0.0,

      // Safe DOB parsing
      dob: (json['dob'] != null &&
              json['dob'].toString().isNotEmpty &&
              json['dob'] != "0001-01-01T00:00:00Z")
          ? DateTime.tryParse(json['dob'].toString())
          : null,
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      friendRequestId: json['friend_request_id'] == null
          ? ''
          : json['friend_request_id'].toString(),
      role: (json['role'] ?? json['Role'] ?? 'user').toString(),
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
      'gender': gender,
      'relationship_status': relationshipStatus,
      'family_members': familyMembers,
      'resume': resume,
      'work_experience': workExperience.map((e) => e.toJson()).toList(),
      'education_details': educationDetails.map((e) => e.toJson()).toList(),
      'profile_picture': profilePicture,
      'cover_photo': coverPhoto,
      'profile_views': profileViews,
      'is_profile_locked': isProfileLocked,
      'is_active': isActive,
      'is_verified': isVerified,
      'friendship_status': friendshipStatus,
      'friend_request_direction': friendRequestDirection,
      'is_following': isFollowing,
      'is_followed_by': isFollowedBy,
      'follow_requested': followRequested,
      'follower_count': followerCount,
      'following_count': followingCount,
      'friends_count': friendsCount,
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