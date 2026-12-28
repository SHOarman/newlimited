// Events
abstract class FollowerEvent {}

class FetchFollowers extends FollowerEvent {
  final String userId;
  final String? search;
  FetchFollowers(this.userId, {this.search});
}

class FetchFollowings extends FollowerEvent {
  final String userId;
  final String? search;
  FetchFollowings(this.userId, {this.search});
}

class ToggleFollow extends FollowerEvent {
  final bool isFollowing; // The ID of the follow relationship
  final String userId; // The ID of the user to follow/unfollow
  final String listOwnerId; // The ID of the list owner
  final String? activeSearch;
  ToggleFollow(
    this.isFollowing,
    this.userId,
    this.listOwnerId, {
    this.activeSearch,
  });
}
