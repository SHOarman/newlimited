import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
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
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_highlights.dart';
import 'package:limlit_new/modules/social/moderation/block/ui/block_user_dialog.dart';
import 'package:limlit_new/modules/social/notifications/ui/widgets/notification_bell_button.dart';
import 'package:limlit_new/modules/social/feed/ui/feed_page.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
          // Branding Logo — click navigates to Home Feed & refreshes (Facebook Web style)
          Padding(
            padding: const EdgeInsets.only(left: 12.0, bottom: 28.0),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  FeedPage.triggerHomeRefresh(context);
                  context.go(AppRoutes.home);
                },
                child: Image.asset(
                  'assets/images/Logo.png',
                  height: 42,
                  errorBuilder: (_, __, ___) => const Text(
                    'Limlat',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.pink),
                  ),
                ),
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
              context.push(AppRoutes.profilePath(user.id));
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
    context.go(AppRoutes.webTabPath(index));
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
          const _ProfileWebSearchInput(),
          const Spacer(),
          // Top bar actions
          IconButton(
            icon: Icon(Icons.home_outlined, color: Colors.grey[600], size: 22),
            onPressed: onHomePressed,
          ),
          IconButton(
            icon: Icon(Icons.person_add_outlined, color: Colors.grey[600], size: 22),
            onPressed: () => context.push(AppRoutes.friends),
          ),
          IconButton(
            icon: Icon(Icons.chat_bubble_outline, color: Colors.grey[600], size: 22),
            onPressed: () {},
          ),
          NotificationBellButton(
            iconColor: Colors.grey[600]!,
            badgeColor: primaryColor,
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              context.push(AppRoutes.profilePath(user.id));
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

class _ProfileWebSearchInput extends StatefulWidget {
  const _ProfileWebSearchInput();

  @override
  State<_ProfileWebSearchInput> createState() => _ProfileWebSearchInputState();
}

class _ProfileWebSearchInputState extends State<_ProfileWebSearchInput> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openSearch() {
    context.push(AppRoutes.searchPath(query: _controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.only(left: 16.0, right: 6.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: "Search Limlat",
                hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: (_) => _openSearch(),
            ),
          ),
          InkWell(
            onTap: _openSearch,
            borderRadius: BorderRadius.circular(16),
            child: const Padding(
              padding: EdgeInsets.all(6.0),
              child: Icon(Icons.search, color: Colors.grey, size: 18),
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

  void _showReportDialog(
    BuildContext context,
    String reportedUserId, {
    String? reportedUserName,
  }) {
    context.push(
      AppRoutes.reportUserPath(reportedUserId),
      extra: {
        'reportedUserName': reportedUserName,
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
              if (userId.trim().isNotEmpty &&
                  currentUserId != null &&
                  currentUserId!.trim().isNotEmpty &&
                  user.id.trim().isNotEmpty &&
                  currentUserId!.trim() != user.id.trim())
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: Colors.white,
                        size: 24,
                      ),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onSelected: (val) {
                        if (val == 'report') {
                          _showReportDialog(
                            context,
                            user.id,
                            reportedUserName: user.fullName,
                          );
                        } else if (val == 'block') {
                          showBlockUserConfirmationDialog(
                            context: context,
                            targetUserId: user.id,
                            targetDisplayName: user.fullName.isNotEmpty
                                ? user.fullName
                                : (user.username.isNotEmpty
                                    ? '@${user.username}'
                                    : 'this user'),
                            currentUserId: currentUserId,
                          );
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(
                                Icons.flag_outlined,
                                size: 19,
                                color: Color(0xFF374151),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Report Profile',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'block',
                          child: Row(
                            children: [
                              Icon(
                                Icons.block_rounded,
                                size: 19,
                                color: Color(0xFFDC2626),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Block User',
                                style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
                                    context.push(AppRoutes.profileVerification);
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
                            context.push(
                              AppRoutes.profileReviews,
                              extra: user,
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
                                "${user.overallRating}/5 (${formatCompactCount(user.totalReviewCount)}) Reviews",
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Stats: views, followers, following
                      Builder(
                        builder: (context) {
                          final isOwnProfile = userId.isEmpty ||
                              (currentUserId != null &&
                                  currentUserId!.isNotEmpty &&
                                  (userId == currentUserId ||
                                      user.id == currentUserId));
                          final bool isLockedForViewer =
                              user.isProfileLocked &&
                              !isOwnProfile &&
                              user.friendshipStatus.toLowerCase() != 'accepted';

                          Future<void> onFollowStatTap(int initialIndex) async {
                            if (isLockedForViewer) {
                              final messenger = ScaffoldMessenger.of(context);
                              messenger.hideCurrentSnackBar();
                              messenger.showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: const Color(0xFF1F2937),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  content: const Row(
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'This profile is locked. Only friends can view this list.',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              return;
                            }
                            await context.push(
                              AppRoutes.followersPath(
                                user.id,
                                fullName: user.fullName,
                                username: user.username,
                                initialIndex: initialIndex,
                              ),
                            );
                            if (context.mounted) {
                              context.read<ProfileBloc>().add(
                                isOwnProfile
                                    ? FetchProfileData(forceRefresh: true)
                                    : FetchProfileDataById(
                                        user.id,
                                        forceRefresh: true,
                                      ),
                              );
                            }
                          }

                          final viewsContent = Row(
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
                                formatCompactCount(user.profileViews),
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

                          final followersStat = InkWell(
                            onTap: () => onFollowStatTap(0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${formatCompactCount(user.followerCount)} ",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.pinkAccent,
                                  ),
                                ),
                                Text(
                                  "Followers",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          );

                          final followingStat = InkWell(
                            onTap: () => onFollowStatTap(1),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${formatCompactCount(user.followingCount)} ",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.pinkAccent,
                                  ),
                                ),
                                Text(
                                  "Following",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          );

                          return Wrap(
                            spacing: 16.0,
                            runSpacing: 4.0,
                            children: [
                              if (!isOwnProfile)
                                viewsContent
                              else
                                InkWell(
                                  onTap: () {
                                    context.push(
                                      AppRoutes.profileViewersPath(
                                        user.id,
                                        userName: user.fullName,
                                      ),
                                    );
                                  },
                                  child: viewsContent,
                                ),
                              if (isLockedForViewer)
                                Tooltip(
                                  message:
                                      'This profile is locked. Only friends can view this list.',
                                  child: followersStat,
                                )
                              else
                                followersStat,
                              if (isLockedForViewer)
                                Tooltip(
                                  message:
                                      'This profile is locked. Only friends can view this list.',
                                  child: followingStat,
                                )
                              else
                                followingStat,
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "${formatCompactCount(user.friendsCount > 0 ? user.friendsCount : (state.friends?.length ?? 0))} ",
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.pinkAccent),
                                  ),
                                  Text(
                                    "Connections",
                                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      if (user.bio.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        // Bio
                        Text(
                          user.bio.trim(),
                          style: TextStyle(color: Colors.grey[700], fontSize: 14),
                        ),
                      ],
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
                            await context.push(
                              AppRoutes.editProfile,
                              extra: user,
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
                      // Settings / My Reports button (own profile)
                      if (userId.isEmpty ||
                          userId == currentUserId ||
                          user.id == currentUserId)
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: primaryColor),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: PopupMenuButton<String>(
                            tooltip: 'Profile options',
                            icon: Icon(Icons.settings, color: primaryColor),
                            onSelected: (val) {
                              if (val == 'reports') {
                                context.push(AppRoutes.reports);
                              } else if (val == 'viewers') {
                                context.push(
                                  AppRoutes.profileViewersPath(
                                    user.id,
                                    userName: user.fullName,
                                  ),
                                );
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'reports',
                                child: Row(
                                  children: [
                                    Icon(Icons.flag_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('My Reports'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'viewers',
                                child: Row(
                                  children: [
                                    Icon(Icons.visibility_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Profile Viewers'),
                                  ],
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

                  Future<void> playHighlight() async {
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
                  }

                  return _WebHighlightCircleItem(
                    title: highlight.title,
                    imageUrl: hasCover ? highlight.coverMedia : null,
                    primaryColor: primaryColor,
                    isOwnProfile: isOwnProfile,
                    onTap: playHighlight,
                    onOptionsTap: isOwnProfile
                        ? () => showHighlightOptionsModal(
                              context: context,
                              highlight: highlight,
                              onPlay: playHighlight,
                              onEdit: () => _showEditHighlightDialog(
                                context,
                                highlight,
                                isOwnProfile: isOwnProfile,
                              ),
                              onDelete: () => _confirmDeleteHighlight(
                                context,
                                highlight,
                                isOwnProfile: isOwnProfile,
                              ),
                            )
                        : null,
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshProfileAfterMutation(
    BuildContext context, {
    required bool isOwnProfile,
  }) async {
    ProfileBloc.clearCache();
    if (!context.mounted) return;
    context.read<ProfileBloc>().add(
      isOwnProfile
          ? FetchProfileData(forceRefresh: true)
          : FetchProfileDataById(userId, forceRefresh: true),
    );
  }

  void _handleHighlightNotFound(
    BuildContext context,
    String highlightId, {
    required bool isOwnProfile,
  }) {
    if (context.mounted) {
      context.read<ProfileBloc>().add(RemoveProfileHighlight(highlightId));
      _refreshProfileAfterMutation(context, isOwnProfile: isOwnProfile);
    }
    Fluttertoast.showToast(msg: 'Highlight was already deleted');
  }

  Future<void> _showEditHighlightDialog(
    BuildContext context,
    HighlightData highlight, {
    required bool isOwnProfile,
  }) async {
    await showRichEditHighlightDialog(
      context: context,
      highlight: highlight,
      onUpdated: (newTitle) async {
        if (context.mounted) {
          context.read<ProfileBloc>().add(
            UpdateProfileHighlightTitle(highlightId: highlight.id, title: newTitle),
          );
          await _refreshProfileAfterMutation(context, isOwnProfile: isOwnProfile);
        }
      },
      onNotFound: () => _handleHighlightNotFound(
        context,
        highlight.id,
        isOwnProfile: isOwnProfile,
      ),
    );
  }

  Future<void> _confirmDeleteHighlight(
    BuildContext context,
    HighlightData highlight, {
    required bool isOwnProfile,
  }) async {
    await showRichDeleteHighlightDialog(
      context: context,
      highlight: highlight,
      onDeleted: () async {
        if (context.mounted) {
          context.read<ProfileBloc>().add(RemoveProfileHighlight(highlight.id));
          await _refreshProfileAfterMutation(context, isOwnProfile: isOwnProfile);
        }
      },
      onNotFound: () => _handleHighlightNotFound(
        context,
        highlight.id,
        isOwnProfile: isOwnProfile,
      ),
    );
  }

  Widget _buildHighlightCircleItem({
    required String title,
    String? imageUrl,
    bool isAdd = false,
    required VoidCallback onTap,
  }) {
    return _WebHighlightCircleItem(
      title: title,
      imageUrl: imageUrl,
      primaryColor: primaryColor,
      isAdd: isAdd,
      onTap: onTap,
    );
  }
}

class _WebHighlightCircleItem extends StatefulWidget {
  final String title;
  final String? imageUrl;
  final Color primaryColor;
  final bool isAdd;
  final bool isOwnProfile;
  final VoidCallback onTap;
  final VoidCallback? onOptionsTap;

  const _WebHighlightCircleItem({
    required this.title,
    this.imageUrl,
    required this.primaryColor,
    this.isAdd = false,
    this.isOwnProfile = false,
    required this.onTap,
    this.onOptionsTap,
  });

  @override
  State<_WebHighlightCircleItem> createState() =>
      _WebHighlightCircleItemState();
}

class _WebHighlightCircleItemState extends State<_WebHighlightCircleItem> {
  bool _isCardHovered = false;
  bool _isBadgeHovered = false;

  @override
  Widget build(BuildContext context) {
    final showBadge =
        !widget.isAdd && widget.isOwnProfile && widget.onOptionsTap != null;

    return Padding(
      padding: const EdgeInsets.only(right: 20.0),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isCardHovered = true),
        onExit: (_) => setState(() => _isCardHovered = false),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: widget.onTap,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: widget.isAdd
                            ? null
                            : LinearGradient(
                                colors: _isCardHovered
                                    ? [
                                        widget.primaryColor,
                                        const Color(0xFFFF4FA3),
                                      ]
                                    : const [
                                        Color(0xFFFFB8D7),
                                        Color(0xFFFFD5E5),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        border: widget.isAdd
                            ? Border.all(
                                color: _isCardHovered
                                    ? widget.primaryColor
                                    : const Color(0xFFFFD5E5),
                                width: 2,
                              )
                            : null,
                        color: widget.isAdd ? const Color(0xFFFFF5F8) : null,
                      ),
                      padding: const EdgeInsets.all(2.5),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: ClipOval(
                          child: widget.isAdd
                              ? Container(
                                  color: const Color(0xFFFFF5F8),
                                  child: Icon(
                                    Icons.add_rounded,
                                    color: widget.primaryColor,
                                    size: 28,
                                  ),
                                )
                              : (widget.imageUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: widget.imageUrl!,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: const Color(0xFFF3F4F6),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Color(0xFF9CA3AF),
                                        size: 24,
                                      ),
                                    )),
                        ),
                      ),
                    ),
                  ),
                ),
                if (showBadge)
                  Positioned(
                    bottom: 0,
                    right: -2,
                    child: Tooltip(
                      message: 'Manage highlight',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => setState(() => _isBadgeHovered = true),
                        onExit: (_) => setState(() => _isBadgeHovered = false),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onOptionsTap,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _isBadgeHovered
                                  ? widget.primaryColor
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _isBadgeHovered
                                    ? Colors.white
                                    : const Color(0xFFE5E7EB),
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.10),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.more_horiz_rounded,
                              size: 14,
                              color: _isBadgeHovered
                                  ? Colors.white
                                  : const Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 78,
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: _isCardHovered ? FontWeight.w700 : FontWeight.w500,
                  color: _isCardHovered ? Colors.black : Colors.black87,
                ),
              ),
            ),
          ],
        ),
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
                  await context.push(AppRoutes.editProfile, extra: user);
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
            "${formatCompactCount(user.followingCount)} Following",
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
