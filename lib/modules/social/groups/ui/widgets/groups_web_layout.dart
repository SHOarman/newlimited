import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_card.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/controllers/groups_list_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/group_detail_page.dart';

enum _GroupsWebSection { feed, discover, yourGroups }

/// Facebook-inspired desktop Web Groups experience:
/// Left sidebar (Groups header, search, Your feed / Discover / Your groups,
/// + Create New Group, and "Groups you've joined" quick list) paired with a
/// dynamic right pane showing Recent activity feed, Discover grid, Your groups
/// grid, or an embedded Group Detail view.
class GroupsWebLayout extends StatefulWidget {
  final GroupsListController controller;

  const GroupsWebLayout({super.key, required this.controller});

  @override
  State<GroupsWebLayout> createState() => _GroupsWebLayoutState();
}

class _GroupsWebLayoutState extends State<GroupsWebLayout> {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _softPinkBg = Color(0xFFFFF0F6);
  static const Color _canvasBg = Color(0xFFF0F2F5);

  _GroupsWebSection _activeSection = _GroupsWebSection.feed;
  GroupModel? _selectedGroup;
  String _yourGroupsFilter = 'all'; // 'all' | 'owned' | 'invitations'
  String _sidebarSearch = '';

  List<GroupModel> _cachedMyGroups = const [];
  List<GroupModel> _cachedDiscoverGroups = const [];
  bool _hasLoadedGroups = false;

  String? get _currentUserId => getIt<AuthLocalDataSource>().getUserIdSync();

  @override
  void initState() {
    super.initState();
    _ensureGroupFeedLoaded();
  }

