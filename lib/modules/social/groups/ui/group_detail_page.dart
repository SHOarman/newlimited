import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_member_model.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/modules/social/groups/ui/create_group_post_page.dart';
import 'package:limlit_new/modules/social/groups/data/group_posts_storage.dart';
import 'package:limlit_new/modules/social/groups/ui/edit_group_page.dart';

class GroupDetailPage extends StatelessWidget {
  final GroupModel group;

  static UserDetails? cachedCurrentUser;
  late final ValueNotifier<GroupModel> _groupNotifier;
  final ValueNotifier<List<GroupMemberModel>> _membersNotifier = ValueNotifier<List<GroupMemberModel>>([]);
  final ValueNotifier<bool> _isLoadingMembersNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<List<PostModel>> _groupPostsNotifier = ValueNotifier<List<PostModel>>([]);
  final ValueNotifier<bool> _isLoadingPostsNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<UserDetails?> _currentUserNotifier = ValueNotifier<UserDetails?>(cachedCurrentUser);

  GroupDetailPage({super.key, required this.group}) {
    _groupNotifier = ValueNotifier<GroupModel>(group);
    _fetchGroupPosts(group.id);
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final me = await getIt<ApiClient>().getMyDetails(token);
        cachedCurrentUser = me;
        _currentUserNotifier.value = me;
      }
    } catch (e) {
      debugPrint("GroupDetailPage loadCurrentUser error: $e");
    }
  }

  Future<void> _fetchGroupPosts(String groupId) async {
    _isLoadingPostsNotifier.value = true;
    try {
      // 1. Immediately load local group posts
      final localPosts = await GroupPostsStorage.getPosts(groupId);
      if (localPosts.isNotEmpty) {
        _groupPostsNotifier.value = localPosts;
      }

      // 2. Fetch remote posts if any exist and merge
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final remotePosts = await getIt<ApiClient>().getGroupPosts(token, groupId);
        if (remotePosts != null && remotePosts.isNotEmpty) {
          await GroupPostsStorage.mergePosts(groupId, remotePosts);
        }

        // 3. Sync live server stats from group feed
        try {
          final feedPosts = await getIt<ApiClient>().getFeed(token, tab: 'group', limit: 30);
          if (feedPosts != null && feedPosts.isNotEmpty) {
            final currentLocal = await GroupPostsStorage.getPosts(groupId);
            final localIds = currentLocal.map((p) => p.id).toSet();
            final matching = feedPosts.where((fp) => localIds.contains(fp.id)).toList();
            if (matching.isNotEmpty) {
              await GroupPostsStorage.mergePosts(groupId, matching);
            }
          }
        } catch (_) {}

        final updated = await GroupPostsStorage.getPosts(groupId);
        _groupPostsNotifier.value = updated;
      }
    } catch (e) {
      print("Error fetching group posts: $e");
    } finally {
      _isLoadingPostsNotifier.value = false;
    }
  }

  String get _currentUserId => getIt<AuthLocalDataSource>().getUserIdSync() ?? '';

  bool _isMember(List<GroupMemberModel> members) {
    if (_currentUserId.isEmpty) return false;
    return members.any((member) => member.userId == _currentUserId);
  }

  bool _isOwner(GroupModel g) {
    if (_currentUserId.isEmpty) return false;
    return g.ownerId == _currentUserId;
  }

  void _handleJoinLeave(BuildContext context, GroupModel g, List<GroupMemberModel> members) {
    final groupBloc = context.read<GroupBloc>();
    if (_isMember(members)) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text("Leave Group"),
          content: Text("Are you sure you want to leave \"${g.name}\"?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text("Cancel"),
            ),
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
    } else {
      groupBloc.add(JoinGroupEvent(g.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      final groupBloc = context.read<GroupBloc>();
      groupBloc.add(FetchGroupDetailsEvent(group.id));
      groupBloc.add(FetchGroupMembersEvent(group.id));
    } catch (_) {}

    const Color primaryColor = Color(0xfff50083);

    return DefaultTabController(
      length: 3,
      child: BlocConsumer<GroupBloc, GroupState>(
        listener: (context, state) {
          if (state is GroupDetailsLoaded) {
            _groupNotifier.value = state.group;
          } else if (state is GroupMembersLoading) {
            _isLoadingMembersNotifier.value = true;
          } else if (state is GroupMembersLoaded) {
            _membersNotifier.value = state.members;
            _isLoadingMembersNotifier.value = false;
            GroupModel.updateKnownMemberCount(group.id, state.members.length);
          } else if (state is GroupMembersError) {
            _isLoadingMembersNotifier.value = false;
          } else if (state is GroupActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: Colors.green),
            );
            context.read<GroupBloc>().add(FetchGroupDetailsEvent(_groupNotifier.value.id));
            context.read<GroupBloc>().add(FetchGroupMembersEvent(_groupNotifier.value.id));
          } else if (state is GroupFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: Colors.red),
            );
          }
        },
        builder: (context, state) {
          final isLoadingAction = state is GroupLoading;

          return ValueListenableBuilder<GroupModel>(
            valueListenable: _groupNotifier,
            builder: (context, currentGroup, _) {
              return ValueListenableBuilder<List<GroupMemberModel>>(
                valueListenable: _membersNotifier,
                builder: (context, members, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _isLoadingMembersNotifier,
                    builder: (context, isLoadingMembers, _) {
                      final isMember = _isMember(members);
                      final isOwner = _isOwner(currentGroup);

                      return Scaffold(
                        backgroundColor: Colors.grey[50],
                        body: NestedScrollView(
                          headerSliverBuilder: (context, innerBoxIsScrolled) {
                            return [
                              SliverAppBar(
                                expandedHeight: 220,
                                pinned: true,
                                floating: false,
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
                                        onPressed: () {
                                          _showGroupOptions(context, currentGroup, isOwner, isMember, members);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                                flexibleSpace: FlexibleSpaceBar(
                                  background: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      currentGroup.coverPhotoUrl.isNotEmpty
                                          ? Image.network(
                                              currentGroup.coverPhotoUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Container(color: Colors.grey[300]),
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
                              ),
                              SliverToBoxAdapter(
                                child: Container(
                                  color: Colors.white,
                                  child: Padding(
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
                                            Builder(
                                              builder: (_) {
                                                final displayCount = members.isNotEmpty
                                                    ? members.length
                                                    : GroupModel.getKnownMemberCount(currentGroup.id, currentGroup.membersCount);
                                                return Text(
                                                  "•  $displayCount ${displayCount == 1 ? 'member' : 'members'}",
                                                  style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),

                                        if (members.isNotEmpty) ...[
                                          Row(
                                            children: [
                                              SizedBox(
                                                height: 28,
                                                width: (members.length.clamp(1, 4) * 20.0) + 8.0,
                                                child: Stack(
                                                  children: List.generate(
                                                    members.length.clamp(0, 4),
                                                    (idx) {
                                                      final member = members[idx];
                                                      return Positioned(
                                                        left: idx * 18.0,
                                                        child: Container(
                                                          decoration: BoxDecoration(
                                                            shape: BoxShape.circle,
                                                            border: Border.all(color: Colors.white, width: 2),
                                                          ),
                                                          child: CircleAvatar(
                                                            radius: 12,
                                                            backgroundColor: Colors.grey[200],
                                                            backgroundImage: member.user?.avatar != null && member.user!.avatar.isNotEmpty
                                                                ? NetworkImage(member.user!.avatar) as ImageProvider
                                                                : null,
                                                            child: member.user?.avatar == null || member.user!.avatar.isEmpty
                                                                ? const Icon(Icons.person, size: 12, color: Colors.grey)
                                                                : null,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                members.length == 1
                                                    ? "Joined by 1 user"
                                                    : "Joined by ${members.length} users",
                                                style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w500),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                        ],

                                        Text(
                                          currentGroup.description,
                                          style: TextStyle(color: Colors.grey[800], fontSize: 14, height: 1.4),
                                        ),
                                        const SizedBox(height: 20),

                                        Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: SizedBox(
                                                height: 48,
                                                child: ElevatedButton(
                                                  onPressed: isLoadingAction || isLoadingMembers
                                                      ? null
                                                      : () => _handleJoinLeave(context, currentGroup, members),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: isMember ? Colors.grey[200] : primaryColor,
                                                    foregroundColor: isMember ? Colors.black87 : Colors.white,
                                                    elevation: 0,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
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
                                                height: 48,
                                                child: OutlinedButton.icon(
                                                  onPressed: () async {
                                                    try {
                                                      final groupLink = "http://localhost:8080/api/user/groups/${currentGroup.id}";
                                                      await Clipboard.setData(ClipboardData(text: groupLink));
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(
                                                            content: Text("Group link copied to clipboard!"),
                                                            backgroundColor: Colors.green,
                                                          ),
                                                        );
                                                      }
                                                    } catch (e) {
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(
                                                            content: Text("Failed to copy link: $e"),
                                                            backgroundColor: Colors.red,
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                  icon: const Icon(Icons.share_outlined, size: 18),
                                                  label: const Text("Share", style: TextStyle(fontWeight: FontWeight.bold)),
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor: Colors.grey[800],
                                                    side: BorderSide(color: Colors.grey[300]!),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SliverToBoxAdapter(
                                child: Container(
                                  color: Colors.white,
                                  margin: const EdgeInsets.only(top: 8),
                                  child: const TabBar(
                                    labelColor: primaryColor,
                                    unselectedLabelColor: Color(0xFF757575),
                                    indicatorColor: primaryColor,
                                    indicatorSize: TabBarIndicatorSize.tab,
                                    tabs: [
                                      Tab(text: "Discussions"),
                                      Tab(text: "About"),
                                      Tab(text: "Members"),
                                    ],
                                  ),
                                ),
                              ),
                            ];
                          },
                          body: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                            child: TabBarView(
                              children: [
                                _buildDiscussionsTab(context, currentGroup, isMember, primaryColor, members),
                                _buildAboutTab(currentGroup, primaryColor),
                                _buildMembersTab(currentGroup, members, isLoadingMembers, primaryColor),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDiscussionsTab(BuildContext context, GroupModel currentGroup, bool isMember, Color primaryColor, List<GroupMemberModel> members) {
    final currentMember = members.firstWhere(
      (m) => m.userId == _currentUserId,
      orElse: () => GroupMemberModel(),
    );
    final userAvatar = currentMember.user?.avatar ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMember) ...[
            Card(
              color: Colors.white,
              elevation: 0.5,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => _navigateToCreatePost(context, members, currentGroup),
                      child: Row(
                        children: [
                          ValueListenableBuilder<UserDetails?>(
                            valueListenable: _currentUserNotifier,
                            builder: (context, userDetails, _) {
                              final avatar = userDetails?.profilePicture.isNotEmpty == true
                                  ? userDetails!.profilePicture
                                  : userAvatar;

                              return ClipOval(
                                child: avatar.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: avatar,
                                        width: 34,
                                        height: 34,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                          width: 34,
                                          height: 34,
                                          color: Colors.grey[200],
                                          child: const Icon(Icons.person, color: Colors.grey, size: 18),
                                        ),
                                        errorWidget: (_, __, ___) => Container(
                                          width: 34,
                                          height: 34,
                                          color: Colors.grey[200],
                                          child: const Icon(Icons.person, color: Colors.grey, size: 18),
                                        ),
                                      )
                                    : Container(
                                        width: 34,
                                        height: 34,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.person, color: Colors.grey, size: 18),
                                      ),
                              );
                            },
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                    const Divider(height: 24, thickness: 0.5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        GestureDetector(
                          onTap: () => _navigateToCreatePost(context, members, currentGroup),
                          child: _buildPostAction(Icons.image_outlined, Colors.green, "Photo"),
                        ),
                        GestureDetector(
                          onTap: () => _navigateToCreatePost(context, members, currentGroup),
                          child: _buildPostAction(Icons.videocam_outlined, Colors.red, "Video"),
                        ),
                        GestureDetector(
                          onTap: () => _navigateToCreatePost(context, members, currentGroup),
                          child: _buildPostAction(Icons.bar_chart_rounded, Colors.orange, "Poll"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (currentGroup.rules.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.campaign, color: Colors.redAccent, size: 20),
                SizedBox(width: 8),
                Text("Featured", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              color: Colors.pink.withValues(alpha: 0.02),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: primaryColor.withValues(alpha: 0.1)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.gavel_outlined, color: primaryColor, size: 18),
                        const SizedBox(width: 8),
                        const Text("Group Rules", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentGroup.rules,
                      style: TextStyle(color: Colors.grey[800], fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          const Text("Recent Posts", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
          const SizedBox(height: 12),

          ValueListenableBuilder<bool>(
            valueListenable: _isLoadingPostsNotifier,
            builder: (context, isLoadingPosts, _) {
              if (isLoadingPosts) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(color: Color(0xfff50083)),
                  ),
                );
              }

              return ValueListenableBuilder<List<PostModel>>(
                valueListenable: _groupPostsNotifier,
                builder: (context, groupPosts, _) {
                  if (groupPosts.isEmpty) {
                    return Card(
                      color: Colors.white,
                      elevation: 0.5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.forum_outlined, size: 40, color: Colors.grey[400]),
                              const SizedBox(height: 8),
                              Text(
                                "No posts in this group yet",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey[700]),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Be the first to share something with the community!",
                                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: groupPosts.map((post) => _buildGroupPostCard(context, post, primaryColor)).toList(),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildPostAction(IconData icon, Color color, String label) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.black54)),
      ],
    );
  }

  Widget _buildAboutTab(GroupModel currentGroup, Color primaryColor) {
    final dateFormat = DateFormat('MMMM d, yyyy');
    final creationDate = currentGroup.createdAt != null ? dateFormat.format(currentGroup.createdAt!) : "Unknown";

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
              
              _buildAboutItem(Icons.label_outline, "Category", currentGroup.category),
              const SizedBox(height: 16),
              
              _buildAboutItem(Icons.location_on_outlined, "Location", currentGroup.location.isNotEmpty ? currentGroup.location : "Not Specified"),
              const SizedBox(height: 16),
              
              _buildAboutItem(Icons.calendar_today_outlined, "Created On", creationDate),
              
              if (currentGroup.tags.isNotEmpty) ...[
                const Divider(height: 32),
                const Text("Tags", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: currentGroup.tags.map((tag) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.pink.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(color: Color(0xfff50083), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  )).toList(),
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

  Widget _buildAboutItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey[600], size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
      ],
    );
  }

  Widget _buildMembersTab(GroupModel currentGroup, List<GroupMemberModel> members, bool isLoadingMembers, Color primaryColor) {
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
            fullName: currentGroup.ownerId == _currentUserId ? 'You' : 'Owner',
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
        final isMe = member.userId == _currentUserId;
        final isOwner = member.role.toLowerCase() == 'owner' || member.userId == currentGroup.ownerId;
        
        return Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.grey[200],
              backgroundImage: member.user?.avatar != null && member.user!.avatar.isNotEmpty
                  ? NetworkImage(member.user!.avatar) as ImageProvider
                  : null,
              child: member.user?.avatar == null || member.user!.avatar.isEmpty
                  ? const Icon(Icons.person, color: Colors.grey)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        member.user?.fullName.isNotEmpty == true 
                            ? member.user!.fullName 
                            : "User_${member.userId.substring(0, member.userId.length.clamp(0, 5))}",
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
                isOwner ? "Owner" : member.role[0].toUpperCase() + member.role.substring(1),
                style: TextStyle(
                  color: isOwner ? primaryColor : Colors.grey[700],
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showGroupOptions(BuildContext context, GroupModel currentGroup, bool isOwner, bool isMember, List<GroupMemberModel> members) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (bottomSheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOwner) ...[
                ListTile(
                  leading: const Icon(Icons.settings, color: Colors.black87),
                  title: const Text("Group Settings"),
                  onTap: () {
                    Navigator.pop(bottomSheetCtx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (editCtx) => BlocProvider.value(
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
                    _confirmDeleteGroup(context, currentGroup);
                  },
                ),
              ] else if (isMember) ...[
                ListTile(
                  leading: const Icon(Icons.exit_to_app, color: Colors.red),
                  title: const Text("Leave Group", style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(bottomSheetCtx);
                    _handleJoinLeave(context, currentGroup, members);
                  },
                ),
              ] else ...[
                ListTile(
                  leading: const Icon(Icons.add, color: Colors.black87),
                  title: const Text("Join Group"),
                  onTap: () {
                    Navigator.pop(bottomSheetCtx);
                    _handleJoinLeave(context, currentGroup, members);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _navigateToCreatePost(BuildContext context, List<GroupMemberModel> members, GroupModel currentGroup) async {
    final currentMember = members.firstWhere(
      (m) => m.userId == _currentUserId,
      orElse: () => GroupMemberModel(),
    );
    final userDetails = _currentUserNotifier.value;
    final userName = userDetails?.fullName.isNotEmpty == true
        ? userDetails!.fullName
        : (currentMember.user?.fullName.isNotEmpty == true
            ? currentMember.user!.fullName
            : (_currentUserId.isNotEmpty ? "User_${_currentUserId.substring(0, _currentUserId.length.clamp(0, 5))}" : "User"));
    final userAvatar = userDetails?.profilePicture.isNotEmpty == true
        ? userDetails!.profilePicture
        : (currentMember.user?.avatar ?? '');

    final createdPost = await Navigator.of(context).push<PostModel?>(
      MaterialPageRoute(
        builder: (context) => CreateGroupPostPage(
          group: currentGroup,
          userName: userName,
          userAvatarUrl: userAvatar,
        ),
      ),
    );

    if (createdPost != null) {
      final currentList = List<PostModel>.from(_groupPostsNotifier.value);
      currentList.removeWhere((p) => p.id == createdPost.id);
      _groupPostsNotifier.value = [createdPost, ...currentList];
    }
  }

  Widget _buildGroupPostCard(BuildContext context, PostModel post, Color primaryColor) {
    final dateFormat = DateFormat('MMM d, yyyy • h:mm a');
    final postTime = post.createdAt != null ? dateFormat.format(post.createdAt!) : "Recently";
    final authorName = post.user?.fullName.isNotEmpty == true
        ? post.user!.fullName
        : (post.user?.username.isNotEmpty == true ? post.user!.username : "Member");
    final authorAvatar = post.user?.profilePicture ?? '';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipOval(
                  child: authorAvatar.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: authorAvatar,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 36,
                            height: 36,
                            color: Colors.grey[200],
                            child: const Icon(Icons.person, color: Colors.grey, size: 20),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: 36,
                            height: 36,
                            color: Colors.grey[200],
                            child: const Icon(Icons.person, color: Colors.grey, size: 20),
                          ),
                        )
                      : Container(
                          width: 36,
                          height: 36,
                          color: Colors.grey[200],
                          child: const Icon(Icons.person, color: Colors.grey, size: 20),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                      Text(postTime, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            if (post.caption.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(post.caption, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),
            ],
            if (post.media.isNotEmpty && post.media.first.url.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Builder(
                  builder: (_) {
                    final mediaUrl = (post.media.first.thumbnailUrl != null && post.media.first.thumbnailUrl!.isNotEmpty)
                        ? post.media.first.thumbnailUrl!
                        : post.media.first.url;

                    if (mediaUrl.startsWith('http://') || mediaUrl.startsWith('https://')) {
                      return Image.network(
                        mediaUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 200,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      );
                    } else {
                      return Image.file(
                        File(mediaUrl),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 200,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      );
                    }
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                StatefulBuilder(
                  builder: (context, setLikeState) {
                    bool isLiked = post.userReaction.isNotEmpty;
                    int likeCount = post.totalLikeCount;

                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        try {
                          final token = await getIt<AuthLocalDataSource>().getToken();
                          if (token != null) {
                            if (isLiked) {
                              setLikeState(() {
                                isLiked = false;
                                likeCount = (likeCount - 1).clamp(0, 999999);
                              });
                              await getIt<ApiClient>().removeReaction(token, post.id);
                            } else {
                              setLikeState(() {
                                isLiked = true;
                                likeCount = likeCount + 1;
                              });
                              await getIt<ApiClient>().setOrUpdateReaction(
                                accessToken: token,
                                postId: post.id,
                                reaction: 'like',
                              );
                            }
                          }
                        } catch (e) {
                          print("Like error: $e");
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              isLiked ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                              size: 18,
                              color: isLiked ? primaryColor : Colors.grey[600],
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "$likeCount",
                              style: TextStyle(
                                color: isLiked ? primaryColor : Colors.grey[700],
                                fontSize: 13,
                                fontWeight: isLiked ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 16),
                StatefulBuilder(
                  builder: (context, setCommentState) {
                    int commentCount = post.totalCommentCount;

                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (bottomSheetContext) => CommentBottomSheet(
                            postId: post.id,
                            postOwnerId: post.userId.isNotEmpty ? post.userId : post.user?.id,
                            onCommentAdded: () {
                              setCommentState(() {
                                commentCount++;
                              });
                              final updatedPost = post.copyWith(totalCommentCount: commentCount);
                              GroupPostsStorage.savePost(group.id, updatedPost);
                            },
                            onTotalCommentsFetched: (total) {
                              if (total != commentCount) {
                                setCommentState(() {
                                  commentCount = total;
                                });
                                final updatedPost = post.copyWith(totalCommentCount: total);
                                GroupPostsStorage.savePost(group.id, updatedPost);
                              }
                            },
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Row(
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 18, color: Colors.grey[600]),
                            const SizedBox(width: 6),
                            Text(
                              "$commentCount",
                              style: TextStyle(color: Colors.grey[700], fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteGroup(BuildContext context, GroupModel currentGroup) {
    final groupBloc = context.read<GroupBloc>();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text("Delete Group"),
        content: Text("Are you sure you want to delete \"${currentGroup.name}\"? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              groupBloc.add(DeleteGroupEvent(currentGroup.id));
              Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
