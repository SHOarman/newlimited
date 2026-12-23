import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/group_member_posts_page.dart';

class GroupAboutTab extends StatelessWidget {
  final GroupModel currentGroup;
  final Color primaryColor;

  const GroupAboutTab({
    super.key,
    required this.currentGroup,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final creationDate = currentGroup.createdAt != null
        ? DateFormat('MMMM d, yyyy').format(currentGroup.createdAt!)
        : "Unknown";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        color: Colors.white,
        elevation: 0.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("About this group", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Divider(height: 24),
              _buildItem(Icons.label_outline, "Category", currentGroup.category),
              const SizedBox(height: 16),
              _buildItem(
                Icons.location_on_outlined,
                "Location",
                currentGroup.location.isNotEmpty ? currentGroup.location : "Not Specified",
              ),
              const SizedBox(height: 16),
              _buildItem(Icons.calendar_today_outlined, "Created On", creationDate),
              if (currentGroup.tags.isNotEmpty) ...[
                const Divider(height: 32),
                const Text("Tags", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: currentGroup.tags
                      .map((tag) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ],
              if (currentGroup.rules.isNotEmpty) ...[
                const Divider(height: 32),
                const Text("Rules", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Text(
                  currentGroup.rules,
                  style: TextStyle(color: Colors.grey[800], fontSize: 13, height: 1.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey[600], size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
            ],
          ),
        ),
      ],
    );
  }
}

class GroupMembersTab extends StatelessWidget {
  final GroupModel currentGroup;
  final List<GroupMemberModel> members;
  final bool isLoadingMembers;
  final String currentUserId;
  final Color primaryColor;

  const GroupMembersTab({
    super.key,
    required this.currentGroup,
    required this.members,
    required this.isLoadingMembers,
    required this.currentUserId,
    required this.primaryColor,
  });

  bool get _canManageMembers {
    if (currentGroup.isUserOwner || currentGroup.ownerId == currentUserId) {
      return true;
    }
    return currentGroup.myRole.toLowerCase() == 'admin';
  }

  void _confirmRemoveMember(
    BuildContext context,
    GroupMemberModel member,
    String memberName,
  ) {
    final groupBloc = context.read<GroupBloc>();
    final targetMemberId = member.userId.isNotEmpty ? member.userId : member.id;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text("Remove Member"),
        content: Text("Are you sure you want to remove $memberName from this group?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              groupBloc.add(RemoveGroupMemberEvent(currentGroup.id, targetMemberId));
            },
            child: const Text("Remove", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadingMembers) {
      return const Center(child: CircularProgressIndicator(color: Color(0xfff50083)));
    }

    final displayMembers = List<GroupMemberModel>.from(members);
    if (displayMembers.isEmpty && currentGroup.ownerId.isNotEmpty) {
      displayMembers.add(
        GroupMemberModel(
          userId: currentGroup.ownerId,
          role: 'owner',
          groupStatus: 'active',
          user: GroupMemberUser(
            id: currentGroup.ownerId,
            fullName: currentGroup.ownerId == currentUserId ? 'You' : 'Owner',
            username: 'owner',
          ),
        ),
      );
    }

    if (displayMembers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text("No members in this group yet", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: displayMembers.length,
      separatorBuilder: (_, __) => const Divider(height: 20, thickness: 0.5),
      itemBuilder: (context, index) {
        final member = displayMembers[index];
        final isMe = member.userId == currentUserId;
        final isOwner = member.role.toLowerCase() == 'owner' || member.userId == currentGroup.ownerId;
        final memberAvatar = member.user?.avatar ?? '';
        final memberName = member.user?.fullName.isNotEmpty == true
            ? member.user!.fullName
            : "User_${member.userId.substring(0, member.userId.length.clamp(0, 5))}";

        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GroupMemberPostsPage(
                groupId: currentGroup.id,
                groupName: currentGroup.name,
                userId: member.userId,
                initialName: memberName,
                initialAvatar: memberAvatar,
              ),
            ),
          ),
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey[200],
                backgroundImage: memberAvatar.isNotEmpty
                    ? CachedNetworkImageProvider(memberAvatar, maxWidth: 120)
                    : null,
                child: memberAvatar.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          memberName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text("You", style: TextStyle(fontSize: 10, color: Colors.black54)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      member.user?.username.isNotEmpty == true
                          ? "@${member.user!.username}"
                          : "@user_${member.userId.substring(0, member.userId.length.clamp(0, 5))}",
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOwner ? primaryColor.withValues(alpha: 0.1) : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isOwner
                      ? "Owner"
                      : (member.role.isNotEmpty
                          ? member.role[0].toUpperCase() + member.role.substring(1)
                          : "Member"),
                  style: TextStyle(
                    color: isOwner ? primaryColor : Colors.grey[700],
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_canManageMembers && !isMe && !isOwner)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 20, color: Colors.black54),
                  padding: EdgeInsets.zero,
                  onSelected: (action) {
                    final targetMemberId =
                        member.userId.isNotEmpty ? member.userId : member.id;
                    if (action == 'remove') {
                      _confirmRemoveMember(context, member, memberName);
                    } else {
                      context.read<GroupBloc>().add(
                            UpdateGroupMemberRoleEvent(
                              currentGroup.id,
                              targetMemberId,
                              action,
                            ),
                          );
                    }
                  },
                  itemBuilder: (_) {
                    final currentRole = member.role.toLowerCase();
                    return [
                      if (currentRole != 'admin')
                        const PopupMenuItem(
                          value: 'admin',
                          child: Row(
                            children: [
                              Icon(Icons.admin_panel_settings_outlined, size: 18),
                              SizedBox(width: 8),
                              Text("Make Admin"),
                            ],
                          ),
                        ),
                      if (currentRole != 'moderator')
                        const PopupMenuItem(
                          value: 'moderator',
                          child: Row(
                            children: [
                              Icon(Icons.shield_outlined, size: 18),
                              SizedBox(width: 8),
                              Text("Make Moderator"),
                            ],
                          ),
                        ),
                      if (currentRole != 'member')
                        const PopupMenuItem(
                          value: 'member',
                          child: Row(
                            children: [
                              Icon(Icons.person_outline, size: 18),
                              SizedBox(width: 8),
                              Text("Set as Member"),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'remove',
                        child: Row(
                          children: [
                            Icon(Icons.person_remove_outlined, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text("Remove from Group", style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ];
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
