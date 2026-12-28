import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';

abstract class FollowerRepository {
  Future<FollowerListResult> getFollowersSummary(
    String userId, {
    String? search,
  });
  Future<List<Follower?>> getFollowersOfUser(String userId, {String? search});
  Future<dynamic> followUser(String userId);
  Future<dynamic> unfollowUser(String userId);
  Future<dynamic> toggleFollowStatus(bool isFollowing, String userId);

  Future<dynamic> followRequestSend(String userId);
  Future<dynamic> unFollowRequest(String userId);

  Future<List<Follower?>> getFollowingsOfUser(String userId, {String? search});
}
