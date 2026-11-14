import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';

class FriendSuggestionsPage extends StatelessWidget {
  const FriendSuggestionsPage({super.key});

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
              final suggestions = state.suggestions;
              if (suggestions.isEmpty) return _buildEmptyState();

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: suggestions.length,
                itemBuilder: (context, index) =>
                    _buildFriendSuggestionItem(context, suggestions[index]),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: pageBackgroundColor,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 28),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Text(
        'Friend Suggestions',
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
            'No new suggestions',
            style: TextStyle(
              fontSize: 18,
              color: secondaryTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Check back later!',
            style: TextStyle(fontSize: 14, color: secondaryTextColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendSuggestionItem(
    BuildContext context,
    FriendSuggestion itemData,
  ) {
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
                    SizedBox(
                      width: 120,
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
                    SizedBox(
                      width: 120,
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

  ButtonStyle _buttonStyle(
    Color backgroundColor,
    Color foregroundColor, {
    double elevation = 1.0,
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      elevation: elevation,
      minimumSize: const Size(
        0,
        32,
      ), // Adjusted for better touch target than Size(20, 25)
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
