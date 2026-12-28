import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class FriendRequestPage extends StatelessWidget {
  const FriendRequestPage({super.key});

  // --- Design Constants ---
  static const Color primaryColor = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color secondaryButtonTextColor = Colors.black87;
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  Future<void> _openUserProfile(BuildContext context, String userId) async {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) return;
    final bloc = context.read<FriendsBloc>();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(userId: trimmed)),
    );
    if (context.mounted) {
      bloc.add(FetchFriendsData());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
      child: DefaultTabController(
        length: 2,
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
                return TabBarView(
                  children: [
                    _buildReceivedList(context, state.friendRequests),
                    _buildSentList(context, state.sentRequests),
                  ],
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: pageBackgroundColor,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          color: primaryColor,
          size: 28,
        ),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friend Requests',
        style: TextStyle(
          color: primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      bottom: const TabBar(
        labelColor: primaryColor,
        unselectedLabelColor: Colors.grey,
        indicatorColor: primaryColor,
        indicatorWeight: 3,
        tabs: [
          Tab(text: "Received"),
          Tab(text: "Sent"),
        ],
      ),
    );
  }

  Widget _buildReceivedList(
    BuildContext context,
    List<FriendRequest> requests,
  ) {
    if (requests.isEmpty) {
      return _buildEmptyState(
        title: 'No pending requests',
        subtitle: 'When people send you requests, they will appear here.',
      );
    }

    return RefreshIndicator(
      color: primaryColor,
      onRefresh: () async {
        context.read<FriendsBloc>().add(FetchFriendsData());
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: requests.length,
        itemBuilder: (context, index) =>
            _buildReceivedRequestItem(context, requests[index]),
      ),
    );
  }

  Widget _buildSentList(
    BuildContext context,
    List<FriendRequest> sentRequests,
  ) {
    if (sentRequests.isEmpty) {
      return _buildEmptyState(
        title: 'No sent requests',
        subtitle: 'Connection requests you send will appear here.',
      );
    }

    return RefreshIndicator(
      color: primaryColor,
      onRefresh: () async {
        context.read<FriendsBloc>().add(FetchFriendsData());
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 10),
        itemCount: sentRequests.length,
        itemBuilder: (context, index) =>
            _buildSentRequestItem(context, sentRequests[index]),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.person_add_disabled,
              size: 72,
              color: secondaryTextColor,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                color: secondaryTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: secondaryTextColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivedRequestItem(
    BuildContext context,
    FriendRequest itemData,
  ) {
    final String name =
        itemData.name.isNotEmpty ? itemData.name : itemData.username;
    final String avatarUrl = itemData.avatarUrl;
    final normalized = itemData.friendshipStatus.trim().toLowerCase();
    final bool isAccepted = normalized == 'accepted' || normalized == 'friends';
    final String details = itemData.username.isNotEmpty
        ? "@${itemData.username}"
        : (itemData.isOnline ? "Online" : "");

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openUserProfile(context, itemData.profileUserId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.grey[200],
                backgroundImage: (avatarUrl.isNotEmpty)
                    ? CachedNetworkImageProvider(avatarUrl)
                    : null,
                child: (avatarUrl.isEmpty)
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
                    if (details.isNotEmpty) ...[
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
                    if (isAccepted)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () =>
                              _openUserProfile(context, itemData.profileUserId),
                          style: _buttonStyle(
                            secondaryButtonColor,
                            secondaryButtonTextColor,
                          ),
                          child: const Text('Connected'),
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.read<FriendsBloc>().add(
                                    AcceptFriendRequest(
                                      itemData.id,
                                      itemData.userId,
                                    ),
                                  ),
                              style: _buttonStyle(primaryColor, Colors.white),
                              child: const Text('Accept'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.read<FriendsBloc>().add(
                                    RejectFriendRequest(itemData.id),
                                  ),
                              style: _buttonStyle(
                                secondaryButtonColor,
                                secondaryButtonTextColor,
                              ),
                              child: const Text('Decline'),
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

  Widget _buildSentRequestItem(BuildContext context, FriendRequest itemData) {
    final String recipientId = itemData.friendId.trim().isNotEmpty
        ? itemData.friendId.trim()
        : itemData.id.trim();
    final String name =
        itemData.name.isNotEmpty ? itemData.name : itemData.username;
    final String avatarUrl = itemData.avatarUrl;
    final String details =
        itemData.username.isNotEmpty ? "@${itemData.username}" : "Pending";

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openUserProfile(context, recipientId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.grey[200],
                backgroundImage: (avatarUrl.isNotEmpty)
                    ? CachedNetworkImageProvider(avatarUrl)
                    : null,
                child: (avatarUrl.isEmpty)
                    ? const Icon(
                        Icons.person,
                        size: 28,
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
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  context.read<FriendsBloc>().add(
                        CancelFriend(
                          recipientId,
                          requestId: itemData.id,
                        ),
                      );
                },
                style: _buttonStyle(
                  secondaryButtonColor,
                  secondaryButtonTextColor,
                ),
                child: const Text('Cancel Request'),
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
      minimumSize: const Size(20, 34),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
