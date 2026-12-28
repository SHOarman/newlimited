import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/data/follower_remote_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';

class FollowerRepoImpl extends FollowerRepository {
  final AuthLocalDataSource localDataSource;
  final FollowerRemoteDS remoteDS;
  FollowerRepoImpl({required this.localDataSource, required this.remoteDS});
  @override
  Future<FollowerListResult> getFollowersSummary(
    String userId, {
    String? search,
  }) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      try {
        return await remoteDS.getFollowersSummary(
          accessToken,
          userId,
          search: search,
        );
      } catch (e) {
        throw Exception('Failed to fetch followers: $e');
      }
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<List<Follower?>> getFollowersOfUser(
    String userId, {
    String? search,
  }) async {
    final result = await getFollowersSummary(userId, search: search);
    return result.users;
  }

  @override
  Future<dynamic> followUser(String userId) {
    // Implementation for following a user
    throw UnimplementedError();
  }

  @override
  Future<dynamic> unfollowUser(String userId) {
    // Implementation for unfollowing a user
    throw UnimplementedError();
  }

  @override
  Future<dynamic> followRequestSend(String userId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      try {
        return await remoteDS.sendFollowRequest(accessToken, userId);
      } catch (e) {
        throw Exception('Failed to send follow request: $e');
      }
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> unFollowRequest(String userId) async {
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      try {
        return await remoteDS.unFollowRequest(accessToken, userId);
      } catch (e) {
        throw Exception('Failed to send unfollow request: $e');
      }
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> toggleFollowStatus(bool isFollowing, String userId) {
    // TODO: implement toggleFollowStatus
    if (isFollowing) {
      return unFollowRequest(userId);
    } else {
      return followRequestSend(userId);
    }
  }

  @override
  Future<List<Follower?>> getFollowingsOfUser(
    String userId, {
    String? search,
  }) async {
    // Implementation for fetching followings
    final accessToken = await localDataSource.getToken();
    if (accessToken != null) {
      try {
        List<Follower?> followingsData = await remoteDS.getFollowingsOfUsers(
          accessToken,
          userId,
          search: search,
        );
        // Convert the list of strings to a list of Follower objects
        return followingsData;
      } catch (e) {
        throw Exception('Failed to fetch followings: $e');
      }
    } else {
      throw Exception('No access token found');
    }
  }
}
