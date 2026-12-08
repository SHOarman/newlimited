// States
import 'dart:io';

import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

enum StoryViewType { gallery, textEditor, imagePreview }

enum GalleryFilter { recent, videos, favorites, albums }

class StoryState {
  final StoryViewType viewType;
  final GalleryFilter selectedFilter;
  final File? selectedImage;
  final List<File> selectedImages;
  final int gradientIndex;
  final bool isPosting;
  final bool isDeleting;
  final bool isSendingReaction;

  StoryState({
    this.viewType = StoryViewType.gallery,
    this.selectedFilter = GalleryFilter.recent,
    this.selectedImage,
    this.selectedImages = const [],
    this.gradientIndex = 0,
    this.isPosting = false,
    this.isDeleting = false,
    this.isSendingReaction = false,
  });

  StoryState copyWith({
    StoryViewType? viewType,
    GalleryFilter? selectedFilter,
    File? selectedImage,
    List<File>? selectedImages,
    int? gradientIndex,
    bool? isPosting,
    bool? isDeleting,
    bool? isSendingReaction,
  }) {
    return StoryState(
      viewType: viewType ?? this.viewType,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      selectedImage: selectedImage ?? this.selectedImage,
      selectedImages: selectedImages ?? this.selectedImages,
      gradientIndex: gradientIndex ?? this.gradientIndex,
      isPosting: isPosting ?? this.isPosting,
      isDeleting: isDeleting ?? this.isDeleting,
      isSendingReaction: isSendingReaction ?? this.isSendingReaction,
    );
  }
}

class StoryInitial extends StoryState {}

class StoryLoading extends StoryState {}

class StoryLoaded extends StoryState {
  final List<UserStoryGroup> storyGroups;
  StoryLoaded(this.storyGroups);
}

class StoryPlaying extends StoryState {
  final double progress;
  StoryPlaying(this.progress);
}

class StoryFinished extends StoryState {}

class StoryError extends StoryState {
  final String message;
  StoryError(this.message);
}

class StoryPostFailure extends StoryState {
  final String error;
  StoryPostFailure(this.error);
}

class StoryReactionFailure extends StoryState {
  final String storyId;
  final String reaction;
  StoryReactionFailure(this.storyId, this.reaction);
}

class StoryReactionSuccess extends StoryState {
  final String storyId;
  final String reaction;
  StoryReactionSuccess(this.storyId, this.reaction);
}

class FollowRequestSentSuccess extends StoryState {
  final String userId;
  FollowRequestSentSuccess(this.userId);
}

class FollowRequestSentFailure extends StoryState {
  final String userId;
  FollowRequestSentFailure(this.userId);
}

class UnfollowRequestSentSuccess extends StoryState {
  final String userId;
  UnfollowRequestSentSuccess(this.userId);
}

class UnfollowRequestSentFailure extends StoryState {
  final String userId;
  UnfollowRequestSentFailure(this.userId);
}

class FriendsInitial extends StoryState {}

class FriendsLoading extends StoryState {}

class FriendListLoadFailure extends StoryState {}

class FriendsLoaded extends StoryState {
  final List<Friend> friends;

  FriendsLoaded({
    required this.friends,
  });

}

class FriendSuccess extends StoryState {
  final List<FriendRequest> friendRequests;
  final List<FriendSuggestion> friendSuggestions;
  final List<Friend> friends;
  FriendSuccess(this.friendRequests, this.friendSuggestions, this.friends);
}

class FriendsError extends StoryState {
  final String message;
  FriendsError(this.message);
}

class StoryPostSuccess extends StoryState {}

final Map<String, Map<String, String>> localStoryUserReactions = {};

class StoryViewerModel {
  final String id;
  final String fullName;
  final String username;
  final String avatarUrl;
  final bool isFollowing;
  final bool isVerified;
  final DateTime? viewedAt;
  final String? reaction;

  StoryViewerModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.avatarUrl,
    required this.isFollowing,
    required this.isVerified,
    this.viewedAt,
    this.reaction,
  });

  factory StoryViewerModel.fromJson(Map<String, dynamic> json, String storyId) {
    print("👀 StoryViewer JSON: $json");
    String? parsedReaction;
    if (json['reaction'] != null) {
      if (json['reaction'] is Map) {
        parsedReaction = json['reaction']['emoji']?.toString() ?? json['reaction']['type']?.toString();
      } else {
        parsedReaction = json['reaction'].toString();
      }
    }
    parsedReaction ??= json['emoji']?.toString();
    parsedReaction ??= json['reaction_type']?.toString();
    parsedReaction ??= json['reactionType']?.toString();
    parsedReaction ??= json['reaction_emoji']?.toString();
    parsedReaction ??= json['user_reaction']?.toString();



    return StoryViewerModel(
      id: json['id'] ?? '',
      fullName: json['full_name'] ?? '',
      username: json['username'] ?? '',
      avatarUrl: json['avatar_url'] ?? '',
      isFollowing: json['is_following'] ?? false,
      isVerified: json['is_verified'] ?? false,
      viewedAt: json['viewed_at'] != null ? DateTime.tryParse(json['viewed_at']) : null,
      reaction: parsedReaction,
    );
  }
}

class StoryViewersLoaded extends StoryState {
  final List<StoryViewerModel> viewers;
  StoryViewersLoaded({required this.viewers});
}

class StoryViewersLoading extends StoryState {}

class StoryViewersError extends StoryState {
  final String message;
  StoryViewersError(this.message);
}

class StoryReactionsLoaded extends StoryState {
  final String storyId;
  final List<Map<String, dynamic>> reactions;
  StoryReactionsLoaded({required this.storyId, required this.reactions});
}

class StoryReactionsError extends StoryState {
  final String message;
  StoryReactionsError(this.message);
}

