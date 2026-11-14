import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/groups/data/group_remote_datasource.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';
import 'package:limlit_new/modules/social/groups/domain/group_repository.dart';

class GroupRepositoryImpl implements GroupRepository {
  final GroupRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  GroupRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  Future<String> _getToken() async {
    final token = await localDataSource.getToken();
    if (token != null && token.isNotEmpty) {
      return token;
    }
    throw Exception('No access token found');
  }

  @override
  Future<GroupModel> createGroup(Map<String, dynamic> groupData) async {
    final token = await _getToken();
    final response = await remoteDataSource.createGroup(token, groupData);
    final data = response['data'] ?? response;
    return GroupModel.fromJson(data);
  }

  @override
  Future<GroupModel> getGroupById(String groupId) async {
    final token = await _getToken();
    final response = await remoteDataSource.getGroupById(token, groupId);
    final data = response['data'] ?? response;
    return GroupModel.fromJson(data);
  }

  @override
  Future<List<GroupModel>> getGroups() async {
    final token = await _getToken();
    final response = await remoteDataSource.getGroups(token);
    final List<dynamic> list = response['data'] ?? response;
    final groups = list.map((json) => GroupModel.fromJson(json)).toList();

    try {
      await Future.wait(groups.map((group) async {
        try {
          final membersResp = await remoteDataSource.getGroupMembers(token, group.id);
          final List<dynamic>? membersList = membersResp['data'] is List ? membersResp['data'] : null;
          if (membersList != null) {
            GroupModel.updateKnownMemberCount(group.id, membersList.length);
          }
        } catch (_) {}
      }));
    } catch (_) {}

    return groups.map((g) {
      final actualCount = GroupModel.getKnownMemberCount(g.id, g.membersCount);
      return g.copyWith(membersCount: actualCount);
    }).toList();
  }

  @override
  Future<GroupModel> updateGroup(String groupId, Map<String, dynamic> updateData) async {
    final token = await _getToken();
    final response = await remoteDataSource.updateGroup(token, groupId, updateData);
    final data = response['data'] ?? response;
    return GroupModel.fromJson(data);
  }

  @override
  Future<dynamic> deleteGroup(String groupId) async {
    final token = await _getToken();
    return remoteDataSource.deleteGroup(token, groupId);
  }

  @override
  Future<dynamic> joinGroup(String groupId) async {
    final token = await _getToken();
    return remoteDataSource.joinGroup(token, groupId);
  }

  @override
  Future<dynamic> leaveGroup(String groupId) async {
    final token = await _getToken();
    return remoteDataSource.leaveGroup(token, groupId);
  }

  @override
  Future<dynamic> inviteToGroup(String groupId, String userId) async {
    final token = await _getToken();
    return remoteDataSource.inviteToGroup(token, groupId, userId);
  }

  @override
  Future<dynamic> respondToGroupInvitation(String groupId, String status) async {
    final token = await _getToken();
    return remoteDataSource.respondToGroupInvitation(token, groupId, status);
  }

  @override
  Future<List<GroupMemberModel>> getGroupMembers(String groupId) async {
    final token = await _getToken();
    final response = await remoteDataSource.getGroupMembers(token, groupId);
    final List<dynamic> list = response['data'] ?? response;
    return list.map((json) => GroupMemberModel.fromJson(json)).toList();
  }

  @override
  Future<dynamic> removeGroupMember(String groupId, String groupMemberId) async {
    final token = await _getToken();
    return remoteDataSource.removeGroupMember(token, groupId, groupMemberId);
  }

  @override
  Future<dynamic> updateGroupMemberRole(String groupId, String groupMemberId, String role) async {
    final token = await _getToken();
    return remoteDataSource.updateGroupMemberRole(token, groupId, groupMemberId, role);
  }
}
