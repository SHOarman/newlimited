import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';

class FriendLocalDs {
  final ApiClient apiClient;
  FriendLocalDs(this.apiClient);

  Future<List<Friend>?> getFriends(String accessToken) async {
    return apiClient.getFriendList(accessToken);
  }

  Future<List<FriendRequest>?> getFriednRequestRecived(
    String accessToken,
  ) async {
    return apiClient.getFriendsReqRe(accessToken);
  }

  Future<List<FriendRequest>> getFriendRequestsSent(
    String accessToken,
  ) async {
    return apiClient.getFriendsReqSent(accessToken);
  }

  Future<List<FriendSuggestion>?> get(String accessToken) async {
    return apiClient.getFriendSuggestion(accessToken);
  }

  Future<dynamic> sendFriendRequest(String accessToken, String friendId) async {
    return apiClient.sendFriendRequest(accessToken, friendId);
  }

  Future<dynamic> call(
    String accessToken,
    String requestId,
    String friendId,
    String privacyLevel,
  ) async {
    return apiClient.sendFriendRequestAccept(
      accessToken,
      requestId,
      friendId,
      privacyLevel,
    );
  }

  Future<dynamic> cancelFriendRequest(
    String accessToken,
    String friendId,
  ) async {
    return apiClient.sendCancleFriendRequest(accessToken, friendId);
  }

  Future<dynamic> followUser(String accessToken, String userId) async {
    return apiClient.sendFollowRequest(accessToken, userId);
  }

  Future<dynamic> unfollowUser(String accessToken, String userId) async {
    return apiClient.sendUnfollowRequest(accessToken, userId);
  }

  Future<bool> sendFriendRequestReject(
    String accessToken,
    String requestId,
  ) async {
    return apiClient.sendFriendRequestReject(accessToken, requestId);
  }
}
