import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_views_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';

import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';

class MockProfileRepository implements ProfileRepository {
  bool throwError = false;

  @override
  Future<ProfileModel?> getProfileData() async {
    if (throwError) throw Exception("Failed to fetch profile");
    return ProfileModel.fromJson({
      "id": "123",
      "full_name": "Test User",
      "username": "testuser",
    });
  }

  @override
  Future<ProfileModel?> getProfileDataById(String userId) async {
    return getProfileData();
  }

  @override
  Future<List<PostModel>?> getUserFeeds(String userId) async => [];

  @override
  Future<List<StoryModel?>> getUserStories(String userId) async => [];

  @override
  Future<List<Friend>?> getFriends() async => [];

  @override
  Future<List<Friend>> getUserFriends(
    String userId, {
    int page = 1,
    int limit = 20,
    String? search,
  }) async =>
      [];

  @override
  Future<List<HighlightData>> getHighlights(String userId) async => [];

  @override
  Future<List<StoryHighlight>> fetchHighlightDetails(String id) async => [];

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
  }) async => true;

  @override
  Future<dynamic> remAccount() async => true;

  @override
  Future<dynamic> getProfilePosts({required String userId, required String tabType}) async => null;

  @override
  Future<ProfilePhotosResponse> getProfilePhotos({
    required String userId,
    int page = 1,
    int limit = 30,
  }) async =>
      const ProfilePhotosResponse(photos: []);

  @override
  Future<dynamic> recordProfileView(String profileId, {required bool isGuest}) async => true;

  @override
  Future<ProfileViewsResponse> getProfileViews(String profileId) async =>
      ProfileViewsResponse(profileId: profileId, totalViewCount: 0, uniqueViewers: 0, viewers: []);

  @override
  Future<ProfileViewStats> getProfileViewStats(String profileId) async =>
      ProfileViewStats(
        profileId: profileId,
        totalViews: 0,
        uniqueUsers: 0,
        guestViews: 0,
        manualViews: 0,
      );

  @override
  Future<dynamic> getReviews({
    required String entityId,
    int page = 1,
    int limit = 10,
    String? sort,
  }) async => null;

  @override
  Future<dynamic> submitReview({
    required String entityId,
    required int rating,
    required String reviewText,
  }) async {
    return {"data": {}};
  }

  @override
  Future<dynamic> likeReview(String reviewId) async {
    return {"data": {}};
  }

  @override
  Future<dynamic> deleteReview(String reviewId) async {
    return {"data": {}};
  }

  @override
  Future<dynamic> reportReview({
    required String reviewId,
    required String reason,
  }) async {
    return {"data": {}};
  }

  @override
  Future<dynamic> reportUser({
    required String reportedProfileId,
    required String reason,
    required String description,
  }) async {
    return {"data": {}};
  }
}


void main() {
  group('ProfileBloc Logic & Fetch Diagnosis Test', () {
    late ProfileBloc profileBloc;
    late MockProfileRepository mockRepository;

    setUp(() async {
      await getIt.reset();
      getIt.registerSingleton<AuthLocalDataSource>(
        AuthLocalDataSource(const FlutterSecureStorage()),
      );
      ProfileBloc.clearCache();
      mockRepository = MockProfileRepository();
      profileBloc = ProfileBloc(mockRepository);
    });

    tearDown(() async {
      await profileBloc.close();
      ProfileBloc.clearCache();
      await getIt.reset();
    });

    test('Initial state MUST be ProfileInitial before calling FetchProfileData', () {
      expect(profileBloc.state, isA<ProfileInitial>());
    });

    test('Correctly transitions when FetchProfileData is invoked', () async {
      final expectedResponse = [
        isA<ProfileLoading>(),
        isA<ProfileLoaded>(),
      ];

      expectLater(profileBloc.stream, emitsInOrder(expectedResponse));

      // Trigger the missing event
      profileBloc.add(FetchProfileData());
    });

    test('Transitions into ProfileError on fetch failure', () async {
      mockRepository.throwError = true;

      final expectedResponse = [
        isA<ProfileLoading>(),
        isA<ProfileError>(),
      ];

      expectLater(profileBloc.stream, emitsInOrder(expectedResponse));

      profileBloc.add(FetchProfileData());
    });
  });
}
