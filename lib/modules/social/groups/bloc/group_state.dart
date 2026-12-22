import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';

abstract class GroupState {}

class GroupInitial extends GroupState {}

// Create/Update/Generic Action States
class GroupLoading extends GroupState {}
class GroupActionSuccess extends GroupState {
  final String message;
  GroupActionSuccess(this.message);
}
class GroupFailure extends GroupState {
  final String error;
  GroupFailure(this.error);
}

// Group Details States
class GroupDetailsLoading extends GroupState {}
class GroupDetailsLoaded extends GroupState {
  final GroupModel group;
  GroupDetailsLoaded(this.group);
}
class GroupDetailsError extends GroupState {
  final String error;
  GroupDetailsError(this.error);
}

// Groups List States
class GroupsListLoading extends GroupState {}
class GroupsListLoaded extends GroupState {
  final List<GroupModel> groups;
  final List<GroupModel> discoverGroups;
  GroupsListLoaded(this.groups, {this.discoverGroups = const []});
}
class GroupsListError extends GroupState {
  final String error;
  GroupsListError(this.error);
}

// Group Members States
class GroupMembersLoading extends GroupState {}
class GroupMembersLoaded extends GroupState {
  final List<GroupMemberModel> members;
  GroupMembersLoaded(this.members);
}
class GroupMembersError extends GroupState {
  final String error;
  GroupMembersError(this.error);
}
