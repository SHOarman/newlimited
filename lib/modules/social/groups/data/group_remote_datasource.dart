import 'package:limlit_new/core/network/api_client.dart';

class GroupRemoteDataSource {
  final ApiClient apiClient;

  GroupRemoteDataSource(this.apiClient);

  Future<dynamic> createGroup(
    String accessToken,
    Map<String, dynamic> groupData,
  ) async {
    return apiClient.createGroup(accessToken, groupData);
  }

  Future<dynamic> getGroupById(
    String accessToken,
    String groupId,
  ) async {
    return apiClient.getGroupById(accessToken, groupId);
  }

  Future<dynamic> getGroups(
    String accessToken, {
    String? tab,
    int page = 1,
    int limit = 20,
    String? search,
    bool excludeJoined = false,
  }) async {
    return apiClient.getGroups(
      accessToken,
      tab: tab,
      page: page,
      limit: limit,
      search: search,
      excludeJoined: excludeJoined,
    );
  }

  Future<dynamic> updateGroup(
    String accessToken,
    String groupId,
    Map<String, dynamic> updateData,
  ) async {
    return apiClient.updateGroup(accessToken, groupId, updateData);
  }

  Future<dynamic> deleteGroup(
    String accessToken,
    String groupId,
  ) async {
    return apiClient.deleteGroup(accessToken, groupId);
  }

  Future<dynamic> joinGroup(
    String accessToken,
    String groupId,
  ) async {
    return apiClient.joinGroup(accessToken, groupId);
  }

  Future<dynamic> leaveGroup(
    String accessToken,
    String groupId,
  ) async {
    return apiClient.leaveGroup(accessToken, groupId);
  }

  Future<dynamic> inviteToGroup(
    String accessToken,
    String groupId,
    String userId,
  ) async {
    return apiClient.inviteToGroup(accessToken, groupId, userId);
  }

  Future<dynamic> respondToGroupInvitation(
    String accessToken,
    String groupId,
    String status,
  ) async {
    return apiClient.respondToGroupInvitation(accessToken, groupId, status);
  }

  Future<dynamic> getGroupMembers(
    String accessToken,
    String groupId,
  ) async {
    return apiClient.getGroupMembers(accessToken, groupId);
  }

  Future<dynamic> removeGroupMember(
    String accessToken,
    String groupId,
    String groupMemberId,
  ) async {
    return apiClient.removeGroupMember(accessToken, groupId, groupMemberId);
  }

  Future<dynamic> updateGroupMemberRole(
    String accessToken,
    String groupId,
    String groupMemberId,
    String role,
  ) async {
    return apiClient.updateGroupMemberRole(accessToken, groupId, groupMemberId, role);
  }
}
