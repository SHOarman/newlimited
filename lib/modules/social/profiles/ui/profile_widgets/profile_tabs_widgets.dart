import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/ui/edit/edit_profile_page.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

class ProfileDetailedAboutTab extends StatelessWidget {
  final ProfileModel user;
  final ScrollPhysics? physics;

  const ProfileDetailedAboutTab({
    super.key,
    required this.user,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: physics,
      padding: const EdgeInsets.symmetric(horizontal: 25.0, vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "About Me",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              if (getIt<AuthLocalDataSource>().getUserIdSync() == user.id)
                IconButton(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfilePage(user: user),
                      ),
                    );
                    if (context.mounted) {
                      context.read<ProfileBloc>().add(FetchProfileData());
                    }
                  },
                  icon: const Icon(Icons.edit_note, color: Colors.pinkAccent),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _buildSectionHeader("Personal Details"),
          _buildInfoTile(Icons.person_outline, "Username", "@${user.username}"),
          _buildInfoTile(Icons.transgender, "Gender", "Not specified"),
          _buildInfoTile(Icons.favorite_border, "Relationship", "Single"),
          _buildInfoTile(
            user.isProfileLocked ? Icons.lock_outline : Icons.lock_open_outlined,
            "Privacy",
            user.isProfileLocked ? "Profile Locked" : "Public Profile",
          ),
          const Divider(height: 30),
          _buildSectionHeader("Location"),
          _buildInfoTile(
            Icons.location_on_outlined,
            "Address",
            "${user.city}, ${user.country}",
          ),
          const Divider(height: 30),
          const Text(
            "About",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user.about.isNotEmpty ? user.about : "No description provided.",
            style: const TextStyle(
              color: Colors.black54,
              height: 1.4,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Biography",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user.bio.isNotEmpty ? user.bio : "No bio provided.",
            style: const TextStyle(
              color: Colors.black54,
              height: 1.4,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.pinkAccent,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.pinkAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: Colors.pinkAccent),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileFriendsTab extends StatelessWidget {
  final ProfileModel user;
  final ProfileState state;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ScrollPhysics? physics;
  final bool shrinkWrap;

  const ProfileFriendsTab({
    super.key,
    required this.user,
    required this.state,
    this.primaryTextColor = Colors.black87,
    this.secondaryTextColor = Colors.black54,
    this.physics,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    if (state is! ProfileLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final friends = (state as ProfileLoaded).friends ?? [];

    if (friends.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40.0),
        child: Center(child: Text("No friends found")),
      );
    }

    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics,
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: friends.length,
      itemBuilder: (context, index) {
        final friend = friends[index];
        if (friend == null) return const SizedBox.shrink();
        return _buildFriendListItem(context, friend);
      },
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
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.grey[200],
            backgroundImage: (avatarUrl.isNotEmpty)
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            child: (avatarUrl.isEmpty)
                ? Icon(Icons.person, size: 30, color: secondaryTextColor)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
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
                    color: status == "Online" ? Colors.green : secondaryTextColor,
                    fontSize: 12,
                    fontWeight: status == "Online" ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.message,
              color: secondaryTextColor,
              size: 22,
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class ShimmerPlaceholder extends StatelessWidget {
  const ShimmerPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[200],
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(color: Color(0xfff50083)),
            ),
            errorWidget: (context, url, error) => const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 50,
            ),
          ),
        ),
      ),
    );
  }
}
