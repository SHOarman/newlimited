import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';

abstract class ProfileState {}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileError extends ProfileState {
  final String message;
  ProfileError(this.message);
}

class ProfileSuccess extends ProfileState {
  final ProfileModel? profile;
  ProfileSuccess(this.profile);
}

class ProfileLoaded extends ProfileState {
  final ProfileModel user;
  final int selectedTabIndex;
  final List<StoryModel?>? userStories;
  final List<PostModel?>? userPosts;
  final List<Friend?>? friends;
  final List<PostModel>? userImages;
  final List<ProfilePhotoItem>? userPhotos;
  final List<PostModel>? userVideos;
  final bool isMediaLoading;
  final String? postsError;
  final int? postsErrorStatusCode;
  final String? mediaError;
  final int? mediaErrorStatusCode;
  final String? friendsError;
  final int? friendsErrorStatusCode;

  final List<HighlightData>? highlights;

  ProfileLoaded({
    required this.user,
    this.selectedTabIndex = 0,
    this.userStories,
    this.userPosts,
    this.friends,
    this.userImages,
    this.userPhotos,
    this.userVideos,
    this.isMediaLoading = false,
    this.postsError,
    this.postsErrorStatusCode,
    this.mediaError,
    this.mediaErrorStatusCode,
    this.friendsError,
    this.friendsErrorStatusCode,
    this.highlights,
  });

  ProfileLoaded copyWith({
    ProfileModel? user,
    int? selectedTabIndex,
    List<StoryModel?>? userStories,
    List<PostModel?>? userPosts,
    List<Friend?>? friends,
    List<PostModel>? userImages,
    List<ProfilePhotoItem>? userPhotos,
    List<PostModel>? userVideos,
    bool? isMediaLoading,
    String? postsError,
    int? postsErrorStatusCode,
    bool clearPostsError = false,
    String? mediaError,
    int? mediaErrorStatusCode,
    bool clearMediaError = false,
    String? friendsError,
    int? friendsErrorStatusCode,
    bool clearFriendsError = false,
    List<HighlightData>? highlights,
  }) {
    return ProfileLoaded(
      user: user ?? this.user,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      userStories: userStories ?? this.userStories,
      userPosts: userPosts ?? this.userPosts,
      friends: friends ?? this.friends,
      userImages: userImages ?? this.userImages,
      userPhotos: userPhotos ?? this.userPhotos,
      userVideos: userVideos ?? this.userVideos,
      isMediaLoading: isMediaLoading ?? this.isMediaLoading,
      postsError: clearPostsError ? null : (postsError ?? this.postsError),
      postsErrorStatusCode: clearPostsError
          ? null
          : (postsErrorStatusCode ?? this.postsErrorStatusCode),
      mediaError: clearMediaError ? null : (mediaError ?? this.mediaError),
      mediaErrorStatusCode: clearMediaError
          ? null
          : (mediaErrorStatusCode ?? this.mediaErrorStatusCode),
      friendsError:
          clearFriendsError ? null : (friendsError ?? this.friendsError),
      friendsErrorStatusCode: clearFriendsError
          ? null
          : (friendsErrorStatusCode ?? this.friendsErrorStatusCode),
      highlights: highlights ?? this.highlights,
    );
  }
}

class UpdateProfileLoading extends ProfileState {}

class UpdateProfileSuccess extends ProfileState {
  final String message;
  UpdateProfileSuccess(this.message);
}

class UpdateProfileFailure extends ProfileState {
  final String error;
  UpdateProfileFailure(this.error);
}

class DeleteSucess extends ProfileState {
  final String message;
  DeleteSucess(this.message);
}

class DeleteError extends ProfileState {
  final String error;
  DeleteError(this.error);
}
