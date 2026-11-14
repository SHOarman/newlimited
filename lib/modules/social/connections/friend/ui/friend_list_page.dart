import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';

class FriendListPage extends StatelessWidget {
  const FriendListPage({super.key});

  // --- Design Constants (Synchronized with FriendsPage) ---
  static const Color primaryColor = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Assuming FetchFriendsData triggers the API call for the full friend list
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
      child: Scaffold(
        backgroundColor: pageBackgroundColor,
        appBar: _buildAppBar(context),
        body: BlocBuilder<FriendsBloc, FriendsState>(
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
              // Assuming 'friends' is a list within your FriendsLoaded state
              final friends = state.friends;

              if (friends.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: friends.length,
                itemBuilder: (context, index) {
                  return _buildFriendListItem(context, friends[index]);
                },
              );
            }

            return const SizedBox.shrink();
          },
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
        icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 28),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friends List',
        style: TextStyle(
          color: primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search, color: iconColor, size: 28),
          onPressed: () {
            /* TODO: Search Action */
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
          Icon(Icons.person_off, size: 80, color: secondaryTextColor),
          SizedBox(height: 20),
          Text(
            'No friends found',
            style: TextStyle(
              fontSize: 18,
              color: secondaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Start adding new connections!',
            style: TextStyle(fontSize: 14, color: secondaryTextColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendListItem(BuildContext context, Friend itemData) {
    final String name = itemData.name;
    final String avatarUrl = itemData.avatarUrl;
    final String status = itemData.isOnline ? "Online" : "Offline";

    return Padding(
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
                ? const Icon(Icons.person, size: 30, color: secondaryTextColor)
                : null,
          ),
          const SizedBox(width: 12),
          // Name and Status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  status,
                  style: TextStyle(
                    color: status == "Online"
                        ? Colors.green
                        : secondaryTextColor,
                    fontSize: 12,
                    fontWeight: status == "Online"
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
              color: secondaryTextColor,
              size: 22,
            ),
            onPressed: () {
              // TODO: Implement navigation to chat
            },
          ),
        ],
      ),
    );
  }
}
