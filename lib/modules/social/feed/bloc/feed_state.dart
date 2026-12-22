import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

abstract class FeedState {}

class FeedInitial extends FeedState {}

class FeedLoading extends FeedState {}

class FeedFailure extends FeedState {
  final String error;
  FeedFailure(this.error);
}

class FeedSuccess extends FeedState {
  final List<PostModel>? posts;
  FeedSuccess(this.posts);
}

class FeedTabData {
  final List<PostModel> posts;
  final String nextCursor;
  final bool hasNextPage;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final String? error;

  const FeedTabData({
    this.posts = const [],
    this.nextCursor = '',
    this.hasNextPage = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
  });

  FeedTabData copyWith({
    List<PostModel>? posts,
    String? nextCursor,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    String? error,
    bool clearError = false,
  }) {
    return FeedTabData(
      posts: posts ?? this.posts,
      nextCursor: nextCursor ?? this.nextCursor,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FeedLoaded extends FeedState {
  static String tabKey(String tab, {bool isReels = false}) =>
      '${isReels ? 'reels' : 'feed'}:$tab';

  final UserDetails? userDetails;
  final List<PostModel> allPosts;
  final List<PostModel> visiblePosts;
  final Map<String, FeedTabData> tabFeeds;
  final List<UserStoryGroup>? stories;
  final List<StoryModel>? userStories;

  // Profile data
  final String? userName;
  final String? userId;


  final String? appliedFilter;

  final Map<String, String> selectedPollOptions;

  final List<Friend> friends;
  final List<FriendRequest> friendRequests;
  final List<FriendSuggestion> friendSuggestions;
  final bool isLoadingFriends;

  final int groupCount;
  final int connectionsCount;


  final int currentPage;
  final bool hasReachedMax;
  final bool isLoadingMore;

  FeedTabData tabData(String tab, {bool isReels = false}) {
    return tabFeeds[tabKey(tab, isReels: isReels)] ?? const FeedTabData();
  }

  FeedLoaded({
    this.userDetails,
    required this.allPosts,
    required this.visiblePosts,
    this.tabFeeds = const {},
    this.stories,
    this.userStories,
    this.userName,
    this.userId,
    this.appliedFilter,
    this.selectedPollOptions = const {},
    this.friends = const [],
    this.friendRequests = const [],
    this.friendSuggestions = const [],
    this.isLoadingFriends = false,
    this.groupCount = 0,
    this.connectionsCount = 0,
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isLoadingMore = false,
  });

  FeedLoaded copyWith({
    UserDetails? userDetails,
    List<PostModel>? allPosts,
    List<PostModel>? visiblePosts,
    Map<String, FeedTabData>? tabFeeds,
    List<UserStoryGroup>? stories,
    List<StoryModel>? userStories,
    String? appliedFilter,
    Map<String, String>? selectedPollOptions,
    String? userName,
    String? userId,
    List<Friend>? friends,
    List<FriendRequest>? friendRequests,
    List<FriendSuggestion>? friendSuggestions,
    bool? isLoadingFriends,
    int? groupCount,
    int? connectionsCount,
    int? currentPage,
    bool? hasReachedMax,
    bool? isLoadingMore,
  }) {
    return FeedLoaded(
      userDetails: userDetails ?? this.userDetails,
      allPosts: allPosts ?? this.allPosts,
      visiblePosts: visiblePosts ?? this.visiblePosts,
      tabFeeds: tabFeeds ?? this.tabFeeds,
      stories: stories ?? this.stories,
      userStories: userStories ?? this.userStories,
      appliedFilter: appliedFilter ?? this.appliedFilter,
      selectedPollOptions: selectedPollOptions ?? this.selectedPollOptions,
      userName: userName ?? this.userName,
      userId: userId ?? this.userId,
      friends: friends ?? this.friends,
      friendRequests: friendRequests ?? this.friendRequests,
      friendSuggestions: friendSuggestions ?? this.friendSuggestions,
      isLoadingFriends: isLoadingFriends ?? this.isLoadingFriends,
      groupCount: groupCount ?? this.groupCount,
      connectionsCount: connectionsCount ?? this.connectionsCount,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class FriendsError extends FeedState {
  final String message;
  FriendsError(this.message);
}

class SavePostSuccess extends FeedState {
  final String message;
  SavePostSuccess(this.message);
}

class SavePostError extends FeedState {
  final String message;
  SavePostError(this.message);
}
