abstract class GroupEvent {}

class CreateGroupEvent extends GroupEvent {
  final Map<String, dynamic> groupData;
  CreateGroupEvent(this.groupData);
}

class FetchGroupDetailsEvent extends GroupEvent {
  final String groupId;
  FetchGroupDetailsEvent(this.groupId);
}

class FetchGroupsListEvent extends GroupEvent {
  final String? search;
  FetchGroupsListEvent({this.search});
}

class UpdateGroupEvent extends GroupEvent {
  final String groupId;
  final Map<String, dynamic> updateData;
  UpdateGroupEvent(this.groupId, this.updateData);
}

class DeleteGroupEvent extends GroupEvent {
  final String groupId;
  DeleteGroupEvent(this.groupId);
}

class JoinGroupEvent extends GroupEvent {
  final String groupId;
  JoinGroupEvent(this.groupId);
}

class LeaveGroupEvent extends GroupEvent {
  final String groupId;
  LeaveGroupEvent(this.groupId);
}

class InviteToGroupEvent extends GroupEvent {
  final String groupId;
  final String userId;
  InviteToGroupEvent(this.groupId, this.userId);
}

class RespondToInvitationEvent extends GroupEvent {
  final String groupId;
  final String status;
  RespondToInvitationEvent(this.groupId, this.status);
}

class FetchGroupMembersEvent extends GroupEvent {
  final String groupId;
  FetchGroupMembersEvent(this.groupId);
}

class RemoveGroupMemberEvent extends GroupEvent {
  final String groupId;
  final String groupMemberId;
  RemoveGroupMemberEvent(this.groupId, this.groupMemberId);
}

class UpdateGroupMemberRoleEvent extends GroupEvent {
  final String groupId;
  final String groupMemberId;
  final String role;
  UpdateGroupMemberRoleEvent(this.groupId, this.groupMemberId, this.role);
}
