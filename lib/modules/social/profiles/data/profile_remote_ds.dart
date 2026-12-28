
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';
import 'package:limlit_new/modules/social/groups/data/group_posts_storage.dart';

class ProfileRemoteDs {
  final ApiClient apiClient;
  ProfileRemoteDs(this.apiClient);

  Future<ProfileModel?> getProfileData(String accessToken) {
    return apiClient.getProfileData(accessToken);
  }

  Future<ProfileModel?> getProfileDataById(
    String accessToken,
    String userId,
  ) async {
    final profileData = await apiClient.getProfileDataById(accessToken, userId);
    return profileData;
  }

  Future<List<StoryModel?>> getUserStories(String accessToken, String userId) {
    return apiClient.getStoriesById(accessToken, userId, all: true);
  }

  Future<List<PostModel>?> getUserFeeds(
    String accessToken,
    String userId,
  ) async {
    await GroupPostsStorage.ensureLoaded();
    final rawPosts = await apiClient.getUserPosts(
      accessToken: accessToken,
      userId: userId,
    );
    if (rawPosts is List) {
      return rawPosts
          .whereType<PostModel>()
          .where((p) => p.audienceType.toLowerCase() != 'group' && !GroupPostsStorage.isGroupPostSync(p.id))
          .toList();
    }
    return rawPosts;
  }

  Future<List<Friend>?> getFriends(String token) {
    return apiClient.getFriendList(token);
  }

  Future<List<Friend>> getUserFriends(
    String token,
    String userId, {
    int page = 1,
    int limit = 20,
    String? search,
  }) {
    return apiClient.getUserFriends(
      token,
      userId,
      page: page,
      limit: limit,
      search: search,
    );
  }

  Future<Object?> editProfile(
    String token,
    String? fullName,
    String? username,
    String? bio,
    String? about,
    String? city,
    String? country,
    String? gender,
    String? relationshipStatus,
    bool? isProfileLocked,
    DateTime? dob,
    dynamic profilePicture,
    dynamic coverPhoto,
    String? email,
    String? phone, {
    String? familyMembers,
    List<WorkExperienceModel>? workExperience,
    List<EducationDetailModel>? educationDetails,
  }) {
    return apiClient.editProfile(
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
      workExperience: workExperience?.map((e) => e.toJson()).toList(),
      educationDetails: educationDetails?.map((e) => e.toJson()).toList(),
    );
  }

  Future<dynamic> getProfilePosts({
    String? token,
    String? userId,
    String? tabType,
  }) {
    return apiClient.getProfilePosts(
      accessToken: token!,
      userId: userId!,
      tabType: tabType!,
    );
  }

  // 🔹 Change return type to StoryHighlight (Single), not List
  Future<List<StoryHighlight>> fetchHighlightDetails(
    String token,
    String id,
  ) async {
    // 1. Get the raw Map response from the ApiClient
    final Map<String, dynamic> response = await apiClient.getHighlightDetails(
      token,
      id,
    );

    if (response['data'] != null) {
      final List data = response['data'] ?? [];
      return data.map((e) => StoryHighlight.fromJson(e)).toList();
    } else {
      return [];
    }
  }

  Future<List<HighlightData>> getHighlightsOfUserById(
    String token,
    String userId,
  ) async {
    final Map<String, dynamic> response = await apiClient.getUserHighlights(
      token,
      userId,
    );

    if (response['data'] == null) return [];

    final List rawList = response['data'] ?? [];
    final List<HighlightData> highlights =
        rawList.map((e) => HighlightData.fromJson(e)).toList();

    // For highlights with no cover image, fetch details to get the first story's media
    final List<Future<HighlightData>> enriched = highlights.map((h) async {
      if (h.coverMedia != null && h.coverMedia!.isNotEmpty) return h;
      try {
        final detailRes = await apiClient.getHighlightDetails(token, h.id);
        // detailRes may be { data: {...} } or { data: [...] }
        Map<String, dynamic>? detailData;
        if (detailRes['data'] is Map) {
          detailData = detailRes['data'] as Map<String, dynamic>;
        } else if (detailRes['data'] is List &&
            (detailRes['data'] as List).isNotEmpty) {
          detailData =
              (detailRes['data'] as List).first as Map<String, dynamic>;
        }
        if (detailData != null) {
          final stories = detailData['stories'] as List?;
          if (stories != null && stories.isNotEmpty) {
            final firstStory = stories.first as Map<String, dynamic>;
            final coverUrl = (firstStory['media'] ??
                    firstStory['thumbnail'] ??
                    firstStory['media_url'] ??
                    firstStory['thumbnailUrl'])
                ?.toString();
            if (coverUrl != null && coverUrl.isNotEmpty) {
              return HighlightData(
                id: h.id,
                title: h.title,
                storyCount: h.storyCount,
                coverMedia: coverUrl,
              );
            }
          }
        }
      } catch (e) {
        print('Failed to enrich highlight cover for ${h.id}: $e');
      }
      return h;
    }).toList();

    return Future.wait(enriched);
  }

  Future<dynamic> removeAccount(String accessToken)async {
    return await apiClient.deleteAccount(accessToken: accessToken);
  }

  Future<dynamic> recordProfileView(
    String accessToken,
    String profileId, {
    required bool isGuest,
  }) {
    return apiClient.recordProfileView(
      accessToken: accessToken,
      profileId: profileId,
      isGuest: isGuest,
    );
  }

  Future<ProfilePhotosResponse> getProfilePhotos({
    required String accessToken,
    required String userId,
    int page = 1,
    int limit = 30,
  }) {
    return apiClient.getProfilePhotos(
      accessToken: accessToken,
      userId: userId,
      page: page,
      limit: limit,
    );
  }

  Future<dynamic> getProfileViews(
    String accessToken,
    String profileId,
  ) {
    return apiClient.getProfileViews(
      accessToken: accessToken,
      profileId: profileId,
    );
  }

  Future<dynamic> getProfileViewStats(
    String accessToken,
    String profileId,
  ) {
    return apiClient.getProfileViewStats(
      accessToken: accessToken,
      profileId: profileId,
    );
  }

  Future<dynamic> likeReview({
    required String accessToken,
    required String reviewId,
  }) async {
    return await apiClient.likeReview(
      accessToken: accessToken,
      reviewId: reviewId,
    );
  }

  Future<dynamic> deleteReview({
    required String accessToken,
    required String reviewId,
  }) async {
    return await apiClient.deleteReview(
      accessToken: accessToken,
      reviewId: reviewId,
    );
  }

  Future<dynamic> reportReview({
    required String accessToken,
    required String reviewId,
    required String reason,
  }) async {
    return await apiClient.reportReview(
      accessToken: accessToken,
      reviewId: reviewId,
      reason: reason,
    );
  }

  Future<dynamic> reportUser({
    required String accessToken,
    required String reportedProfileId,
    required String reason,
    required String description,
  }) async {
    return await apiClient.reportUser(
      accessToken: accessToken,
      reportedProfileId: reportedProfileId,
      reason: reason,
      description: description,
    );
  }

  Future<dynamic> getReviews({
    required String accessToken,
    required String entityId,
    int page = 1,
    int limit = 10,
    String? sort,
  }) {
    return apiClient.getReviews(
      accessToken: accessToken,
      entityId: entityId,
      page: page,
      limit: limit,
      sort: sort,
    );
  }

  Future<dynamic> submitReview({
    required String accessToken,
    required String entityId,
    required int rating,
    required String reviewText,
  }) {
    return apiClient.submitReview(
      accessToken: accessToken,
      entityId: entityId,
      rating: rating,
      reviewText: reviewText,
    );
  }
}
