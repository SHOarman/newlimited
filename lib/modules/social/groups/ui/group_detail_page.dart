import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_detail_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/edit_group_page.dart';
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart';
import 'package:limlit_new/modules/social/groups/ui/widgets/group_info_tabs.dart';
import 'package:limlit_new/modules/social/groups/ui/widgets/group_pending_requests_tab.dart';
import 'package:limlit_new/modules/social/groups/ui/widgets/group_post_card.dart';

class GroupDetailPage extends StatelessWidget {
  final GroupModel group;

  static const Color primaryColor = Color(0xfff50083);

  static UserDetails? get cachedCurrentUser =>
      GroupDetailController.cachedCurrentUser;

  const GroupDetailPage({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return GetX<GroupDetailController>(
      tag: group.id,
      autoRemove: true,
      init: GroupDetailController(
        initialGroup: group,
        onInitialBlocFetch: () {
          try {
            final bloc = context.read<GroupBloc>();
            bloc.add(FetchGroupDetailsEvent(group.id));
            bloc.add(FetchGroupMembersEvent(group.id));
          } catch (_) {}
        },
      ),
      builder: (controller) {
        final currentGroup = controller.group.value;
        final members = controller.members.toList();
        final isLoadingMembers = controller.isLoadingMembers.value;
        final showRequestsTab =
            controller.isModerator(currentGroup) || controller.canModerate.value;

        return DefaultTabController(
          key: ValueKey('group_tabs_${showRequestsTab ? 4 : 3}'),
          length: showRequestsTab ? 4 : 3,
          child: BlocConsumer<GroupBloc, GroupState>(
            listener: (context, state) {
              if (state is GroupDetailsLoaded) {
                controller.group.value = state.group;
                final feedBloc = FeedBloc.activeInstance;
                if (feedBloc != null && !feedBloc.isClosed) {
                  feedBloc.add(
                    SyncGroupMembershipInFeed(
                      state.group.id,
                      isMember: state.group.isUserOwner || state.group.isMember,
                    ),
                  );
                }
                if (controller.isModerator(state.group)) {
                  controller.fetchPendingPosts();
                }
              } else if (state is GroupMembersLoading) {
                controller.isLoadingMembers.value = true;
              } else if (state is GroupMembersLoaded) {
                controller.members.assignAll(state.members);
                controller.isLoadingMembers.value = false;
                GroupModel.updateKnownMemberCount(group.id, state.members.length);
              } else if (state is GroupMembersError) {
                controller.isLoadingMembers.value = false;
              } else if (state is GroupActionSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message), backgroundColor: Colors.green),
                );
                if (state.message.toLowerCase().contains('deleted')) {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context, true);
                  }
                  return;
                }
                final gid = controller.group.value.id;
                context.read<GroupBloc>().add(FetchGroupDetailsEvent(gid));
                context.read<GroupBloc>().add(FetchGroupMembersEvent(gid));
                controller.fetchGroupPosts();
                if (controller.isModerator(controller.group.value)) {
                  controller.fetchPendingPosts();
                }
              } else if (state is GroupFailure) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.error), backgroundColor: Colors.red),
                );
              }
            },
            builder: (context, state) {
              final isLoadingAction = state is GroupLoading;
              final isOwner = controller.isOwner(currentGroup);
              final isMember = controller.isMember(currentGroup);

              return Scaffold(
                backgroundColor: Colors.grey[50],
                body: NestedScrollView(
                  headerSliverBuilder: (context, _) => [
                    _buildCoverAppBar(context, currentGroup, isOwner, isMember, controller),
                    SliverToBoxAdapter(
                      child: _buildHeaderInfo(
                        context,
                        controller,
                        currentGroup,
                        members,
                        isOwner,
                        isMember,
                        isLoadingAction,
                        isLoadingMembers,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _buildTabBar(controller, showRequestsTab: showRequestsTab),
                    ),
                  ],
                  body: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: TabBarView(
                      children: [
                        _buildDiscussionsTab(context, controller, currentGroup, isMember, members),
                        if (showRequestsTab)
                          GroupPendingRequestsTab(
                            controller: controller,
                            currentGroup: currentGroup,
                            primaryColor: primaryColor,
                          ),
                        GroupAboutTab(
                          currentGroup: currentGroup,
                          primaryColor: primaryColor,
                        ),
                        GroupMembersTab(
                          currentGroup: currentGroup,
                          members: members,
                          isLoadingMembers: isLoadingMembers,
                          currentUserId: controller.currentUserId,
                          primaryColor: primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCoverAppBar(
    BuildContext context,
    GroupModel currentGroup,
    bool isOwner,
    bool isMember,
    GroupDetailController controller,
  ) {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      elevation: 0,
      backgroundColor: primaryColor,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircleAvatar(
          backgroundColor: Colors.black.withValues(alpha: 0.4),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.black.withValues(alpha: 0.4),
            child: IconButton(
              icon: const Icon(Icons.more_horiz, color: Colors.white, size: 20),
              onPressed: () => _showGroupOptions(context, currentGroup, isOwner, isMember, controller),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            currentGroup.coverPhotoUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: currentGroup.coverPhotoUrl,
                    memCacheWidth: 800,
                    fadeInDuration: Duration.zero,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(color: Colors.grey[300]),
                  )
                : Container(color: Colors.pink.withValues(alpha: 0.1)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black.withValues(alpha: 0.5), Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderInfo(
    BuildContext context,
    GroupDetailController controller,
    GroupModel currentGroup,
    List<GroupMemberModel> members,
    bool isOwner,
    bool isMember,
    bool isLoadingAction,
    bool isLoadingMembers,
  ) {
    final displayCount = members.isNotEmpty
        ? members.length
        : GroupModel.getKnownMemberCount(currentGroup.id, currentGroup.membersCount);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            currentGroup.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                currentGroup.privacyLevel == 'PUBLIC' ? Icons.public : Icons.lock_outline,
                size: 16,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 6),
              Text(
                "${currentGroup.privacyLevel == 'PUBLIC' ? 'Public' : 'Private'} Group",
                style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 12),
              Text(
                "•  $displayCount ${displayCount == 1 ? 'member' : 'members'}",
                style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (currentGroup.description.isNotEmpty) ...[
            Text(
              currentGroup.description,
              style: TextStyle(color: Colors.grey[800], fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 46,
                  child: isOwner
                      ? Container(
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.verified_user_outlined, color: primaryColor, size: 19),
                              SizedBox(width: 6),
                              Text(
                                "Owner",
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ElevatedButton(
                          onPressed: isLoadingAction ||
                                  isLoadingMembers ||
                                  (isMember ? !currentGroup.canLeave : !currentGroup.canJoin)
                              ? null
                              : () => _handleJoinLeave(context, currentGroup, isMember),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isMember ? Colors.grey[200] : primaryColor,
                            foregroundColor: isMember ? Colors.black87 : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: isLoadingAction
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(isMember ? Icons.check : Icons.add, size: 20),
                                    const SizedBox(width: 6),
                                    Text(
                                      isMember ? "Joined" : "Join Group",
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ],
                                ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: "http://localhost:8080/api/user/groups/${currentGroup.id}"),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Group link copied!"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text("Share", style: TextStyle(fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey[800],
                      side: BorderSide(color: Colors.grey[300]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(
    GroupDetailController controller, {
    required bool showRequestsTab,
  }) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 8),
      child: Obx(() {
        final pendingCount = controller.pendingCount.value;
        return TabBar(
          labelColor: primaryColor,
          unselectedLabelColor: const Color(0xFF757575),
          indicatorColor: primaryColor,
          indicatorSize: TabBarIndicatorSize.tab,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          tabs: [
            const Tab(text: "Discussions"),
            if (showRequestsTab)
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Requests"),
                    if (pendingCount > 0) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$pendingCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const Tab(text: "About"),
            const Tab(text: "Members"),
          ],
        );
      }),
    );
  }

  Widget _buildDiscussionsTab(
    BuildContext context,
    GroupDetailController controller,
    GroupModel currentGroup,
    bool isMember,
    List<GroupMemberModel> members,
  ) {
    return RefreshIndicator(
      onRefresh: controller.fetchGroupPosts,
      color: primaryColor,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (isMember) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _buildCreatePostBox(context, controller, currentGroup, members),
            ),
            const SizedBox(height: 14),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Text("Recent Posts", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
          ),
          const SizedBox(height: 10),
          Obx(() {
            if (controller.isPrivateForbidden.value) {
              return Card(
                color: Colors.white,
                elevation: 0.5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(Icons.lock_outline, size: 44, color: Colors.grey[500]),
                      const SizedBox(height: 12),
                      const Text(
                        "Join this private group to see posts",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (controller.isLoadingPosts.value) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(color: primaryColor),
                ),
              );
            }
            if (controller.groupPosts.isEmpty) {
              return Card(
                color: Colors.white,
                elevation: 0.5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(Icons.forum_outlined, size: 40, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text(
                        "No posts in this group yet",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              );
            }
            final canPin = controller.isModerator(currentGroup);
            return Column(
              children: controller.groupPosts
                  .map((post) => GroupPostCard(
                        key: ValueKey('group_post_${post.id}'),
                        controller: controller,
                        post: post,
                        currentGroup: currentGroup,
                        primaryColor: primaryColor,
                        canPin: canPin,
                      ))
                  .toList(),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCreatePostBox(
    BuildContext context,
    GroupDetailController controller,
    GroupModel currentGroup,
    List<GroupMemberModel> members,
  ) {
    return Card(
      color: Colors.white,
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: GestureDetector(
          onTap: () => _navigateToCreatePost(context, controller, members, currentGroup),
          child: Row(
            children: [
              Obx(() {
                final avatar = controller.currentUser.value?.profilePicture ?? '';
                return ClipOval(
                  child: avatar.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: avatar,
                          width: 34,
                          height: 34,
                          memCacheWidth: 120,
                          fadeInDuration: Duration.zero,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => const CircleAvatar(radius: 17, child: Icon(Icons.person, size: 18)),
                        )
                      : const CircleAvatar(radius: 17, child: Icon(Icons.person, size: 18)),
                );
              }),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Text(
                    "Write something to ${currentGroup.name}...",
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleJoinLeave(BuildContext context, GroupModel g, bool isMember) {
    final groupBloc = context.read<GroupBloc>();
    if (isMember) {
      if (!g.canLeave) return;
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text("Leave Group"),
          content: Text("Are you sure you want to leave \"${g.name}\"?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text("Cancel")),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                groupBloc.add(LeaveGroupEvent(g.id));
              },
              child: const Text("Leave", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
    } else if (g.canJoin) {
      groupBloc.add(JoinGroupEvent(g.id));
    }
  }

  void _showGroupOptions(
    BuildContext context,
    GroupModel currentGroup,
    bool isOwner,
    bool isMember,
    GroupDetailController controller,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isOwner) ...[
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text("Group Settings"),
                onTap: () {
                  Navigator.pop(bottomSheetCtx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: context.read<GroupBloc>(),
                        child: EditGroupPage(group: currentGroup),
                      ),
                    ),
                  ).then((updated) {
                    if (updated == true && context.mounted) {
                      context.read<GroupBloc>().add(FetchGroupDetailsEvent(currentGroup.id));
                    }
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text("Delete Group", style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(bottomSheetCtx);
                  final groupBloc = context.read<GroupBloc>();
                  showDialog(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      title: const Text("Delete Group"),
                      content: Text(
                        "Deleting \"${currentGroup.name}\" will permanently delete all posts and members.",
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text("Cancel")),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(dCtx);
                            groupBloc.add(DeleteGroupEvent(currentGroup.id));
                          },
                          child: const Text("Delete", style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ] else if (isMember)
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.red),
                title: const Text("Leave Group", style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(bottomSheetCtx);
                  _handleJoinLeave(context, currentGroup, true);
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text("Join Group"),
                onTap: () {
                  Navigator.pop(bottomSheetCtx);
                  _handleJoinLeave(context, currentGroup, false);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _navigateToCreatePost(
    BuildContext context,
    GroupDetailController controller,
    List<GroupMemberModel> members,
    GroupModel currentGroup,
  ) async {
    final userDetails = controller.currentUser.value;
    final userName = userDetails?.fullName.isNotEmpty == true ? userDetails!.fullName : "User";
    final userAvatar = userDetails?.profilePicture ?? '';

    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => CreatePostPage(
          userName: userName,
          userAvatarUrl: userAvatar,
          initialAudience: 'group',
          initialVisibilityIds: [currentGroup.id],
          groupName: currentGroup.name,
          groupPrivacy: currentGroup.privacyLevel,
        ),
      ),
    );
    controller.handleCreatedPostResult(result);
  }
}
