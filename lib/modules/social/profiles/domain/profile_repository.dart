
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_views_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';

abstract class ProfileRepository {
  Future<ProfileModel?> getProfileData();
  Future<ProfileModel?> getProfileDataById(String userId);
  Future<List<StoryModel?>> getUserStories(String userId);
  Future<List<PostModel>?> getUserFeeds(String userId);

  Future<List<Friend>?> getFriends();
  Future<List<Friend>> getUserFriends(
    String userId, {
    int page = 1,
    int limit = 20,
    String? search,
  });

  Future<Object?> editProfile({
    String? fullName,
    String? username,
    String? bio,
    String? about,
    String? city,
    String? country,
    String? gender,
    String? relationshipStatus,
    String? familyMembers,
    List<WorkExperienceModel>? workExperience,
    List<EducationDetailModel>? educationDetails,
    bool? isProfileLocked,
    DateTime? dob,
    dynamic profilePicture,
    dynamic coverPhoto,
    String? email,
    String? phone,
  });

  Future<dynamic> getProfilePosts({
    required String userId,
    required String tabType,
  });

  Future<ProfilePhotosResponse> getProfilePhotos({
    required String userId,
    int page = 1,
    int limit = 30,
  });

  Future<List<StoryHighlight>> fetchHighlightDetails(String id);
  Future<List<HighlightData>> getHighlights(String userId);

  Future<dynamic> remAccount();
  Future<dynamic> recordProfileView(String profileId, {required bool isGuest});
  Future<ProfileViewsResponse> getProfileViews(String profileId);
  Future<ProfileViewStats> getProfileViewStats(String profileId);

  Future<dynamic> getReviews({
    required String entityId,
    int page = 1,
    int limit = 10,
    String? sort,
  });

  Future<dynamic> submitReview({
    required String entityId,
    required int rating,
    required String reviewText,
  });

  Future<dynamic> likeReview(String reviewId);
  Future<dynamic> deleteReview(String reviewId);
  Future<dynamic> reportReview({
    required String reviewId,
    required String reason,
  });
  Future<dynamic> reportUser({
    required String reportedProfileId,
    required String reason,
    required String description,
  });
}
