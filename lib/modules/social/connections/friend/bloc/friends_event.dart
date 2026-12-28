abstract class FriendsEvent {}

class FetchFriendsData extends FriendsEvent {}

class ResetFriendsRequested extends FriendsEvent {}

class AcceptFriendRequest extends FriendsEvent {
  final String id;
  final String friendId;
  AcceptFriendRequest(this.id, this.friendId);
}

class RejectFriendRequest extends FriendsEvent {
  final String id;
  RejectFriendRequest(this.id);
}

class AddFriend extends FriendsEvent {
  final String friendId;
  AddFriend(this.friendId);
}

class CancelFriend extends FriendsEvent {
  final String friendId;
  final String? requestId;
  CancelFriend(this.friendId, {this.requestId});
}

class FollowUser extends FriendsEvent {
  final String userId;
  FollowUser(this.userId);
}

class UnfollowUser extends FriendsEvent {
  final String userId;
  UnfollowUser(this.userId);
}
