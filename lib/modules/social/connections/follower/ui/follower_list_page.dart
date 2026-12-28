import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_bloc.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_event.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_state.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class FollowerListPage extends StatefulWidget {
  const FollowerListPage({
    super.key,
    required this.userId,
    required this.fullName,
    required this.username,
    this.initialIndex = 0,
  });

  final String userId;
  final String fullName;
  final String username;
  final int initialIndex; // 0 for Followers, 1 for Following

  static const Color primaryColor = Color(0xfff50083);

  @override
  State<FollowerListPage> createState() => _FollowerListPageState();
}

class _FollowerListPageState extends State<FollowerListPage> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier<String>("");
  Timer? _searchDebounce;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchQueryNotifier.dispose();
    super.dispose();
  }

  void _onSearchChanged(BuildContext blocContext, String value) {
    _searchQueryNotifier.value = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final q = value.trim();
      blocContext.read<FollowerBloc>().add(
            FetchFollowers(widget.userId, search: q.isEmpty ? null : q),
          );
      blocContext.read<FollowerBloc>().add(
            FetchFollowings(widget.userId, search: q.isEmpty ? null : q),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FollowerBloc(getIt())
        ..add(FetchFollowers(widget.userId))
        ..add(FetchFollowings(widget.userId)),
      child: DefaultTabController(
        length: 2,
        initialIndex: widget.initialIndex,
        child: Builder(
          builder: (blocContext) => WebPageFrame(
            maxWidth: 700,
            child: Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0.5,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: FollowerListPage.primaryColor,
                  size: 28,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                widget.fullName.isNotEmpty ? widget.fullName : "Network",
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              bottom: const TabBar(
                labelColor: FollowerListPage.primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: FollowerListPage.primaryColor,
                indicatorWeight: 3,
                tabs: [
                  Tab(text: "Followers"),
                  Tab(text: "Following"),
                ],
              ),
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 10.0,
                  ),
                  child: ValueListenableBuilder<String>(
                    valueListenable: _searchQueryNotifier,
                    builder: (context, searchQuery, _) {
                      return TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            _onSearchChanged(blocContext, value),
                        decoration: InputDecoration(
                          hintText: "Search connections...",
                          hintStyle: const TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: FollowerListPage.primaryColor,
                          ),
                          suffixIcon: searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _onSearchChanged(blocContext, "");
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: const Color(0xFFF3F3F3),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: const BorderSide(
                              color: FollowerListPage.primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: _searchQueryNotifier,
                    builder: (context, searchQuery, _) {
                      return BlocBuilder<FollowerBloc, FollowerState>(
                        builder: (context, state) {
                          if (state.errorMessage != null) {
                            return Center(child: Text(state.errorMessage!));
                          }

                          return TabBarView(
                            children: [
                              _buildList(
                                context,
                                state.followers,
                                state.isLoadingFollowers,
                                "No followers yet",
                                searchQuery,
                              ),
                              _buildList(
                                context,
                                state.followings,
                                state.isLoadingFollowings,
                                "Not following anyone yet",
                                searchQuery,
                              ),
                            ],
                          );
                        },
                      );
                    },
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

  Widget _buildList(
    BuildContext context,
    List<Follower?> items,
    bool isLoading,
    String emptyMsg,
    String searchQuery,
  ) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: FollowerListPage.primaryColor),
      );
    }

    final filteredItems = items.where((item) {
      if (item == null) return false;
      if (searchQuery.trim().isEmpty) return true;
      final query = searchQuery.trim().toLowerCase();
      return item.fullName.toLowerCase().contains(query) ||
          item.username.toLowerCase().contains(query);
    }).toList();

    if (filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.group_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 15),
            Text(
              searchQuery.trim().isNotEmpty
                  ? "No matching connections found"
                  : emptyMsg,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: filteredItems.length,
      itemBuilder: (context, index) {
        final item = filteredItems[index]!;
        return _buildFollowerListItem(context, item);
      },
    );
  }

  Widget _buildFollowerListItem(BuildContext context, Follower itemData) {
    final followerBloc = context.read<FollowerBloc>();
    return ListTile(
      onTap: itemData.id.isEmpty
          ? null
          : () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfilePage(userId: itemData.id),
                ),
              );
              if (!mounted) return;
              final q = _searchController.text.trim();
              followerBloc.add(
                FetchFollowers(widget.userId, search: q.isEmpty ? null : q),
              );
              followerBloc.add(
                FetchFollowings(widget.userId, search: q.isEmpty ? null : q),
              );
            },
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: Colors.grey[200],
        backgroundImage: (itemData.avatarUrl?.isNotEmpty ?? false)
            ? CachedNetworkImageProvider(itemData.avatarUrl!)
            : null,
        child: (itemData.avatarUrl?.isEmpty ?? true)
            ? const Icon(Icons.person, color: Colors.black45)
            : null,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              itemData.fullName.isNotEmpty
                  ? itemData.fullName
                  : itemData.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
          if (itemData.isVerified) ...[
            const SizedBox(width: 4),
            const VerifiedBadge(size: 15),
          ],
        ],
      ),
      subtitle: itemData.username.isNotEmpty
          ? Text(
              "@${itemData.username}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            )
          : null,
      trailing: (_currentUserId != null && itemData.id == _currentUserId)
          ? null
          : _buildActionButton(context, itemData),
    );
  }

  Widget _buildActionButton(BuildContext context, Follower itemData) {
    final bool isFollowing = itemData.isFollowingBack;
    final activeQuery = _searchController.text.trim();

    return SizedBox(
      height: 32,
      child: ElevatedButton(
        onPressed: () {
          context.read<FollowerBloc>().add(
                ToggleFollow(
                  isFollowing,
                  itemData.id,
                  widget.userId,
                  activeSearch: activeQuery.isEmpty ? null : activeQuery,
                ),
              );
        },
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor:
              isFollowing ? Colors.grey[200] : FollowerListPage.primaryColor,
          foregroundColor: isFollowing ? Colors.black87 : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(
          isFollowing ? "Following" : "Follow",
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
