import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/controllers/groups_list_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/create_group_page.dart';
import 'package:limlit_new/modules/social/groups/ui/group_detail_page.dart';
import 'package:limlit_new/modules/social/groups/ui/widgets/groups_web_layout.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class GroupsListPage extends StatelessWidget {
  const GroupsListPage({super.key});

  String? get _currentUserId => getIt<AuthLocalDataSource>().getUserIdSync();

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xfff50083);

    return GetBuilder<GroupsListController>(
      autoRemove: true,
      init: GroupsListController(
        onFetchGroups: (search) {
          try {
            context.read<GroupBloc>().add(FetchGroupsListEvent(search: search));
          } catch (_) {}
        },
      ),
      builder: (controller) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width;
            if (availableWidth >= 860) {
              return GroupsWebLayout(controller: controller);
            }

            final canPop = Navigator.canPop(context);
            return DefaultTabController(
      length: 3,
      child: WebPageFrame(
        maxWidth: 760,
        child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          automaticallyImplyLeading: false,
          leading: canPop
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 24),
                  onPressed: () => Navigator.pop(context),
                )
              : null,
          title: const Text(
            "Groups",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                final groupBloc = context.read<GroupBloc>();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BlocProvider.value(
                      value: groupBloc,
                      child:  CreateGroupPage(),
                    ),
                  ),
                ).then((value) {
                  if (value == true) {
                    groupBloc.add(FetchGroupsListEvent());
                  }
                });
              },
              icon: const Icon(Icons.add, color: primaryColor, size: 18),
              label: const Text(
                "Create Group",
                style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: Colors.white,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Discover and connect with communities",
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: TextField(
                      controller: controller.searchController,
                      onChanged: controller.onSearchChanged,
                      decoration: const InputDecoration(
                        hintText: "Search groups...",
                        hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                        prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Container(
              color: Colors.white,
              child: const TabBar(
                labelColor: primaryColor,
                unselectedLabelColor: Color(0xFF757575),
                indicatorColor: primaryColor,
                indicatorSize: TabBarIndicatorSize.tab,
                tabs: [
                  Tab(text: "Discover"),
                  Tab(text: "My Groups"),
                  Tab(text: "Invitations"),
                ],
              ),
            ),

            Expanded(
              child: TabBarView(
                children: [
                  _buildGroupsTab(context, controller, primaryColor, isDiscover: true),
                  _buildGroupsTab(context, controller, primaryColor, isDiscover: false),
                  _buildInvitationsTab(primaryColor),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            final groupBloc = context.read<GroupBloc>();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: groupBloc,
                  child: CreateGroupPage(),
                ),
              ),
            ).then((value) {
              if (value == true) {
                groupBloc.add(FetchGroupsListEvent());
              }
            });
          },
          backgroundColor: primaryColor,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
      ),
    );
          },
        );
      },
    );
  }

  Widget _buildGroupsTab(BuildContext context, GroupsListController controller, Color primaryColor, {required bool isDiscover}) {
    if (_currentUserId == null) {
      return const Center(child: CircularProgressIndicator(color: Color(0xfff50083)));
    }
    return BlocBuilder<GroupBloc, GroupState>(
      builder: (context, state) {
        if (state is GroupsListLoading) {
          return const Center(child: CircularProgressIndicator(color: Color(0xfff50083)));
        }

        if (state is GroupsListLoaded) {
          final filteredGroups = isDiscover
              ? state.discoverGroups
                  .where((g) => !g.isUserOwner && !g.isMember && g.ownerId != _currentUserId)
                  .toList()
              : state.groups;

          if (filteredGroups.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.group_outlined, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    isDiscover
                        ? "No new public groups to discover yet"
                        : "You haven't created or joined any groups yet",
                    style: TextStyle(color: Colors.grey[600], fontSize: 15),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              controller.refreshGroups();
            },
            color: primaryColor,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filteredGroups.length,
              itemBuilder: (context, index) {
                final group = filteredGroups[index];
                return _buildGroupCard(context, group, primaryColor);
              },
            ),
          );
        }

        if (state is GroupsListError) {
          return Center(child: Text("Error: ${state.error}", style: const TextStyle(color: Colors.red)));
        }

        return const Center(child: Text("No groups available"));
      },
    );
  }

  Widget _buildGroupCard(BuildContext context, GroupModel group, Color primaryColor) {
    final memberCount = GroupModel.getKnownMemberCount(group.id, group.membersCount);
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0.5,
      child: InkWell(
        onTap: () {
          final groupBloc = context.read<GroupBloc>();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: groupBloc,
                child: GroupDetailPage(group: group),
              ),
            ),
          ).then((_) {
            groupBloc.add(FetchGroupsListEvent());
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Group Image
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: group.coverPhotoUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: group.coverPhotoUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 200,
                        errorWidget: (_, __, ___) => const Icon(Icons.group, color: Colors.grey),
                      )
                    : const Icon(Icons.group, color: Colors.grey),
              ),
              const SizedBox(width: 12),

              // Group Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            group.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                          ),
                        ),
                        if (group.isUserOwner || group.ownerId == _currentUserId) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "Owner",
                              style: TextStyle(color: primaryColor, fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ] else if (group.isMember) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "Joined",
                              style: TextStyle(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          group.privacyLevel == 'PUBLIC' ? Icons.public : Icons.lock_outline,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "${group.privacyLevel == 'PUBLIC' ? 'Public' : 'Private'} Group",
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "• $memberCount ${memberCount == 1 ? 'member' : 'members'}",
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      group.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey[700], fontSize: 13),
                    ),
                    if (group.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: group.tags.map((tag) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.pink.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(color: Color(0xfff50083), fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        )).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              // Action buttons / arrows
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.more_horiz, color: Colors.grey),
                    onPressed: () {},
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvitationsTab(Color primaryColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.mail_outline_rounded, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "No group invitations yet",
            style: TextStyle(color: Colors.grey[600], fontSize: 15),
          ),
        ],
      ),
    );
  }
}
