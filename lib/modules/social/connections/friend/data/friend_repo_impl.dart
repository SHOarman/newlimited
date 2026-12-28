import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/data/friend_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';

class FriendRepoImpl extends FriendRepository {
  final AuthLocalDataSource localDataSource;
  final FriendLocalDs friendLocalDs;
  FriendRepoImpl({required this.localDataSource, required this.friendLocalDs});

  @override
  Future<List<FriendSuggestion>?> getFriendSuggestion() async {
    // TODO: implement getFriendSuggestion
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.get(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<FriendRequest>?> getFriendsReqRe() async {
    // TODO: implement getFriendsReqRe
    final token = await localDataSource.getToken();

    if (token != null) {
      return friendLocalDs.getFriednRequestRecived(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<FriendRequest>> getFriendsReqSent() async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.getFriendRequestsSent(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<Friend>?> getFriends() async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.getFriends(token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendFriendRequestAccept(
    String requestId,
    String friendId,
    String privacyLevel,
  ) async {
    // TODO: implement sendFriendRequestAccept
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.call(token, requestId, friendId, privacyLevel);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> sendFriendRequest(String friendId) async {
    // TODO: implement sendFriendRequest
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.sendFriendRequest(token, friendId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> cancleFriendRequestOrDelete(String friendId) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.cancelFriendRequest(token, friendId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> unfollowUser(String userId) async {
    // TODO: implement unfollowUser
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.unfollowUser(token, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> followUser(String userId) async {
    // TODO: implement followUser
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.followUser(token, userId);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<bool> sendFriendRequestReject(String requestId) async {
    // TODO: implement sendFriendRequestReject
    final token = await localDataSource.getToken();
    if (token != null) {
      return friendLocalDs.sendFriendRequestReject(token, requestId);
    } else {
      throw Exception('No access token found');
    }
  }
}
