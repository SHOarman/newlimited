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
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

class ProfileDetailedAboutTab extends StatelessWidget {
  final ProfileModel user;
  final ScrollPhysics? physics;

  const ProfileDetailedAboutTab({
    super.key,
    required this.user,
    this.physics,
  });

  String _formatEnum(String raw, String fallback) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    return trimmed
        .split('_')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _formatDob(DateTime? dob) {
    if (dob == null) return "Not specified";
    return "${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}";
  }

  String _formatLocation(String city, String country) {
    final parts = [city.trim(), country.trim()].where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? "Not specified" : parts.join(", ");
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
    final isOwn = currentUserId == user.id;
    final isLockedForViewer = user.isProfileLocked &&
        !isOwn &&
        !user.isFriendAccepted;

    if (isLockedForViewer) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pinkAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline, size: 36, color: Colors.pinkAccent),
              ),
              const SizedBox(height: 14),
              const Text(
                "This profile is locked",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                "Only accepted friends can view full profile details.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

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
              if (isOwn)
                TextButton.icon(
                  onPressed: () async {
                    final updated = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfilePage(user: user),
                      ),
                    );
                    if (context.mounted && (updated == true || updated == null)) {
                      context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                    }
                  },
                  icon: const Icon(Icons.edit_note, color: Colors.pinkAccent, size: 20),
                  label: const Text(
                    "Edit",
                    style: TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _buildSectionHeader("Personal Details"),
          _buildInfoTile(Icons.person_outline, "Username", "@${user.username}"),
          if (user.dob != null || isOwn)
            _buildInfoTile(Icons.cake_outlined, "Date of Birth", _formatDob(user.dob)),
          _buildInfoTile(Icons.transgender, "Gender", _formatEnum(user.gender, "Not specified")),
          _buildInfoTile(
            Icons.favorite_border,
            "Relationship",
            _formatEnum(user.relationshipStatus, "Not specified"),
          ),
          if (user.familyMembers.isNotEmpty || isOwn)
            _buildInfoTile(
              Icons.family_restroom_outlined,
              "Family Members",
              user.familyMembers.isNotEmpty ? user.familyMembers : "Not specified",
            ),
          if (user.phone.isNotEmpty)
            _buildInfoTile(Icons.phone_outlined, "Phone", user.phone),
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
            _formatLocation(user.city, user.country),
          ),
          if (user.workExperience.isNotEmpty) ...[
            const Divider(height: 30),
            _buildSectionHeader("Work Experience"),
            ...user.workExperience.map((w) {
              final subtitle = [
                if (w.company.isNotEmpty) w.company,
                if (w.startDate.isNotEmpty || w.endDate.isNotEmpty)
                  "${w.startDate}${w.endDate.isNotEmpty ? ' - ${w.endDate}' : ''}",
              ].join(" • ");
              return _buildInfoTile(
                Icons.work_outline,
                w.role.isNotEmpty ? w.role : "Work",
                subtitle.isNotEmpty ? subtitle : "Not specified",
              );
            }),
          ],
          if (user.educationDetails.isNotEmpty) ...[
            const Divider(height: 30),
            _buildSectionHeader("Education"),
            ...user.educationDetails.map((e) {
              final title = e.college.isNotEmpty
                  ? e.college
                  : (e.school.isNotEmpty ? e.school : "Education");
              final subtitle = [
                if (e.college.isNotEmpty && e.school.isNotEmpty) e.school,
                if (e.startDate.isNotEmpty || e.endDate.isNotEmpty)
                  "${e.startDate}${e.endDate.isNotEmpty ? ' - ${e.endDate}' : ''}",
              ].join(" • ");
              return _buildInfoTile(
                Icons.school_outlined,
                title,
                subtitle.isNotEmpty ? subtitle : "Completed",
              );
            }),
          ],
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

    final loadedState = state as ProfileLoaded;

    if (loadedState.friendsErrorStatusCode == 403) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF50083).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: Color(0xFFF50083),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                "This profile is locked",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Only connected friends can view this connections list.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    final friends = loadedState.friends ?? [];

    if (friends.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40.0),
        child: Center(child: Text("No connections found")),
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
    final String name =
        itemData.name.isNotEmpty ? itemData.name : itemData.username;
    final String avatarUrl = itemData.avatarUrl;
    final String targetUserId =
        itemData.resolveProfileUserId(listOwnerId: user.id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: targetUserId.isEmpty
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfilePage(userId: targetUserId),
                  ),
                );
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: (avatarUrl.isNotEmpty)
                        ? CachedNetworkImageProvider(avatarUrl)
                        : null,
                    child: (avatarUrl.isEmpty)
                        ? Icon(
                            Icons.person,
                            size: 26,
                            color: secondaryTextColor,
                          )
                        : null,
                  ),
                  if (itemData.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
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
                            style: TextStyle(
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
                      itemData.username.isNotEmpty
                          ? "@${itemData.username}"
                          : (itemData.isOnline ? "Online" : "Offline"),
                      style: TextStyle(
                        color: itemData.username.isEmpty && itemData.isOnline
                            ? Colors.green
                            : secondaryTextColor,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.black26,
                size: 22,
              ),
            ],
          ),
        ),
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
