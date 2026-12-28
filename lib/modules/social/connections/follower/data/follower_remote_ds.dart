import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';

class FollowerRemoteDS {
  final ApiClient apiClient;
  FollowerRemoteDS(this.apiClient);

  Future<FollowerListResult> getFollowersSummary(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    return apiClient.getFollowersWithSummary(
      accessToken,
      userId,
      search: search,
    );
  }

  Future<List<Follower?>> getFollowersOfUsers(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    return apiClient.getFollowers(accessToken, userId, search: search);
  }

  Future<List<Follower?>> getFollowingsOfUsers(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    return apiClient.getFollowings(accessToken, userId, search: search);
  }

  Future<dynamic> sendFollowRequest(String accessToken, String userId) async {
    return apiClient.sendFollowRequest(accessToken, userId);
  }

  Future<dynamic> unFollowRequest(String accessToken, String userId) async {
    return apiClient.sendUnfollowRequest(accessToken, userId);
  }
}
