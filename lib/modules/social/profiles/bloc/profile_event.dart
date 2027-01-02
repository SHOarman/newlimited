
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';

abstract class ProfileEvent {}

class FetchProfileData extends ProfileEvent {
  final bool forceRefresh;
  FetchProfileData({this.forceRefresh = false});
}

class FetchProfileDataById extends ProfileEvent {
  final String id;
  final bool forceRefresh;
  FetchProfileDataById(this.id, {this.forceRefresh = false});
}

class ChangeTab extends ProfileEvent {
  final int index;
  ChangeTab(this.index);
}

class UpdateProfileSubmitted extends ProfileEvent {
  final String? fullName;
  final String? username;
  final String? bio;
  final String? about;
  final String? city;
  final String? country;
  final String? gender;
  final String? relationshipStatus;
  final String? familyMembers;
  final List<WorkExperienceModel>? workExperience;
  final List<EducationDetailModel>? educationDetails;
  final bool? isProfileLocked;
  final DateTime? dob;
  final dynamic profilePicture;
  final dynamic coverPhoto;
  final String? email;
  final String? phone;

  UpdateProfileSubmitted({
    this.fullName,
    this.username,
    this.bio,
    this.about,
    this.city,
    this.country,
    this.gender,
    this.relationshipStatus,
    this.familyMembers,
    this.workExperience,
    this.educationDetails,
    this.isProfileLocked,
    this.dob,
    this.profilePicture,
    this.coverPhoto,
    this.email,
    this.phone,
  });
}

// 🔹 NEW: Event to fetch specific media (Images/Videos) for the tabs
class FetchTabMedia extends ProfileEvent {
  final String userId;
  final String tabType; // "image" or "videos"
  FetchTabMedia({required this.userId, required this.tabType});
}

// 🔹 NEW: Events for Social Interactions on the Profile Page
class ToggleFollowUser extends ProfileEvent {
  final String targetUserId;
  final bool
  isFollowing; // To determine if we should call follow or unfollow API
  ToggleFollowUser({required this.targetUserId, required this.isFollowing});
}

class AddFriendRequest extends ProfileEvent {
  final String targetUserId;
  AddFriendRequest({required this.targetUserId});
}

class CancelFriendRequest extends ProfileEvent {
  final String targetUserId;
  final String? requestId;
  final bool isUnfriend;
  CancelFriendRequest({
    required this.targetUserId,
    this.requestId,
    this.isUnfriend = false,
  });
}

class AcceptFriendRequestOnProfile extends ProfileEvent {
  final String targetUserId;
  final String requestId;
  AcceptFriendRequestOnProfile({
    required this.targetUserId,
    this.requestId = '',
  });
}

class RejectFriendRequestOnProfile extends ProfileEvent {
  final String targetUserId;
  final String requestId;
  RejectFriendRequestOnProfile({
    required this.targetUserId,
    this.requestId = '',
  });
}

// 🔹 NEW: Event for Pagination (Load More)
class LoadMoreTabMedia extends ProfileEvent {
  final String userId;
  final String tabType;
  LoadMoreTabMedia({required this.userId, required this.tabType});
}

class DeleteAccount extends ProfileEvent {}

class ResetProfileRequested extends ProfileEvent {}

class ToggleProfilePostSaved extends ProfileEvent {
  final String postId;
  final void Function(bool isSaved, int saveCount)? onCompleted;
  ToggleProfilePostSaved(this.postId, {this.onCompleted});
}

class SyncProfilePostSaved extends ProfileEvent {
  final String postId;
  final bool isSaved;
  final int? totalSaveCount;
  SyncProfilePostSaved({
    required this.postId,
    required this.isSaved,
    this.totalSaveCount,
  });
}

class ToggleProfilePostReaction extends ProfileEvent {
  final String postId;
  final String reaction;
  final bool isRemoving;

  ToggleProfilePostReaction({
    required this.postId,
    required this.reaction,
    this.isRemoving = false,
  });
}

class SyncProfilePostReaction extends ProfileEvent {
  final String postId;
  final bool isReacted;
  final String userReaction;
  final int totalLikeCount;

  SyncProfilePostReaction({
    required this.postId,
    required this.isReacted,
    required this.userReaction,
    required this.totalLikeCount,
  });
}

class RemoveProfileHighlight extends ProfileEvent {
  final String highlightId;
  RemoveProfileHighlight(this.highlightId);
}

class UpdateProfileHighlightTitle extends ProfileEvent {
  final String highlightId;
  final String title;
  UpdateProfileHighlightTitle({required this.highlightId, required this.title});
}
