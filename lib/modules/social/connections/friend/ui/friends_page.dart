import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key});

  // --- Design Constants (Synchronized with reference) ---
  static const Color primaryColor = Color(0xfff50083); // Pink
  static const Color primaryButtonColorBlue = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color secondaryButtonTextColor = Colors.black87;
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  Future<void> _openUserProfile(BuildContext context, String userId) async {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) return;
    final friendsBloc = context.read<FriendsBloc>();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(userId: trimmed)),
    );
    if (context.mounted) {
      friendsBloc.add(FetchFriendsData());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
      child: WebPageFrame(
        maxWidth: 720,
        child: Scaffold(
        backgroundColor: pageBackgroundColor,
        appBar: _buildAppBar(context),
        body: BlocConsumer<FriendsBloc, FriendsState>(
          listener: (context, state) {
            if (state is FriendsError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is FriendsLoading) {
              return const Center(
                child: CircularProgressIndicator(color: primaryColor),
              );
            }
            if (state is FriendsError) {
              return Center(child: Text("Error: ${state.message}"));
            }
            if (state is FriendsLoaded) {
              return RefreshIndicator(
                color: primaryColor,
                onRefresh: () async {
                  context.read<FriendsBloc>().add(FetchFriendsData());
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopNavButtons(context),
                      // Friend Requests Section
                      if (state.friendRequests.isNotEmpty) ...[
                        _buildSectionHeader("Friend Requests"),
                        ...state.friendRequests.map(
                          (item) => _buildRequestItem(context, item),
                        ),
                        _buildSeeAllButton(context),
                      ],
                      // People You May Know Section
                      if (state.suggestions.isNotEmpty) ...[
                        _buildSectionHeader("People you may know"),
                        ...state.suggestions.map(
                          (item) => _buildSuggestionItem(context, item),
                        ),
                      ],
                      if (state.friendRequests.isEmpty &&
                          state.suggestions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 64,
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.people_outline,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  "No requests or suggestions right now",
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
      ),
    );
  }

  // --- UI Components ---

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: pageBackgroundColor,
      elevation: 0.5,
      leading: IconButton(
        icon:
            const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 28),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friends',
        style: TextStyle(
          color: primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search, color: iconColor, size: 28),
          onPressed: () => Navigator.pushNamed(context, '/suggestions'),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildTopNavButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _navButton("Friend List", () async {
            final bloc = context.read<FriendsBloc>();
            await Navigator.pushNamed(context, '/friend_list');
            if (context.mounted) bloc.add(FetchFriendsData());
          }),
          _navButton("Friend Requests", () async {
            final bloc = context.read<FriendsBloc>();
            await Navigator.pushNamed(context, '/friend_requests');
            if (context.mounted) bloc.add(FetchFriendsData());
          }),
          _navButton("Suggestions", () async {
            final bloc = context.read<FriendsBloc>();
            await Navigator.pushNamed(context, '/suggestions');
            if (context.mounted) bloc.add(FetchFriendsData());
          }),
        ],
      ),
    );
  }

  Widget _navButton(String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0F6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: primaryColor.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 15.0,
        right: 15.0,
        top: 16.0,
        bottom: 10.0,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: primaryTextColor,
          fontSize: 18,
          fontWeight: FontWeight.bold,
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
      minimumSize: const Size(20, 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _buildRequestItem(BuildContext context, FriendRequest item) {
    final normalized = item.friendshipStatus.trim().toLowerCase();
    final bool isAccepted = normalized == 'accepted' || normalized == 'friends';
    final String details = item.username.isNotEmpty
        ? "@${item.username}"
        : (item.isOnline ? "Online" : "Offline");

    if (isAccepted) {
      return _baseListItem(
        context: context,
        profileUserId: item.profileUserId,
        name: item.name,
        isVerified: item.isVerified,
        avatar: item.avatarUrl,
        details: details,
        action1Text: "Connected",
        action1OnTap: () => _openUserProfile(context, item.profileUserId),
        action2Text: "",
        action2OnTap: () {},
        action1Color: secondaryButtonColor,
        action1TextColor: secondaryButtonTextColor,
        showAction2: false,
      );
    }

    return _baseListItem(
      context: context,
      profileUserId: item.profileUserId,
      name: item.name,
      isVerified: item.isVerified,
      avatar: item.avatarUrl,
      details: details,
      action1Text: "Accept",
      action1OnTap: () {
        context.read<FriendsBloc>().add(
              AcceptFriendRequest(item.id, item.userId),
            );
      },
      action2Text: "Decline",
      action2OnTap: () {
        context.read<FriendsBloc>().add(RejectFriendRequest(item.id));
      },
      action1Color: primaryColor,
    );
  }

  Widget _buildSuggestionItem(BuildContext context, FriendSuggestion itemData) {
    final status = itemData.normalizedFriendshipStatus;
    final bool isRequested = status == "pending";
    final bool isAccepted = status == "accepted" || status == "friends";
    final bool isFollowing = itemData.isFollowing;

    final String name =
        itemData.fullName.isNotEmpty ? itemData.fullName : itemData.username;
    final String? avatarUrl =
        itemData.profilePicture.isNotEmpty ? itemData.profilePicture : null;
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
                        color: secondaryTextColor,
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
                              color: primaryTextColor,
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
                          color: secondaryTextColor,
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
                                  ? secondaryButtonColor
                                  : primaryColor,
                              isRequested || isAccepted
                                  ? secondaryButtonTextColor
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
                                  ? secondaryButtonColor
                                  : const Color(0xFFFFF0F6),
                              isFollowing
                                  ? secondaryButtonTextColor
                                  : primaryColor,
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

  Widget _baseListItem({
    required BuildContext context,
    required String profileUserId,
    required String name,
    required bool isVerified,
    required String? avatar,
    required String? details,
    required String action1Text,
    required VoidCallback action1OnTap,
    required String action2Text,
    required VoidCallback action2OnTap,
    required Color action1Color,
    Color action1TextColor = Colors.white,
    bool showAction2 = true,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openUserProfile(context, profileUserId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.grey[200],
                backgroundImage: (avatar != null && avatar.isNotEmpty)
                    ? CachedNetworkImageProvider(avatar)
                    : null,
                child: (avatar == null || avatar.isEmpty)
                    ? const Icon(
                        Icons.person,
                        size: 30,
                        color: secondaryTextColor,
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
                              color: primaryTextColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 15),
                        ],
                      ],
                    ),
                    if (details != null && details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details,
                        style: const TextStyle(
                          color: secondaryTextColor,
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
                            onPressed: action1OnTap,
                            style: _buttonStyle(
                              action1Color,
                              action1TextColor,
                            ),
                            child: Text(action1Text),
                          ),
                        ),
                        if (showAction2) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: action2OnTap,
                              style: _buttonStyle(
                                secondaryButtonColor,
                                secondaryButtonTextColor,
                              ),
                              child: Text(action2Text),
                            ),
                          ),
                        ],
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

  Widget _buildSeeAllButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 6.0),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: () async {
            final bloc = context.read<FriendsBloc>();
            await Navigator.pushNamed(context, '/friend_requests');
            if (context.mounted) bloc.add(FetchFriendsData());
          },
          style: TextButton.styleFrom(
            backgroundColor: secondaryButtonColor,
            foregroundColor: secondaryButtonTextColor,
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          child: const Text(
            'See all requests',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ),
    );
  }
}
