import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class FriendSuggestionsPage extends StatefulWidget {
  const FriendSuggestionsPage({super.key});

  static const Color primaryColor = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color secondaryButtonTextColor = Colors.black87;
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  @override
  State<FriendSuggestionsPage> createState() => _FriendSuggestionsPageState();
}

class _FriendSuggestionsPageState extends State<FriendSuggestionsPage> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier<String>('');
  bool _isSearchVisible = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchQueryNotifier.dispose();
    super.dispose();
  }

  Future<void> _openUserProfile(BuildContext context, String userId) async {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) return;
    final bloc = context.read<FriendsBloc>();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(userId: trimmed)),
    );
    if (mounted) {
      bloc.add(FetchFriendsData());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
      child: WebPageFrame(
        maxWidth: 720,
        child: Scaffold(
        backgroundColor: FriendSuggestionsPage.pageBackgroundColor,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            if (_isSearchVisible)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (val) => _searchQueryNotifier.value = val,
                  decoration: InputDecoration(
                    hintText: "Search suggested people...",
                    hintStyle:
                        const TextStyle(color: Colors.grey, fontSize: 14),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: FriendSuggestionsPage.primaryColor,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey),
                      onPressed: () {
                        _searchController.clear();
                        _searchQueryNotifier.value = '';
                      },
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF3F3F3),
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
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
                      child: CircularProgressIndicator(
                        color: FriendSuggestionsPage.primaryColor,
                      ),
                    );
                  }
                  if (state is FriendsError) {
                    return Center(child: Text("Error: ${state.message}"));
                  }
                  if (state is FriendsLoaded) {
                    final suggestions = state.suggestions;
                    if (suggestions.isEmpty) return _buildEmptyState();

                    return ValueListenableBuilder<String>(
                      valueListenable: _searchQueryNotifier,
                      builder: (context, query, _) {
                        final filtered = suggestions.where((s) {
                          if (query.trim().isEmpty) return true;
                          final q = query.trim().toLowerCase();
                          return s.fullName.toLowerCase().contains(q) ||
                              s.username.toLowerCase().contains(q) ||
                              s.city.toLowerCase().contains(q);
                        }).toList();

                        if (filtered.isEmpty) {
                          return const Center(
                            child: Text(
                              'No matching people found',
                              style: TextStyle(
                                color: FriendSuggestionsPage.secondaryTextColor,
                              ),
                            ),
                          );
                        }

                        return RefreshIndicator(
                          color: FriendSuggestionsPage.primaryColor,
                          onRefresh: () async {
                            context.read<FriendsBloc>().add(FetchFriendsData());
                          },
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) =>
                                _buildFriendSuggestionItem(
                              context,
                              filtered[index],
                            ),
                          ),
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

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: FriendSuggestionsPage.pageBackgroundColor,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          color: FriendSuggestionsPage.primaryColor,
          size: 28,
        ),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friend Suggestions',
        style: TextStyle(
          color: FriendSuggestionsPage.primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isSearchVisible ? Icons.close : Icons.search,
            color: FriendSuggestionsPage.iconColor,
            size: 26,
          ),
          onPressed: () {
            setState(() {
              _isSearchVisible = !_isSearchVisible;
              if (!_isSearchVisible) {
                _searchController.clear();
                _searchQueryNotifier.value = '';
              }
            });
          },
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_add_disabled,
            size: 80,
            color: FriendSuggestionsPage.secondaryTextColor,
          ),
          SizedBox(height: 20),
          Text(
            'No new suggestions',
            style: TextStyle(
              fontSize: 18,
              color: FriendSuggestionsPage.secondaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Check back later!',
            style: TextStyle(
              fontSize: 14,
              color: FriendSuggestionsPage.secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendSuggestionItem(
    BuildContext context,
    FriendSuggestion itemData,
  ) {
    final status = itemData.normalizedFriendshipStatus;
    final bool isRequested = status == "pending";
    final bool isAccepted = status == "accepted" || status == "friends";
    final bool isFollowing = itemData.isFollowing;

    final String name =
        itemData.fullName.isNotEmpty ? itemData.fullName : itemData.username;
    final String? avatarUrl = itemData.profilePicture.isNotEmpty
        ? itemData.profilePicture
        : null;
    final int mutualFriends = itemData.totalScore;
    final location = [itemData.city, itemData.country]
        .where((e) => e.trim().isNotEmpty)
        .join(', ');
    final String detailsText = mutualFriends > 0
        ? '$mutualFriends mutual connections'
        : (itemData.username.isNotEmpty
            ? '@${itemData.username}'
            : location);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openUserProfile(context, itemData.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.grey[200],
                backgroundImage: avatarUrl != null
                    ? CachedNetworkImageProvider(avatarUrl)
                    : null,
                child: avatarUrl == null
                    ? const Icon(
                        Icons.person,
                        size: 30,
                        color: FriendSuggestionsPage.secondaryTextColor,
                      )
                    : null,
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
                            name,
                            style: const TextStyle(
                              color: FriendSuggestionsPage.primaryTextColor,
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
                    if (detailsText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detailsText,
                        style: const TextStyle(
                          color: FriendSuggestionsPage.secondaryTextColor,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isAccepted
                                ? () => _openUserProfile(context, itemData.id)
                                : () {
                                    if (isRequested) {
                                      context.read<FriendsBloc>().add(
                                            CancelFriend(
                                              itemData.id,
                                              requestId:
                                                  itemData.friendRequestId,
                                            ),
                                          );
                                    } else {
                                      context.read<FriendsBloc>().add(
                                            AddFriend(itemData.id),
                                          );
                                    }
                                  },
                            style: _buttonStyle(
                              isRequested || isAccepted
                                  ? FriendSuggestionsPage.secondaryButtonColor
                                  : FriendSuggestionsPage.primaryColor,
                              isRequested || isAccepted
                                  ? FriendSuggestionsPage
                                      .secondaryButtonTextColor
                                  : Colors.white,
                            ),
                            child: Text(
                              isAccepted
                                  ? 'Connected'
                                  : (isRequested
                                      ? 'Cancel Request'
                                      : 'Connect'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (isFollowing) {
                                context.read<FriendsBloc>().add(
                                      UnfollowUser(itemData.id),
                                    );
                              } else {
                                context.read<FriendsBloc>().add(
                                      FollowUser(itemData.id),
                                    );
                              }
                            },
                            style: _buttonStyle(
                              isFollowing
                                  ? FriendSuggestionsPage.secondaryButtonColor
                                  : const Color(0xFFFFF0F6),
                              isFollowing
                                  ? FriendSuggestionsPage
                                      .secondaryButtonTextColor
                                  : FriendSuggestionsPage.primaryColor,
                              elevation: 0,
                            ),
                            child: Text(
                              isFollowing
                                  ? 'Following'
                                  : (itemData.isFollowedBy
                                      ? 'Follow Back'
                                      : 'Follow'),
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
      ),
    );
  }

  ButtonStyle _buttonStyle(
    Color backgroundColor,
    Color foregroundColor, {
    double elevation = 0.0,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
      elevation: elevation,
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
