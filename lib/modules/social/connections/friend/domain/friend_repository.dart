import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';

abstract class FriendRepository {
  Future<List<Friend>?> getFriends();
  Future<List<FriendRequest>?> getFriendsReqRe();
  Future<List<FriendRequest>> getFriendsReqSent();
  Future<List<FriendSuggestion>?> getFriendSuggestion();
  Future<dynamic> sendFriendRequest(String friendId);
  Future<dynamic> sendFriendRequestAccept(
    String requestId,
    String friendId,
    String privacyLevel,
  );

  Future<dynamic> cancleFriendRequestOrDelete(String friendId);

  Future<dynamic> followUser(String userId);

  Future<dynamic> unfollowUser(String userId);

  Future<bool> sendFriendRequestReject(String requestId);
}
