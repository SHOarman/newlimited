import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';

class FriendRequestPage extends StatelessWidget {
  const FriendRequestPage({super.key});

  // --- Design Constants ---
  static const Color primaryColor = Color(0xfff50083);
  static const Color secondaryButtonColor = Color(0xFFE4E6EB);
  static const Color secondaryButtonTextColor = Colors.black;
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black87;
  static const Color pageBackgroundColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsBloc(getIt())..add(FetchFriendsData()),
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
              // Assuming your state has a 'requests' list.
              // If it's named differently (e.g., suggestions), change it here.
              final requests = state.friendRequests;

              if (requests.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: requests.length,
                itemBuilder: (context, index) {
                  return _buildRequestItem(context, requests[index]);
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
        'Friend Requests',
        style: TextStyle(
          color: primaryTextColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search, color: iconColor, size: 28),
          onPressed: () {},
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
          Icon(Icons.person_add_disabled, size: 80, color: secondaryTextColor),
          SizedBox(height: 20),
          Text(
            'No pending requests',
            style: TextStyle(
              fontSize: 18,
              color: secondaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'When people send you requests, they will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: secondaryTextColor),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestItem(BuildContext context, FriendRequest itemData) {
    // Handling potential naming differences in your model (name vs fullName)
    final String name = itemData.name;
    final String avatarUrl = itemData.avatarUrl;
    final bool isAccepted = itemData.friendshipStatus.toUpperCase() == 'ACCEPTED';

    // Details: Showing username
    final String details =
        "@${itemData.username.isNotEmpty ? itemData.username : itemData.name}";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0),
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
                ? const Icon(Icons.person, size: 30, color: secondaryTextColor)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  details,
                  style: const TextStyle(
                    color: secondaryTextColor,
                    fontSize: 8,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (isAccepted)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: null,
                      style: _buttonStyle(
                        secondaryButtonColor,
                        secondaryButtonTextColor,
                        elevation: 0,
                      ),
                      child: const Text('Friends'),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => context.read<FriendsBloc>().add(
                            AcceptFriendRequest(itemData.id, itemData.userId),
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
                            elevation: 0,
                          ),
                          child: const Text('Reject'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _buttonStyle(
    Color backgroundColor,
    Color foregroundColor, {
    double elevation = 1.0,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      elevation: elevation,
      minimumSize: Size(20, 25),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
