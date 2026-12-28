import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/shared/widgets/app_shell_view.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/modules/social/profiles/ui/edit/edit_profile_page.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/ui/create_highlight_page.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_tabs_widgets.dart';
import 'package:limlit_new/modules/social/profiles/ui/verification/profile_verification_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_reviews_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_viewers_page.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/connections/follower/ui/follower_list_page.dart';

class ProfileWebSidebar extends StatelessWidget {
  final ProfileModel user;
  final Color primaryColor;

  const ProfileWebSidebar({
    super.key,
    required this.user,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branding Logo
          Padding(
            padding: const EdgeInsets.only(left: 12.0, bottom: 28.0),
            child: Image.asset(
              'assets/images/Logo.png',
              height: 42,
              errorBuilder: (_, __, ___) => const Text(
                'Limlat',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.pink),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                _buildSidebarItem(
                  icon: Icons.home_outlined,
                  label: "Community",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 0),
                ),
                _buildSidebarItem(
                  icon: Icons.video_library_outlined,
                  label: "Clips",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 1),
                ),
                _buildSidebarItem(
                  icon: Icons.school_outlined,
                  label: "School",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 2),
                ),
                _buildSidebarItem(
                  icon: Icons.work_outline,
                  label: "Jobs",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 3),
                ),
                _buildSidebarItem(
                  icon: Icons.assistant_outlined,
                  label: "AI Assistant",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 4),
                ),
                _buildSidebarItem(
                  icon: Icons.group_outlined,
                  label: "Groups",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 5),
                ),
                _buildSidebarItem(
                  icon: Icons.bookmark_outline,
                  label: "Saved",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 6),
                ),
                _buildSidebarItem(
                  icon: Icons.settings_outlined,
                  label: "Settings",
                  isActive: false,
                  onTap: () => _navigateToWebTab(context, 7),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFE5E7EB)),
          const SizedBox(height: 12),
          // User Card
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfilePage(userId: user.id)),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: ClipOval(
                      child: user.profilePicture.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: user.profilePicture,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(color: Colors.grey[200]),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey[300],
                                child: const Icon(Icons.person, color: Colors.white, size: 20),
                              ),
                            )
                          : Container(
                              color: Colors.grey[300],
                              child: const Icon(Icons.person, color: Colors.white, size: 20),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        const Text(
                          "View Profile",
                          style: TextStyle(color: Color(0xfff50083), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.more_horiz, color: Colors.grey, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6.0),
      child: Material(
        color: isActive ? const Color(0xFFFFF5F8) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: isActive ? primaryColor : Colors.grey[600], size: 22),
          title: Text(
            label,
            style: TextStyle(
              color: isActive ? primaryColor : Colors.black87,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
          ),
          dense: true,
          horizontalTitleGap: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void _navigateToWebTab(BuildContext context, int index) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) =>  AppShellView()),
      (route) => false,
    );
  }
}

class ProfileWebTopBar extends StatelessWidget {
  final ProfileModel user;
  final Color primaryColor;
  final VoidCallback onHomePressed;