  void _ensureGroupFeedLoaded({bool forceRefresh = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final feedBloc = context.read<FeedBloc>();
        if (feedBloc.state is FeedLoaded) {
          final loaded = feedBloc.state as FeedLoaded;
          final tab = loaded.tabData('groups', isReels: false);
          if (forceRefresh || (!tab.hasLoaded && !tab.isLoading)) {
            feedBloc.add(
              FeedTabRequested(
                tab: 'groups',
                isReels: false,
                forceRefresh: forceRefresh,
              ),
            );
          }
        } else {
          feedBloc.add(FeedRequested());
        }
      } catch (_) {}
    });
  }

  void _selectSection(_GroupsWebSection section) {
    setState(() {
      _selectedGroup = null;
      _activeSection = section;
    });
    if (section == _GroupsWebSection.feed) {
      _ensureGroupFeedLoaded();
    }
  }

  void _selectGroup(GroupModel group) {
    setState(() {
      _selectedGroup = group;
    });
  }

  Future<void> _openCreateGroup() async {
    final groupBloc = context.read<GroupBloc>();
    final created = await context.push<dynamic>(
      AppRoutes.createGroup,
      extra: {'groupBloc': groupBloc},
    );
    if (created == true && mounted) {
      groupBloc.add(FetchGroupsListEvent());
    }
  }

  void _refreshAllGroups() {
    widget.controller.refreshGroups();
    if (_activeSection == _GroupsWebSection.feed && _selectedGroup == null) {
      _ensureGroupFeedLoaded(forceRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GroupBloc, GroupState>(
      listener: (context, state) {
        if (state is GroupsListLoaded) {
          setState(() {
            _cachedMyGroups = state.groups;
            _cachedDiscoverGroups = state.discoverGroups;
            _hasLoadedGroups = true;
            if (_selectedGroup != null) {
              final all = [...state.groups, ...state.discoverGroups];
              for (final g in all) {
                if (g.id == _selectedGroup!.id) {
                  _selectedGroup = g;
                  break;
                }
              }
            }
          });
        } else if (state is GroupActionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
            ),
          );
          context.read<GroupBloc>().add(FetchGroupsListEvent());
        } else if (state is GroupFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (context, state) {
        final isInitialLoading = state is GroupsListLoading && !_hasLoadedGroups;
        return Material(
          color: _canvasBg,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 300,
                child: _buildLeftSidebar(context, isInitialLoading),
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: Color(0xFFE5E7EB),
              ),
              Expanded(
                child: _buildRightPane(context, isInitialLoading),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================================
  // LEFT GROUPS SIDEBAR (Facebook-style)
  // =========================================================================
  Widget _buildLeftSidebar(BuildContext context, bool isLoading) {
    final query = _sidebarSearch.trim().toLowerCase();
    final filteredJoined = _cachedMyGroups.where((g) {
      if (query.isEmpty) return true;
      return g.name.toLowerCase().contains(query) ||
          g.category.toLowerCase().contains(query);
    }).toList();

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Search + Primary Nav
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Groups',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                    letterSpacing: -0.3,
                  ),
                ),
                Material(
                  color: const Color(0xFFF0F2F5),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _refreshAllGroups,
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 19,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Search pill
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: widget.controller.searchController,
                onChanged: (value) {
                  setState(() => _sidebarSearch = value);
                  widget.controller.onSearchChanged(value);
                },
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF111827)),
                decoration: InputDecoration(
                  hintText: 'Search groups',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF65676B),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: Color(0xFF65676B),
                  ),
                  suffixIcon: _sidebarSearch.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Color(0xFF65676B),
                          ),
                          onPressed: () {
                            widget.controller.searchController.clear();
                            setState(() => _sidebarSearch = '');
                            widget.controller.onSearchChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),

          // Nav Items: Your feed, Discover, Your groups
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                _buildSidebarNavTile(
                  icon: Icons.dynamic_feed_rounded,
                  label: 'Your feed',
                  isActive: _selectedGroup == null &&
                      _activeSection == _GroupsWebSection.feed,
                  onTap: () => _selectSection(_GroupsWebSection.feed),
                ),
                const SizedBox(height: 2),
                _buildSidebarNavTile(
                  icon: Icons.explore_rounded,
                  label: 'Discover',
                  isActive: _selectedGroup == null &&
                      _activeSection == _GroupsWebSection.discover,
                  onTap: () => _selectSection(_GroupsWebSection.discover),
                ),
                const SizedBox(height: 2),
                _buildSidebarNavTile(
                  icon: Icons.groups_rounded,
                  label: 'Your groups',
                  isActive: _selectedGroup == null &&
                      _activeSection == _GroupsWebSection.yourGroups,
                  onTap: () => _selectSection(_GroupsWebSection.yourGroups),
                ),
              ],
            ),
          ),

          // + Create New Group button (Facebook-style soft pink)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton.icon(
                onPressed: _openCreateGroup,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text(
                  'Create New Group',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _softPinkBg,
                  foregroundColor: _primaryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),

          // "Groups you've joined" header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Groups you've joined",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                TextButton(
                  onPressed: () => _selectSection(_GroupsWebSection.yourGroups),
                  style: TextButton.styleFrom(
                    foregroundColor: _primaryColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable list of joined groups
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  )
                : filteredJoined.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.groups_2_outlined,
                              size: 38,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              query.isNotEmpty
                                  ? 'No matching groups'
                                  : "You haven't joined any groups yet",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 2, 8, 20),
                        itemCount: filteredJoined.length,
                        itemBuilder: (context, index) {
                          final g = filteredJoined[index];
                          return _buildSidebarGroupItem(g);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarNavTile({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: isActive ? _softPinkBg : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: isActive ? _softPinkBg : const Color(0xFFF3F4F6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isActive ? _primaryColor : const Color(0xFFE4E6EB),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: isActive ? Colors.white : const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive
                          ? _primaryColor
                          : const Color(0xFF111827),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarGroupItem(GroupModel group) {
    final isSelected = _selectedGroup?.id == group.id;
    final memberCount =
        GroupModel.getKnownMemberCount(group.id, group.membersCount);
    final isOwner = group.isUserOwner || group.ownerId == _currentUserId;
    final subtitle = group.updatedAt != null
        ? 'Last active ${timeAgo(group.updatedAt!)}'
        : '${isOwner ? "Owner" : (group.privacyLevel == "PUBLIC" ? "Public" : "Private")} · ${formatCompactCount(memberCount)} ${memberCount == 1 ? "member" : "members"}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Material(
          color: isSelected ? _softPinkBg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _selectGroup(group),
            hoverColor: isSelected ? _softPinkBg : const Color(0xFFF3F4F6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _softPinkBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? _primaryColor.withValues(alpha: 0.4)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: group.coverPhotoUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: group.coverPhotoUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 160,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.groups_rounded,
                              color: _primaryColor,
                              size: 22,
                            ),
                          )
                        : const Icon(
                            Icons.groups_rounded,
                            color: _primaryColor,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 10),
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
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? _primaryColor
                                      : const Color(0xFF111827),
                                ),
                              ),
                            ),
                            if (isOwner) ...[
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: _primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Owner',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF65676B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // RIGHT MAIN PANE (Selected Group OR Your Feed / Discover / Your Groups)
  // =========================================================================
  Widget _buildRightPane(BuildContext context, bool isLoading) {
    if (_selectedGroup != null) {
      final selected = _selectedGroup!;
      final outerGroupBloc = context.read<GroupBloc>();
      return BlocProvider<GroupBloc>(
        key: ValueKey('web_group_detail_pane_${selected.id}'),
        create: (_) => getIt<GroupBloc>(),
        child: GroupDetailPage(
          key: ValueKey('web_group_detail_widget_${selected.id}'),
          group: selected,
          isWebEmbedded: true,
          onGroupChanged: () {
            outerGroupBloc.add(FetchGroupsListEvent());
          },
          onGroupDeleted: () {
            if (mounted) {
              setState(() {
                _selectedGroup = null;
                _activeSection = _GroupsWebSection.yourGroups;
              });
            }
            outerGroupBloc.add(FetchGroupsListEvent());
          },
        ),
      );
    }

    switch (_activeSection) {
      case _GroupsWebSection.feed:
        return _buildYourFeedView(context);
      case _GroupsWebSection.discover:
        return _buildDiscoverView(context, isLoading);
      case _GroupsWebSection.yourGroups:
        return _buildYourGroupsView(context, isLoading);
    }
  }

  // --- 1. Your Feed ("Recent activity", Screenshot 1) ---
  Widget _buildYourFeedView(BuildContext context) {
    return BlocBuilder<FeedBloc, FeedState>(
      builder: (context, feedState) {
        if (feedState is! FeedLoaded) {
          return const Center(
            child: CircularProgressIndicator(color: _primaryColor),
          );
        }

        final tabData = feedState.tabData('groups', isReels: false);
        if (!tabData.hasLoaded && !tabData.isLoading && tabData.error == null) {
          _ensureGroupFeedLoaded();
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent activity',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF65676B),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _ensureGroupFeedLoaded(forceRefresh: true),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text(
                          'Refresh',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (tabData.isLoading && tabData.posts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(
                        child: CircularProgressIndicator(color: _primaryColor),
                      ),
                    )
                  else if (tabData.posts.isEmpty)
                    _buildEmptyFeedCard()
                  else
                    ...tabData.posts.map(
                      (post) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: PostCard(
                            post: post,
                            primaryColor: _primaryColor,
                            state: feedState,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyFeedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 44),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: _softPinkBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.dynamic_feed_rounded,
              size: 32,
              color: _primaryColor,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No recent group activity yet',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _cachedMyGroups.isNotEmpty
                ? 'Select a group on the left to start a discussion, or discover new communities.'
                : 'Join communities from Discover or create your own group to see posts here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: Colors.grey[600]),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () => _selectSection(_GroupsWebSection.discover),
                icon: const Icon(Icons.explore_rounded, size: 18),
                label: const Text('Discover Groups'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _openCreateGroup,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create New Group'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  side: BorderSide(color: _primaryColor.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 2. Discover Groups Grid ---
  Widget _buildDiscoverView(BuildContext context, bool isLoading) {
    final discoverGroups = _cachedDiscoverGroups
        .where(
          (g) => !g.isUserOwner && !g.isMember && g.ownerId != _currentUserId,
        )
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Discover',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Communities you might be interested in',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF65676B)),
              ),
              const SizedBox(height: 18),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  ),
                )
              else if (discoverGroups.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 48,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.explore_off_outlined,
                        size: 52,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No new public groups to discover right now',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 600 ? 2 : 1;
                    const spacing = 16.0;
                    final cardWidth = (constraints.maxWidth -
                            (spacing * (crossAxisCount - 1))) /
                        crossAxisCount;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: discoverGroups
                          .map(
                            (g) => SizedBox(
                              width: cardWidth,
                              child: _buildDiscoverCard(context, g),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoverCard(BuildContext context, GroupModel group) {
    final memberCount =
        GroupModel.getKnownMemberCount(group.id, group.membersCount);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectGroup(group),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover banner
            SizedBox(
              height: 140,
              width: double.infinity,
              child: group.coverPhotoUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: group.coverPhotoUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 500,
                      errorWidget: (_, __, ___) => _coverFallbackBanner(),
                    )
                  : _coverFallbackBanner(),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        group.privacyLevel == 'PUBLIC'
                            ? Icons.public
                            : Icons.lock_outline,
                        size: 13.5,
                        color: const Color(0xFF65676B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${group.privacyLevel == 'PUBLIC' ? 'Public' : 'Private'} group · ${formatCompactCount(memberCount)} ${memberCount == 1 ? 'member' : 'members'}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF65676B),
                        ),
                      ),
                    ],
                  ),
                  if (group.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      group.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4B5563),
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () {
                              context
                                  .read<GroupBloc>()
                                  .add(JoinGroupEvent(group.id));
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _softPinkBg,
                              foregroundColor: _primaryColor,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Join Group',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 36,
                        child: OutlinedButton(
                          onPressed: () => _selectGroup(group),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF374151),
                            side: const BorderSide(color: Color(0xFFD1D5DB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'View',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverFallbackBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _primaryColor.withValues(alpha: 0.14),
            _primaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.groups_rounded,
          size: 46,
          color: _primaryColor,
        ),
      ),
    );
  }

  // --- 3. Your Groups Grid (+ Owned / Invitations filter) ---
  Widget _buildYourGroupsView(BuildContext context, bool isLoading) {
    final owned = _cachedMyGroups
        .where((g) => g.isUserOwner || g.ownerId == _currentUserId)
        .toList();
    final visibleGroups = _yourGroupsFilter == 'owned'
        ? owned
        : (_yourGroupsFilter == 'invitations'
            ? const <GroupModel>[]
            : _cachedMyGroups);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'All groups you\'ve joined (${_cachedMyGroups.length})',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip('All (${_cachedMyGroups.length})', 'all'),
                  _buildFilterChip('Groups you manage (${owned.length})', 'owned'),
                  _buildFilterChip('Invitations', 'invitations'),
                ],
              ),
              const SizedBox(height: 18),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  ),
                )
              else if (visibleGroups.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 48,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _yourGroupsFilter == 'invitations'
                            ? Icons.mail_outline_rounded
                            : Icons.groups_outlined,
                        size: 52,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _yourGroupsFilter == 'invitations'
                            ? 'No group invitations yet'
                            : 'No groups found here yet',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 600 ? 2 : 1;
                    const spacing = 14.0;
                    final cardWidth = (constraints.maxWidth -
                            (spacing * (crossAxisCount - 1))) /
                        crossAxisCount;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: visibleGroups
                          .map(
                            (g) => SizedBox(
                              width: cardWidth,
                              child: _buildYourGroupCard(g),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String key) {
    final active = _yourGroupsFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: active ? _primaryColor : const Color(0xFF374151),
        ),
      ),
      selected: active,
      selectedColor: _softPinkBg,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: active
            ? _primaryColor.withValues(alpha: 0.45)
            : const Color(0xFFD1D5DB),
      ),
      onSelected: (_) => setState(() => _yourGroupsFilter = key),
    );
  }

  Widget _buildYourGroupCard(GroupModel group) {
    final memberCount =
        GroupModel.getKnownMemberCount(group.id, group.membersCount);
    final isOwner = group.isUserOwner || group.ownerId == _currentUserId;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectGroup(group),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: _softPinkBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: group.coverPhotoUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: group.coverPhotoUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 200,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.groups_rounded,
                              color: _primaryColor,
                              size: 28,
                            ),
                          )
                        : const Icon(
                            Icons.groups_rounded,
                            color: _primaryColor,
                            size: 28,
                          ),
                  ),
                  const SizedBox(width: 12),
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
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                            if (isOwner) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _softPinkBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Owner',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: _primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${group.privacyLevel == 'PUBLIC' ? 'Public' : 'Private'} group · ${formatCompactCount(memberCount)} ${memberCount == 1 ? 'member' : 'members'}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF65676B),
                          ),
                        ),
                        if (group.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            group.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton(
                  onPressed: () => _selectGroup(group),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _softPinkBg,
                    foregroundColor: _primaryColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'View group',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
