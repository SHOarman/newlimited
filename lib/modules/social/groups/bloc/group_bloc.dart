import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/domain/group_repository.dart';

class GroupBloc extends Bloc<GroupEvent, GroupState> {
  final GroupRepository groupRepository;

  GroupBloc(this.groupRepository) : super(GroupInitial()) {
    on<CreateGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        final group = await groupRepository.createGroup(event.groupData);
        emit(GroupDetailsLoaded(group));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<FetchGroupDetailsEvent>((event, emit) async {
      emit(GroupDetailsLoading());
      try {
        final group = await groupRepository.getGroupById(event.groupId);
        emit(GroupDetailsLoaded(group));
      } catch (e) {
        emit(GroupDetailsError(e.toString()));
      }
    });

    on<FetchGroupsListEvent>((event, emit) async {
      emit(GroupsListLoading());
      try {
        final results = await Future.wait([
          groupRepository.getGroups(
            tab: 'my',
            page: 1,
            limit: 20,
            search: event.search,
          ),
          groupRepository.getGroups(
            tab: 'discover',
            page: 1,
            limit: 20,
            search: event.search,
            excludeJoined: true,
          ),
        ]);
        emit(GroupsListLoaded(
          results[0],
          discoverGroups: results[1],
        ));
      } catch (e) {
        emit(GroupsListError(e.toString()));
      }
    });

    on<UpdateGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        final group = await groupRepository.updateGroup(event.groupId, event.updateData);
        emit(GroupDetailsLoaded(group));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<DeleteGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.deleteGroup(event.groupId);
        GroupModel.knownMemberCounts.remove(event.groupId);
        final feedBloc = FeedBloc.activeInstance;
        if (feedBloc != null && !feedBloc.isClosed) {
          feedBloc.add(RemoveGroupPostsFromFeed(event.groupId));
        }
        emit(GroupActionSuccess("Group deleted successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<JoinGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.joinGroup(event.groupId);
        emit(GroupActionSuccess("Joined group successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<LeaveGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.leaveGroup(event.groupId);
        emit(GroupActionSuccess("Left group successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<InviteToGroupEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.inviteToGroup(event.groupId, event.userId);
        emit(GroupActionSuccess("User invited successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<RespondToInvitationEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.respondToGroupInvitation(event.groupId, event.status);
        emit(GroupActionSuccess("Invitation responded successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<FetchGroupMembersEvent>((event, emit) async {
      emit(GroupMembersLoading());
      try {
        final members = await groupRepository.getGroupMembers(event.groupId);
        emit(GroupMembersLoaded(members));
      } catch (e) {
        emit(GroupMembersError(e.toString()));
      }
    });

    on<RemoveGroupMemberEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.removeGroupMember(event.groupId, event.groupMemberId);
        emit(GroupActionSuccess("Member removed successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });

    on<UpdateGroupMemberRoleEvent>((event, emit) async {
      emit(GroupLoading());
      try {
        await groupRepository.updateGroupMemberRole(event.groupId, event.groupMemberId, event.role);
        emit(GroupActionSuccess("Member role updated successfully"));
      } catch (e) {
        emit(GroupFailure(e.toString()));
      }
    });
  }
}
