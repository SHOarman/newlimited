
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_views_model.dart';
import 'package:limlit_new/modules/social/profiles/data/profile_remote_ds.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';

class ProfileRepoImpl implements ProfileRepository {
  final AuthLocalDataSource localDataSource;
  final ProfileRemoteDs remoteDs;

  ProfileRepoImpl({required this.localDataSource, required this.remoteDs});
  @override
  Future<ProfileModel?> getProfileData() async {
    // TODO: implement getProfileData
    final token = await localDataSource.getToken();
    if (token != null) {
      print("the profile data is parsed");
      return remoteDs.getProfileData(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<ProfileModel?> getProfileDataById(String userId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      final currentUserId = await localDataSource.getUserId();
      final targetId = userId.trim();
      if (targetId.isNotEmpty && targetId != (currentUserId?.trim() ?? '')) {
        try {
          await remoteDs.recordProfileView(token, targetId, isGuest: false);
        } catch (e) {
          print("Failed to record profile view: $e");
        }
      }
      print("the profile data is parsed 2");
      ProfileModel? profile = await remoteDs.getProfileDataById(token, userId);
      print(
        "the profile data is parsed 3 and the username is: ${profile?.username}",
      );
      return profile;
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<StoryModel?>> getUserStories(String userId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      print("the user stories are parsed");
      return remoteDs.getUserStories(token, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<PostModel>?> getUserFeeds(String userId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      print("the user posts are parsed");
      return remoteDs.getUserFeeds(token, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<Friend>?> getFriends() async {
    final token = await localDataSource.getToken();
    if (token != null) {
      print("the friends data is parsed");
      return remoteDs.getFriends(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<Friend>> getUserFriends(
    String userId, {
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.getUserFriends(
        token,
        userId,
        page: page,
        limit: limit,
        search: search,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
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
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.editProfile(
        token,
        fullName,
        username,
        bio,
        about,
        city,
        country,
        gender,
        relationshipStatus,
        isProfileLocked,
        dob,
        profilePicture,
        coverPhoto,
        email,
        phone,
        familyMembers: familyMembers,
        workExperience: workExperience,
        educationDetails: educationDetails,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getProfilePosts({
    required String userId,
    required String tabType,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      // TODO: Implement getProfilePosts logic
      return remoteDs.getProfilePosts(
        token: token,
        userId: userId,
        tabType: tabType,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<StoryHighlight>> fetchHighlightDetails(String id) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.fetchHighlightDetails(token, id);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<HighlightData>> getHighlights(String userId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.getHighlightsOfUserById(token, userId);
    } else {
      throw Exception('No access token found');
    }
  }
  
  @override
  Future<dynamic> remAccount() async{
    final token = await localDataSource.getToken();
    if (token != null){
      return remoteDs.removeAccount(token);
    }else{
      throw Exception("No access token find");
    }
  }

  @override
  Future<dynamic> likeReview(String reviewId) async {
    final token = await localDataSource.getToken();
    if (token == null) throw Exception("Token not found");
    return await remoteDs.likeReview(accessToken: token, reviewId: reviewId);
  }

  @override
  Future<dynamic> deleteReview(String reviewId) async {
    final token = await localDataSource.getToken();
    if (token == null) throw Exception("Token not found");
    return await remoteDs.deleteReview(accessToken: token, reviewId: reviewId);
  }

  @override
  Future<dynamic> reportReview({
    required String reviewId,
    required String reason,
  }) async {
    final token = await localDataSource.getToken();
    if (token == null) throw Exception("Token not found");
    return await remoteDs.reportReview(
      accessToken: token,
      reviewId: reviewId,
      reason: reason,
    );
  }

  @override
  Future<dynamic> reportUser({
    required String reportedProfileId,
    required String reason,
    required String description,
  }) async {
    final token = await localDataSource.getToken();
    if (token == null) throw Exception("Token not found");
    return await remoteDs.reportUser(
      accessToken: token,
      reportedProfileId: reportedProfileId,
      reason: reason,
      description: description,
    );
  }

  @override
  Future<dynamic> recordProfileView(String profileId, {required bool isGuest}) async {
    final targetId = profileId.trim();
    if (targetId.isEmpty) return null;
    final currentUserId = await localDataSource.getUserId();
    if (targetId == (currentUserId?.trim() ?? '')) {
      return null;
    }
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.recordProfileView(token, targetId, isGuest: isGuest);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<ProfilePhotosResponse> getProfilePhotos({
    required String userId,
    int page = 1,
    int limit = 30,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.getProfilePhotos(
        accessToken: token,
        userId: userId,
        page: page,
        limit: limit,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<ProfileViewsResponse> getProfileViews(String profileId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      final res = await remoteDs.getProfileViews(token, profileId);
      if (res is Map<String, dynamic>) {
        return ProfileViewsResponse.fromJson(res);
      }
      return ProfileViewsResponse(
        profileId: profileId,
        totalViewCount: 0,
        uniqueViewers: 0,
        viewers: [],
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<ProfileViewStats> getProfileViewStats(String profileId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      final res = await remoteDs.getProfileViewStats(token, profileId);
      if (res is Map<String, dynamic>) {
        return ProfileViewStats.fromJson(res);
      }
      return ProfileViewStats(
        profileId: profileId,
        totalViews: 0,
        uniqueUsers: 0,
        guestViews: 0,
        manualViews: 0,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getReviews({
    required String entityId,
    int page = 1,
    int limit = 10,
    String? sort,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.getReviews(
        accessToken: token,
        entityId: entityId,
        page: page,
        limit: limit,
        sort: sort,
      );
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> submitReview({
    required String entityId,
    required int rating,
    required String reviewText,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDs.submitReview(
        accessToken: token,
        entityId: entityId,
        rating: rating,
        reviewText: reviewText,
      );
    } else {
      throw Exception('No access token found');
    }
  }
}
