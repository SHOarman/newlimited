import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';

abstract class GroupRepository {
  Future<GroupModel> createGroup(Map<String, dynamic> groupData);
  Future<GroupModel> getGroupById(String groupId);
  Future<List<GroupModel>> getGroups({
    String? tab,
    int page = 1,
    int limit = 20,
    String? search,
    bool excludeJoined = false,
  });
  Future<GroupModel> updateGroup(String groupId, Map<String, dynamic> updateData);
  Future<dynamic> deleteGroup(String groupId);
  Future<dynamic> joinGroup(String groupId);
  Future<dynamic> leaveGroup(String groupId);
  Future<dynamic> inviteToGroup(String groupId, String userId);
  Future<dynamic> respondToGroupInvitation(String groupId, String status);
  Future<List<GroupMemberModel>> getGroupMembers(String groupId);
  Future<dynamic> removeGroupMember(String groupId, String groupMemberId);
  Future<dynamic> updateGroupMemberRole(String groupId, String groupMemberId, String role);
}
