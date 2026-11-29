import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';

class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key});

  // --- Design Constants (Synchronized with reference) ---
  static const Color primaryColor = Color(0xfff50083); // Pink
  static const Color primaryButtonColorBlue = Color(
    0xfff50083,
  ); // Hex from reference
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
              return SingleChildScrollView(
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
                    const SizedBox(height: 20),
                  ],
                ),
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
          onPressed: () {},
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildTopNavButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5.0),
      child: Row(
        children: [
          _navButton("Friend List", () {
            Navigator.pushNamed(context, '/friend_list');
            Fluttertoast.showToast(
              msg: "Friend List clicked",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.BOTTOM,
              backgroundColor: primaryColor,
              textColor: Colors.white,
            );
          }),
          _navButton("Friend Suggestions", () {
            Navigator.pushNamed(context, '/suggestions');
            Fluttertoast.showToast(
              msg: "Friend Suggestions clicked",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.BOTTOM,
              backgroundColor: primaryColor,
              textColor: Colors.white,
            );
          }),
        ],
      ),
    );
  }

  Widget _navButton(String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 10, top: 5, bottom: 5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: primaryColor, width: 1),
        ),
        child: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: primaryTextColor,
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
        top: 20.0,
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

  Widget _buildRequestItem(BuildContext context, FriendRequest item) {
    final bool isAccepted = item.friendshipStatus.toUpperCase() == 'ACCEPTED';
    if (isAccepted) {
      return _baseListItem(
        name: item.name,
        avatar: item.avatarUrl,
        details: item.isOnline ? "Online" : "Offline",
        action1Text: "Friends",
        action1OnTap: () {},
        action2Text: "",
        action2OnTap: () {},
        action1Color: secondaryButtonColor,
        action1TextColor: secondaryButtonTextColor,
        showAction2: false,
      );
    }

    return _baseListItem(
      name: item.name,
      avatar: item.avatarUrl,
      details: item.isOnline
          ? "Online"
          : "Offline", // Using placeholder logic from reference
      action1Text: "Accept",
      action1OnTap: () {
        context.read<FriendsBloc>().add(
          AcceptFriendRequest(item.id, item.userId),
        );
      },
      action2Text: "Reject",
      action2OnTap: () {
        context.read<FriendsBloc>().add(RejectFriendRequest(item.id));
      },
      action1Color: primaryColor,
    );
  }

  Widget _buildSuggestionItem(BuildContext context, FriendSuggestion itemData) {
    final bool isRequested = itemData.friendshipStatus?.toUpperCase() == "PENDING"
        ? true
        : false; // Example condition, adjust based on your actual data model

    final bool isFollowing = itemData.isFollowing;

    final String name = itemData.fullName;
    final String? avatarUrl = itemData.profilePicture.isNotEmpty
        ? itemData.profilePicture
        : null;
    final int mutualFriends = itemData.totalScore;
    final String detailsText = mutualFriends > 0
        ? '👥 $mutualFriends mutual friends'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0),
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
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (detailsText.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    detailsText,
                    style: const TextStyle(
                      color: secondaryTextColor,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (isRequested) {
                            // TODO: Add CancelFriendRequest event to your Bloc
                            context.read<FriendsBloc>().add(
                              CancelFriend(itemData.id),
                            );
                          } else {
                            context.read<FriendsBloc>().add(
                              AddFriend(itemData.id),
                            );
                          }
                        },
                        style: _buttonStyle(
                          isRequested ? secondaryButtonColor : primaryColor,
                          isRequested ? secondaryButtonTextColor : Colors.white,
                        ),
                        child: Text(
                          isRequested ? 'Cancel Request' : 'Connect',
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
                          secondaryButtonColor,
                          secondaryButtonTextColor,
                          elevation: 0,
                        ),
                        child: Text(isFollowing ? 'Unfollow' : 'Follow'),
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

  Widget _baseListItem({
    required String name,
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
    return GestureDetector(
      onTap: () {
        // Handle item tap if needed
        Fluttertoast.showToast(
          msg: "$name tapped for profile view",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: primaryColor,
          textColor: Colors.white,
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 1.0),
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
                  if (details != null) ...[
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
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: showAction2 ? action1OnTap : null,
                          style: _buttonStyle(
                            action1Color,
                            action1TextColor,
                            elevation: showAction2 ? 1.0 : 0.0,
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
                              elevation: 0,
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
    );
  }

  Widget _buildSeeAllButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 5.0),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: () {
            Navigator.pushNamed(context, '/friend_requests');
            Fluttertoast.showToast(
              msg: "See all friend requests clicked",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.BOTTOM,
              backgroundColor: primaryColor,
              textColor: Colors.white,
            );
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
            'See all',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ),
    );
  }
}
