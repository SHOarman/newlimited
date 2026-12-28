import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class FriendListPage extends StatefulWidget {
  const FriendListPage({super.key});

  // --- Design Constants (Synchronized with FriendsPage) ---
  static const Color primaryColor = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  @override
  State<FriendListPage> createState() => _FriendListPageState();
}

class _FriendListPageState extends State<FriendListPage> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier<String>("");
  bool _isSearchVisible = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchQueryNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
      child: WebPageFrame(
        maxWidth: 700,
        child: Scaffold(
        backgroundColor: FriendListPage.pageBackgroundColor,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            if (_isSearchVisible)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (val) => _searchQueryNotifier.value = val,
                  decoration: InputDecoration(
                    hintText: "Search friends...",
                    hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                    prefixIcon: const Icon(Icons.search, color: FriendListPage.primaryColor),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        _searchQueryNotifier.value = "";
                      },
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF3F3F3),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: BlocBuilder<FriendsBloc, FriendsState>(
                builder: (context, state) {
                  if (state is FriendsLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: FriendListPage.primaryColor),
                    );
                  }

                  if (state is FriendsError) {
                    return Center(child: Text("Error: ${state.message}"));
                  }

                  if (state is FriendsLoaded) {
                    final friends = state.friends;

                    if (friends.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ValueListenableBuilder<String>(
                      valueListenable: _searchQueryNotifier,
                      builder: (context, query, _) {
                        final filtered = friends.where((f) {
                          if (query.trim().isEmpty) return true;
                          final q = query.trim().toLowerCase();
                          return f.name.toLowerCase().contains(q) ||
                              f.username.toLowerCase().contains(q);
                        }).toList();

                        if (filtered.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.search_off, size: 60, color: FriendListPage.secondaryTextColor),
                                SizedBox(height: 12),
                                Text(
                                  "No matching friends found",
                                  style: TextStyle(color: FriendListPage.secondaryTextColor),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return _buildFriendListItem(context, filtered[index]);
                          },
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // --- UI Components ---

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: FriendListPage.pageBackgroundColor,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: FriendListPage.primaryColor, size: 28),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friends List',
        style: TextStyle(
          color: FriendListPage.primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isSearchVisible ? Icons.close : Icons.search,
            color: FriendListPage.iconColor,
            size: 26,
          ),
          onPressed: () {
            setState(() {
              _isSearchVisible = !_isSearchVisible;
              if (!_isSearchVisible) {
                _searchController.clear();
                _searchQueryNotifier.value = "";
              }
            });
          },
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.person_off, size: 80, color: FriendListPage.secondaryTextColor),
          SizedBox(height: 20),
          Text(
            'No friends found',
            style: TextStyle(
              fontSize: 18,
              color: FriendListPage.secondaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Start adding new connections!',
            style: TextStyle(fontSize: 14, color: FriendListPage.secondaryTextColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendListItem(BuildContext context, Friend itemData) {
    final String name =
        itemData.name.isNotEmpty ? itemData.name : itemData.username;
    final String avatarUrl = itemData.avatarUrl;
    final String status = itemData.isOnline ? "Online" : "Offline";
    final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
    final targetUserId =
        itemData.resolveProfileUserId(listOwnerId: currentUserId);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: targetUserId.isEmpty
            ? null
            : () async {
                final bloc = context.read<FriendsBloc>();
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfilePage(userId: targetUserId),
                  ),
                );
                if (mounted) {
                  bloc.add(FetchFriendsData());
                }
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.grey[200],
                backgroundImage: (avatarUrl.isNotEmpty)
                    ? CachedNetworkImageProvider(avatarUrl)
                    : null,
                child: (avatarUrl.isEmpty)
                    ? const Icon(
                        Icons.person,
                        size: 30,
                        color: FriendListPage.secondaryTextColor,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              // Name and Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: FriendListPage.primaryTextColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (itemData.isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 15),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      itemData.username.isNotEmpty
                          ? "@${itemData.username}"
                          : status,
                      style: TextStyle(
                        color: itemData.username.isEmpty && status == "Online"
                            ? Colors.green
                            : FriendListPage.secondaryTextColor,
                        fontSize: 12,
                        fontWeight:
                            itemData.username.isEmpty && status == "Online"
                                ? FontWeight.bold
                                : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              // Message Action
              IconButton(
                icon: const Icon(
                  Icons.message,
                  color: FriendListPage.secondaryTextColor,
                  size: 22,
                ),
                onPressed: () {
                  Fluttertoast.showToast(msg: "Messaging will be added soon!");
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
