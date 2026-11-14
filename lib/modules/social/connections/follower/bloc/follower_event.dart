// Events
abstract class FollowerEvent {}

class FetchFollowers extends FollowerEvent {
  final String userId;
  FetchFollowers(this.userId);
}

class FetchFollowings extends FollowerEvent {
  final String userId;
  FetchFollowings(this.userId);
}

class ToggleFollow extends FollowerEvent {
  final bool isFollowing; // The ID of the follow relationship
  final String userId; // The ID of the user to follow/unfollow
  final String listOwnerId; // The ID of the list owner
  ToggleFollow(this.isFollowing, this.userId, this.listOwnerId);
}