  const ProfileWebTopBar({
    super.key,
    required this.user,
    required this.primaryColor,
    required this.onHomePressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          // Search input field with search icon on the right
          Container(
            width: 320,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: "Search Limlat",
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onSubmitted: (value) {},
                  ),
                ),
                const Icon(Icons.search, color: Colors.grey, size: 18),
              ],
            ),
          ),
          const Spacer(),
          // Top bar actions
          IconButton(
            icon: Icon(Icons.home_outlined, color: Colors.grey[600], size: 22),
            onPressed: onHomePressed,
          ),
          IconButton(
            icon: Icon(Icons.person_add_outlined, color: Colors.grey[600], size: 22),
            onPressed: () => Navigator.of(context).pushNamed('/friends'),
          ),
          IconButton(
            icon: Icon(Icons.chat_bubble_outline, color: Colors.grey[600], size: 22),
            onPressed: () {},
          ),
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: Icon(Icons.notifications_none, color: Colors.grey[600], size: 22),
                onPressed: () {},
              ),
              Container(
                margin: const EdgeInsets.only(top: 6, right: 6),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                child: const Text(
                  '4',
                  style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfilePage(userId: user.id)),
              );
            },
            child: CircleAvatar(
              radius: 16,
              backgroundImage: user.profilePicture.isNotEmpty
                  ? CachedNetworkImageProvider(user.profilePicture)
                  : null,
              child: user.profilePicture.isEmpty
                  ? const Icon(Icons.person, size: 16, color: Colors.grey)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileWebCoverAndHeader extends StatelessWidget {
  final ProfileModel user;
  final Color primaryColor;
  final String userId;
  final String? currentUserId;
  final ProfileLoaded state;

  const ProfileWebCoverAndHeader({
    super.key,
    required this.user,
    required this.primaryColor,
    required this.userId,
    required this.currentUserId,
    required this.state,
  });

  void _showReportDialog(BuildContext context, String reportedUserId) {
    final reasonController = TextEditingController();
    final descriptionController = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Report Profile',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(bottomSheetContext),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('Reason', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonController,
                    decoration: InputDecoration(
                      hintText: 'Enter reason...',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Description', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Provide more details...',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (reasonController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please provide a reason')),
                                );
                                return;
                              }
                              if (descriptionController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please provide a description')),
                                );
                                return;
                              }
                              setState(() {
                                isSubmitting = true;
                              });
                              try {
                                final repo = getIt<ProfileRepository>();
                                await repo.reportUser(
                                  reportedProfileId: reportedUserId,
                                  reason: reasonController.text.trim(),
                                  description: descriptionController.text.trim(),
                                );
                                if (bottomSheetContext.mounted) {
                                  Navigator.pop(bottomSheetContext);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Report submitted successfully')),
                                  );
                                }
                              } catch (e) {
                                if (bottomSheetContext.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Failed to submit report. Please try again.')),
                                  );
                                }
                              } finally {
                                if (bottomSheetContext.mounted) {
                                  setState(() {
                                    isSubmitting = false;
                                  });
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xfff50083),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: isSubmitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : const Text(
                              'Submit',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover photo
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () {
                  if (user.coverPhoto.isNotEmpty) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FullScreenImageViewer(
                          imageUrl: user.coverPhoto,
                          title: "Cover Photo",
                        ),
                      ),
                    );
                  }
                },
                child: MouseRegion(
                  cursor: user.coverPhoto.isNotEmpty ? SystemMouseCursors.click : SystemMouseCursors.basic,
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.grey[200],
                    child: user.coverPhoto.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: user.coverPhoto,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFE0E0E0), Color(0xFFF5F5F5)],
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              if (currentUserId != null && currentUserId != user.id)
                Positioned(
                  top: 10,
                  right: 10,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: Colors.white, size: 28),
                    onSelected: (val) {
                      if (val == 'report') {
                        _showReportDialog(context, user.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Report Profile'),
                      ),
                    ],
                  ),
                ),
              // Profile picture overlapping
              Positioned(
                bottom: -50,
                left: 30,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    onTap: () {
                      if (user.profilePicture.isNotEmpty) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FullScreenImageViewer(
                              imageUrl: user.profilePicture,
                              title: "Profile Picture",
                            ),
                          ),
                        );
                      }
                    },
                    child: MouseRegion(
                      cursor: user.profilePicture.isNotEmpty ? SystemMouseCursors.click : SystemMouseCursors.basic,
                      child: CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: user.profilePicture.isNotEmpty
                            ? CachedNetworkImageProvider(user.profilePicture)
                            : null,
                        child: user.profilePicture.isEmpty
                            ? const Icon(Icons.person, size: 60, color: Colors.grey)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 60),
          // Details section
          Padding(
            padding: const EdgeInsets.only(left: 30.0, right: 30.0, bottom: 24.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Info Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            user.fullName.isNotEmpty ? user.fullName : "Name XX",
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (user.isVerified)
                            const VerifiedBadge(size: 24)
                          else
                            FutureBuilder<dynamic>(
                              future: Future.wait([
                                getIt<AuthLocalDataSource>().isVerificationPending(),
                                getIt<AuthLocalDataSource>().getUserId(),
                              ]),
                              builder: (context, snapshot) {
                                final results = snapshot.data as List?;
                                final isPending = results?[0] as bool? ?? false;
                                final String? currentUserId = results?[1] as String?;
                                
                                final isOwnProfile = user.id == currentUserId;
                                
                                final iconPath = isPending
                                    ? 'assets/icons/iconelodgin.png'
                                    : 'assets/icons/verified-badge-svgrepo-com.svg';
                                return GestureDetector(
                                  onTap: isOwnProfile ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ProfileVerificationPage(),
                                        fullscreenDialog: true,
                                      ),
                                    );
                                  } : null,
                                  child: MouseRegion(
                                    cursor: isOwnProfile ? SystemMouseCursors.click : SystemMouseCursors.basic,
                                    child: isPending
                                        ? Image.asset(iconPath, width: 50, height: 50)
                                        : SvgPicture.asset(
                                            iconPath,
                                            width: 32,
                                            height: 32,
                                            colorFilter: const ColorFilter.mode(
                                              Colors.grey,
                                              BlendMode.srcIn,
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Stars & rating
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProfileReviewsPage(user: user),
                                fullscreenDialog: true,
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              Row(
                                children: List.generate(5, (index) {
                                  int fullStars = user.overallRating.floor();
                                  bool hasHalfStar = (user.overallRating - fullStars) >= 0.5;
                                  if (index < fullStars) {
                                    return const Icon(Icons.star, color: Colors.amber, size: 16);
                                  } else if (index == fullStars && hasHalfStar) {
                                    return const Icon(Icons.star_half, color: Colors.amber, size: 16);
                                  } else {
                                    return const Icon(Icons.star_border, color: Colors.grey, size: 16);
                                  }
                                }),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "${user.overallRating}/5 (${user.totalReviewCount}) Reviews",
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Stats: views, followers, following
                      Wrap(
                        spacing: 16.0,
                        runSpacing: 4.0,
                        children: [
                          Builder(
                            builder: (context) {
                              final isOwnProfile = userId.isEmpty ||
                                  (currentUserId != null &&
                                      currentUserId!.isNotEmpty &&
                                      (userId == currentUserId ||
                                          user.id == currentUserId));
                              final content = Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "Profile Views: ",
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    "${user.profileViews}",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isOwnProfile
                                          ? Colors.pinkAccent
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
                              );
                              if (!isOwnProfile) return content;
                              return InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProfileViewersPage(
                                        profileId: user.id,
                                        userName: user.fullName,
                                      ),
                                    ),
                                  );
                                },
                                child: content,
                              );
                            },
                          ),
                          InkWell(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FollowerListPage(
                                    userId: user.id,
                                    fullName: user.fullName,
                                    username: user.username,
                                    initialIndex: 0,
                                  ),
                                ),
                              );
                              if (context.mounted) {
                                final isOwn = userId.isEmpty ||
                                    userId == currentUserId ||
                                    user.id == currentUserId;
                                context.read<ProfileBloc>().add(
                                      isOwn
                                          ? FetchProfileData(forceRefresh: true)
                                          : FetchProfileDataById(
                                              user.id,
                                              forceRefresh: true,
                                            ),
                                    );
                              }
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${user.followerCount} ",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.pinkAccent),
                                ),
                                Text(
                                  "Followers",
                                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FollowerListPage(
                                    userId: user.id,
                                    fullName: user.fullName,
                                    username: user.username,
                                    initialIndex: 1,
                                  ),
                                ),
                              );
                              if (context.mounted) {
                                final isOwn = userId.isEmpty ||
                                    userId == currentUserId ||
                                    user.id == currentUserId;
                                context.read<ProfileBloc>().add(
                                      isOwn
                                          ? FetchProfileData(forceRefresh: true)
                                          : FetchProfileDataById(
                                              user.id,
                                              forceRefresh: true,
                                            ),
                                    );
                              }
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${user.followingCount} ",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.pinkAccent),
                                ),
                                Text(
                                  "Following",
                                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "${user.friendsCount > 0 ? user.friendsCount : (state.friends?.length ?? 0)} ",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.pinkAccent),
                              ),
                              Text(
                                "Connections",
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Bio
                      Text(
                        user.bio.isNotEmpty ? user.bio : "Bio xx yy zz",
                        style: TextStyle(color: Colors.grey[700], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                // Action Buttons on Right
                const SizedBox(width: 16),
                // Action Buttons on Right
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (userId.isEmpty || userId == currentUserId || user.id == currentUserId) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            elevation: 0,
                          ),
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
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text("Edit Profile", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryColor,
                            side: BorderSide(color: primaryColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onPressed: () {},
                          icon: const Icon(Icons.share, size: 16),
                          label: const Text("Share Profile", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ] else ...(() {
                          final List<Widget> btns = [];

                          Widget primaryBtn(String text, IconData icon, VoidCallback onTap) {
                            return ElevatedButton.icon(
                              onPressed: onTap,
                              icon: Icon(icon, size: 16),
                              label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                elevation: 0,
                              ),
                            );
                          }

                          Widget secondaryBtn(String text, IconData icon, VoidCallback onTap) {
                            return ElevatedButton.icon(
                              onPressed: onTap,
                              icon: Icon(icon, size: 16),
                              label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF0F2F5),
                                foregroundColor: Colors.black87,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                elevation: 0,
                              ),
                            );
                          }

                          Widget outlinedPinkBtn(String text, IconData icon, VoidCallback onTap) {
                            return OutlinedButton.icon(
                              onPressed: onTap,
                              icon: Icon(icon, size: 16),
                              label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: primaryColor,
                                backgroundColor: const Color(0xFFFFF0F6),
                                side: BorderSide(color: primaryColor.withValues(alpha: 0.45)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                            );
                          }

                          if (user.isFriendAccepted) {
                            btns.add(outlinedPinkBtn('Connected', Icons.how_to_reg_rounded, () {
                              final bloc = context.read<ProfileBloc>();
                              showDialog(
                                context: context,
                                builder: (dialogCtx) => AlertDialog(
                                  title: Text('Disconnect from ${user.fullName}?'),
                                  content: const Text('Remove this user from your connections?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(dialogCtx),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(dialogCtx);
                                        bloc.add(CancelFriendRequest(
                                          targetUserId: user.id,
                                          requestId: user.effectiveFriendRequestTargetId,
                                          isUnfriend: true,
                                        ));
                                      },
                                      child: const Text('Unfriend', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                            }));
                          } else if (user.isFriendRequestReceived) {
                            btns.add(primaryBtn('Accept', Icons.check_rounded, () {
                              context.read<ProfileBloc>().add(AcceptFriendRequestOnProfile(
                                targetUserId: user.id,
                                requestId: user.effectiveFriendRequestTargetId,
                              ));
                            }));
                            btns.add(secondaryBtn('Decline', Icons.close_rounded, () {
                              context.read<ProfileBloc>().add(RejectFriendRequestOnProfile(
                                targetUserId: user.id,
                                requestId: user.effectiveFriendRequestTargetId,
                              ));
                            }));
                          } else if (user.isFriendRequestSent) {
                            btns.add(secondaryBtn('Cancel Request', Icons.person_remove_alt_1_outlined, () {
                              context.read<ProfileBloc>().add(CancelFriendRequest(
                                targetUserId: user.id,
                                requestId: user.effectiveFriendRequestTargetId,
                              ));
                            }));
                          } else {
                            btns.add(primaryBtn('Connect', Icons.person_add_alt_1_rounded, () {
                              context.read<ProfileBloc>().add(AddFriendRequest(targetUserId: user.id));
                            }));
                          }

                          // Follow / Follow Back / Following button
                          if (user.isFollowing) {
                            btns.add(secondaryBtn('Following', Icons.check_rounded, () {
                              context.read<ProfileBloc>().add(ToggleFollowUser(
                                targetUserId: user.id,
                                isFollowing: true,
                              ));
                            }));
                          } else {
                            btns.add(outlinedPinkBtn(
                              user.isFollowedBy ? 'Follow Back' : 'Follow',
                              Icons.add_rounded,
                              () {
                                context.read<ProfileBloc>().add(ToggleFollowUser(
                                  targetUserId: user.id,
                                  isFollowing: false,
                                ));
                              },
                            ));
                          }

                          return btns;
                        })(),
                      // Stats / Analytics button
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: primaryColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: IconButton(
                          icon: Icon(Icons.bar_chart, color: primaryColor),
                          onPressed: () {},
                        ),
                      ),
                      // Settings button
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: primaryColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: IconButton(
                          icon: Icon(Icons.settings, color: primaryColor),
                          onPressed: () {},
                        ),
                      ),
                    ],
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

class ProfileWebHighlights extends StatelessWidget {
  final String userId;
  final String? currentUserId;
  final ProfileState state;
  final ProfileModel user;
  final Color primaryColor;

  const ProfileWebHighlights({
    super.key,
    required this.userId,
    required this.currentUserId,
    required this.state,
    required this.user,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    if (state is! ProfileLoaded) {
      return const SizedBox.shrink();
    }
    final loadedState = state as ProfileLoaded;

    final isOwnProfile = userId.isEmpty || userId == currentUserId || loadedState.user.id == currentUserId;
    final List<HighlightData> highlights = loadedState.highlights ?? [];

    if (!isOwnProfile && highlights.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Highlights",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (isOwnProfile)
                  _buildHighlightCircleItem(
                    title: "New Highlight",
                    isAdd: true,
                    onTap: () async {
                      final created = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => BlocProvider(
                            create: (context) => HighlightBloc(getIt()),
                            child: CreateHighlightPage(
                              availableStories: (loadedState.userStories ?? [])
                                  .whereType<StoryModel>()
                                  .toList(),
                            ),
                          ),
                        ),
                      );

                      if (created == true && context.mounted) {
                        ProfileBloc.clearCache();
                        final currentUserIdLocal = await getIt<AuthLocalDataSource>().getUserId();
                        if (context.mounted) {
                          final isOwn = userId.isEmpty || userId == currentUserIdLocal;
                          if (isOwn) {
                            context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                          } else {
                            context.read<ProfileBloc>().add(FetchProfileDataById(userId, forceRefresh: true));
                          }
                        }
                      }
                    },
                  ),
                ...highlights.map((highlight) {
                  final hasCover = highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
                  return _buildHighlightCircleItem(
                    title: highlight.title,
                    imageUrl: hasCover ? highlight.coverMedia : null,
                    onTap: () async {
                      try {
                        Fluttertoast.showToast(msg: "Loading highlight...");
                        final details = await getIt<HighlightRepository>().fetchHighlightDetails(highlight.id);
                        if (details.stories.isEmpty) {
                          Fluttertoast.showToast(msg: "This highlight is empty");
                          return;
                        }
                        
                        final List<StoryModel> storiesToPlay = details.stories.map((s) {
                          return StoryModel(
                            id: s.id,
                            type: s.type,
                            mediaUrl: s.media,
                            thumbnailUrl: s.thumbnail,
                            textMetadata: '',
                            isViewed: true,
                            allowComments: true,
                            allowReactions: true,
                            hasReacted: false,
                            totalComments: 0,
                            totalReactions: 0,
                            totalViews: 0,
                            videoDuration: 5,
                            createdAt: s.createdAt,
                            expiredAt: s.createdAt.add(const Duration(hours: 24)),
                          );
                        }).toList();
                        
                        if (context.mounted) {
                          final group = UserStoryGroup(
                            user: StoryUser(
                              id: user.id,
                              username: user.username,
                              fullName: user.fullName,
                              avatarUrl: user.profilePicture,
                              isVerified: user.isVerified,
                            ),
                            latestStory: Story(
                              id: storiesToPlay.first.id,
                              isViewed: storiesToPlay.first.isViewed,
                              thumbnailUrl: storiesToPlay.first.thumbnailUrl,
                              type: storiesToPlay.first.type,
                            ),
                          );
                          
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StoryPlayerPage(
                                stories: storiesToPlay,
                                group: group,
                                isHighlight: true,
                              ),
                            ),
                          );
                        }
                      } on ApiException catch (e) {
                        if (!context.mounted) return;
                        if (e.statusCode == 404) {
                          ProfileBloc.clearCache();
                          context.read<ProfileBloc>().add(RemoveProfileHighlight(highlight.id));
                          context.read<ProfileBloc>().add(
                            isOwnProfile
                                ? FetchProfileData(forceRefresh: true)
                                : FetchProfileDataById(userId, forceRefresh: true),
                          );
                          Fluttertoast.showToast(msg: "Highlight was already deleted");
                        } else if (e.statusCode == 403) {
                          Fluttertoast.showToast(msg: "You do not have permission to view this highlight");
                        } else {
                          Fluttertoast.showToast(msg: e.message);
                        }
                      } catch (e) {
                        Fluttertoast.showToast(msg: "Error opening highlight");
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightCircleItem({
    required String title,
    String? imageUrl,
    bool isAdd = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 20.0),
      child: Column(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFD5E5), width: 2),
                color: const Color(0xFFFFF5F8),
              ),
              padding: const EdgeInsets.all(3),
              child: ClipOval(
                child: isAdd
                    ? Icon(Icons.add, color: primaryColor, size: 28)
                    : (imageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                          )
                        : Container(color: Colors.grey[350])),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}

class ProfileWebAboutCard extends StatelessWidget {
  final ProfileModel user;
  final Color primaryColor;

  const ProfileWebAboutCard({
    super.key,
    required this.user,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    String location = (user.city.isNotEmpty && user.country.isNotEmpty)
        ? "${user.city}, ${user.country}"
        : "";
    String birthday = user.dob != null
        ? DateFormat('MMMM d, y').format(user.dob!)
        : "";
    String website = user.email.isNotEmpty ? "mailto:${user.email}" : "";
    String occupation = user.role == 'admin' ? "System Administrator" : "";

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "About",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          _buildAboutDetailItem(Icons.location_on_outlined, location),
          _buildAboutDetailItem(Icons.calendar_today_outlined, birthday),
          _buildAboutDetailItem(Icons.link, website, isLink: true),
          _buildAboutDetailItem(Icons.work_outline, occupation),
          if (getIt<AuthLocalDataSource>().getUserIdSync() == user.id)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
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
                child: const Text("Edit About", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAboutDetailItem(IconData icon, String text, {bool isLink = false}) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: isLink ? primaryColor : Colors.black87,
                fontWeight: isLink ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileWebConnectionsCard extends StatelessWidget {
  final ProfileLoaded state;
  final Color primaryColor;
  final VoidCallback onViewAll;

  const ProfileWebConnectionsCard({
    super.key,
    required this.state,
    required this.primaryColor,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final friends = state.friends ?? [];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Connections",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  "View All",
                  style: TextStyle(color: primaryColor, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            "${user.followingCount} Following",
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
          const SizedBox(height: 16),
          // Overlapping avatars
          Row(
            children: [
              ...List.generate(
                friends.length > 5 ? 5 : friends.length,
                (index) {
                  final friend = friends[index];
                  final avatarUrl = friend?.avatarUrl ?? '';
                  return Align(
                    widthFactor: 0.7,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: avatarUrl.isNotEmpty ? CachedNetworkImageProvider(avatarUrl) : null,
                        child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 16, color: Colors.grey) : null,
                      ),
                    ),
                  );
                },
              ),
              if (friends.length > 5) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFD5E5)),
                  ),
                  child: Text(
                    "+${friends.length - 5}",
                    style: TextStyle(color: primaryColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
