import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_details_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_reaction_button.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_web_widgets.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_tabs_widgets.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_header.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_actions.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_highlights.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_reviews_page.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/profiles/ui/edit/edit_profile_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_album_tab.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_widgets/profile_photo_viewer_page.dart';
import 'package:limlit_new/modules/social/groups/data/group_posts_storage.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_state.dart';

import 'package:limlit_new/shared/widgets/verified_badge.dart';
import '../../../../shared/widgets/app_shell_view.dart';

class ProfilePage extends StatelessWidget {
  final String userId;
  final String? focusPostId;
  final PostModel? focusPost;
  const ProfilePage({
    super.key,
    this.userId = "",
    this.focusPostId,
    this.focusPost,
  });

  static const Color primaryColor = Color(0xfff50083);
  static const Color pageBackgroundColor = Color(0xFFFAFAFA);
  static const Color headerBackgroundColor = Color(0xFFE0E0E0);
  static const Color primaryTextColor = Colors.black87;
  static const Color secondaryTextColor = Colors.black54;
  static const Color iconColor = Colors.black54;
  static const Color verifiedBadgeColor = Colors.blue;

  String? get _currentUserId => getIt<AuthLocalDataSource>().getUserIdSync();

  bool _isLockedForViewer(ProfileModel user) {
    final currentId = _currentUserId;
    final isOwn = userId.isEmpty ||
        (currentId != null && currentId.isNotEmpty && currentId == user.id);
    if (isOwn || !user.isProfileLocked) return false;
    final status = user.friendshipStatus.toUpperCase();
    return status != 'ACCEPTED' && status != 'FRIENDS';
  }

  Widget _buildLockedProfileCard(ProfileModel user) {
    final displayName = user.fullName.isNotEmpty
        ? user.fullName
        : (user.username.isNotEmpty ? user.username : 'This user');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "$displayName locked their profile",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Only friends can see what they share on their profile, including posts, photos, stories, and highlights.",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _fetchInitialData(ProfileBloc bloc) {
    final currentUserId = _currentUserId;
    final isOwn = userId.isEmpty ||
        (currentUserId != null && currentUserId.isNotEmpty && userId == currentUserId);
    if (isOwn) {
      bloc.add(FetchProfileData());
    } else {
      bloc.add(FetchProfileDataById(userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 8,
      child: BlocProvider(
        create: (context) {
          final bloc = ProfileBloc(getIt());
          _fetchInitialData(bloc);
          return bloc;
        },
        child: Scaffold(
          backgroundColor: pageBackgroundColor,
          body: BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state is ProfileLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: primaryColor),
                );
              }
              if (state is ProfileError) {
                return Center(child: Text(state.message));
              }
              if (state is ProfileLoaded) {
                if (MediaQuery.of(context).size.width > 900) {
                  return _buildWebBody(context, state);
                }
                return _buildBody(context, state);
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWebBody(BuildContext context, ProfileLoaded state) {
    final user = state.user;
    final isLocked = _isLockedForViewer(user);
    return Scaffold(
      backgroundColor: Colors.white,
      body: _WebShellWithLoggedInUser(
        viewedUser: user,
        child: Container(
          color: const Color(0xFFFAFAFA),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: isLocked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProfileWebCoverAndHeader(
                          user: user,
                          primaryColor: primaryColor,
                          userId: userId,
                          currentUserId: _currentUserId,
                          state: state,
                        ),
                        const SizedBox(height: 20),
                        _buildLockedProfileCard(user),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ProfileWebCoverAndHeader(
                                user: user,
                                primaryColor: primaryColor,
                                userId: userId,
                                currentUserId: _currentUserId,
                                state: state,
                              ),
                              const SizedBox(height: 20),
                              ProfileWebHighlights(
                                userId: userId,
                                currentUserId: _currentUserId,
                                state: state,
                                user: user,
                                primaryColor: primaryColor,
                              ),
                              const SizedBox(height: 20),
                              _buildWebTabBar(context),
                              const SizedBox(height: 20),
                              AnimatedBuilder(
                                animation: DefaultTabController.of(context),
                                builder: (context, _) {
                                  return _buildWebSelectedTabContent(context, state);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 320,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ProfileWebAboutCard(user: user, primaryColor: primaryColor),
                              const SizedBox(height: 20),
                              ProfileWebConnectionsCard(
                                state: state,
                                primaryColor: primaryColor,
                                onViewAll: () {
                                  DefaultTabController.of(context).animateTo(6);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWebTabBar(BuildContext context) {
    final List<Map<String, dynamic>> tabs = [
      {'title': 'Post', 'icon': Icons.timeline},
      {'title': 'About', 'icon': Icons.person_outline},
      {'title': 'Photo', 'icon': Icons.image_outlined},
      {'title': 'Clip', 'icon': Icons.videocam_outlined},
      {'title': 'Album', 'icon': Icons.photo_album_outlined},
      {'title': 'Saved', 'icon': Icons.bookmark_border},
      {'title': 'Connections', 'icon': Icons.people_outline},
      {'title': 'Job', 'icon': Icons.work_outline},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: TabBar(
        isScrollable: true,
        onTap: (index) => context.read<ProfileBloc>().add(ChangeTab(index)),
        labelColor: primaryColor,
        unselectedLabelColor: Colors.grey[600],
        indicatorColor: primaryColor,
        indicatorWeight: 3.0,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 8),
        tabs: tabs.map((tab) {
          return Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab['icon'], size: 18),
                const SizedBox(width: 8),
                Text(tab['title'], style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWebSelectedTabContent(BuildContext context, ProfileLoaded state) {
    final user = state.user;
    final tabIndex = DefaultTabController.of(context).index;

    Widget child;
    switch (tabIndex) {
      case 0:
        child = _buildActivityTab(user, state, shrinkWrap: true);
        break;
      case 1:
        child = ProfileDetailedAboutTab(user: user, physics: const NeverScrollableScrollPhysics());
        break;
      case 2:
        child = _buildMediaGridTab(state, "image", shrinkWrap: true);
        break;
      case 3:
        child = _buildMediaGridTab(state, "video", shrinkWrap: true);
        break;
      case 4:
        child = _buildAlbumTab(user);
        break;
      case 5:
        child = _buildSavedTab(user, shrinkWrap: true);
        break;
      case 6:
        child = ProfileFriendsTab(user: user, state: state, physics: const NeverScrollableScrollPhysics(), shrinkWrap: true);
        break;
      case 7:
        child = _buildJobsTab(context, user);
        break;
      default:
        child = _buildActivityTab(user, state, shrinkWrap: true);
    }

    return Container(
      key: ValueKey<int>(tabIndex),
      child: child,
    );
  }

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

  Widget _buildBody(BuildContext context, ProfileLoaded state) {
    final user = state.user;
    final isLocked = _isLockedForViewer(user);
    const double avatarRadius = 60.0;

    final Widget coverAndAvatar = Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () {
            if (!isLocked && user.coverPhoto.isNotEmpty) {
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
          child: Container(
            height: 170.0,
            color: Colors.grey[300],
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (user.coverPhoto.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: user.coverPhoto,
                    memCacheWidth: 800,
                    fadeInDuration: const Duration(milliseconds: 100),
                    fadeOutDuration: const Duration(milliseconds: 100),
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    errorWidget: (context, url, error) => const Center(
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black.withValues(alpha: 0.4), Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 10,
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: 25,
            ),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        if (_currentUserId != user.id)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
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
        Positioned(
          top: 100,
          left: 24,
          child: GestureDetector(
            onTap: () {
              if (!isLocked && user.profilePicture.isNotEmpty) {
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
            child: CircleAvatar(
              radius: avatarRadius,
              backgroundColor: Colors.white,
              child: ClipOval(
                child: SizedBox(
                  width: (avatarRadius - 3) * 2,
                  height: (avatarRadius - 3) * 2,
                  child: user.profilePicture.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: user.profilePicture,
                          memCacheWidth: 300,
                          fadeInDuration: const Duration(milliseconds: 100),
                          fadeOutDuration: const Duration(milliseconds: 100),
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(color: primaryColor),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.person, color: Colors.white, size: 40),
                          ),
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.person, color: Colors.white, size: 40),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (isLocked) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            coverAndAvatar,
            const SizedBox(height: 55),
            ProfileHeader(user: user, state: state),
            ProfileActions(userId: userId, currentUserId: _currentUserId, state: state),
            if (user.latestReview != null)
              _buildReviewPreview(context, user),
            const SizedBox(height: 8),
            _buildLockedProfileCard(user),
          ],
        ),
      );
    }

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(child: coverAndAvatar),
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 55),
                ProfileHeader(user: user, state: state),
                ProfileActions(userId: userId, currentUserId: _currentUserId, state: state),
                const SizedBox(height: 5),
                ProfileHighlights(userId: userId, currentUserId: _currentUserId, state: state, user: user),
                if (user.latestReview != null)
                  _buildReviewPreview(context, user),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverAppBarDelegate(
              child: _buildTabBar(context),
            ),
          ),
        ];
      },
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: TabBarView(
          children: [
            _buildActivityTab(user, state),
            ProfileDetailedAboutTab(user: user),
            _buildMediaGridTab(state, "image"),
            _buildMediaGridTab(state, "video"),
            _buildAlbumTab(user),
            _buildSavedTab(user),
            ProfileFriendsTab(user: user, state: state),
            _buildJobsTab(context, user),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final List<Map<String, dynamic>> tabs = [
      {'title': 'Post', 'icon': Icons.timeline},
      {'title': 'About', 'icon': Icons.person_outline},
      {'title': 'Photo', 'icon': Icons.image_outlined},
      {'title': 'Clip', 'icon': Icons.videocam_outlined},
      {'title': 'Album', 'icon': Icons.photo_album_outlined},
      {'title': 'Saved', 'icon': Icons.bookmark_border},
      {'title': 'Connections', 'icon': Icons.people_outline},
      {'title': 'Job', 'icon': Icons.work_outline},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey[200]!, width: 1.0),
        ),
      ),
      child: TabBar(
        isScrollable: true,
        onTap: (index) => context.read<ProfileBloc>().add(ChangeTab(index)),
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.only(left: 25.0),
        labelColor: primaryColor,
        unselectedLabelColor: secondaryTextColor,
        indicatorColor: primaryColor,
        indicatorWeight: 2.0,
        labelPadding: const EdgeInsets.symmetric(horizontal: 16),
        tabs: tabs.map((tab) {
          return Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab['icon'], size: 18),
                const SizedBox(width: 6),
                Text(tab['title']),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSavedTab(ProfileModel user, {bool shrinkWrap = false}) {
    return _ProfileSavedTab(
      user: user,
      loadSavedStories: _loadSavedStories,
      shrinkWrap: shrinkWrap,
    );
  }

  Future<List<Map<String, dynamic>>> _loadSavedStories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> list = prefs.getStringList('saved_stories') ?? [];
      return list.map((item) => jsonDecode(item) as Map<String, dynamic>).toList();
    } catch (e) {
      print("Error loading saved stories: $e");
      return [];
    }
  }

  Widget _buildPostsStatusView({
    required String message,
    int? statusCode,
    void Function(BuildContext context)? onRetry,
  }) {
    final bool isLocked = statusCode == 403;
    final bool isNotFound = statusCode == 404;
    final bool isInvalid = statusCode == 400;

    final IconData icon = isLocked
        ? Icons.lock_outline_rounded
        : isNotFound
            ? Icons.person_off_outlined
            : Icons.error_outline_rounded;

    final String title = isLocked
        ? 'This profile is locked'
        : isNotFound
            ? 'User not found'
            : isInvalid
                ? 'Invalid user ID'
                : message;

    final String subtitle = isLocked
        ? "Only accepted friends can view this user's posts."
        : isNotFound
            ? 'This account could not be found or is no longer available.'
            : isInvalid
                ? 'Unable to load posts for this user identifier.'
                : 'Please try again in a moment.';

    final Color accentColor = isLocked
        ? primaryColor
        : isInvalid
            ? const Color(0xFFD97706)
            : Colors.grey[700]!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Center(
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF0F1F5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: accentColor),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.grey[600],
                ),
              ),
              if (onRetry != null && !isLocked && !isNotFound && !isInvalid) ...[
                const SizedBox(height: 16),
                Builder(
                  builder: (btnContext) => ElevatedButton(
                    onPressed: () => onRetry(btnContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaGridTab(
    ProfileState state,
    String type, {
    bool shrinkWrap = false,
  }) {
    if (state is! ProfileLoaded) return const SizedBox.shrink();

    if (state.isMediaLoading) {
      return const Padding(
        padding: EdgeInsets.all(50.0),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xfff50083)),
        ),
      );
    }

    if (state.mediaError != null) {
      return _buildPostsStatusView(
        message: state.mediaError!,
        statusCode: state.mediaErrorStatusCode,
        onRetry: (ctx) {
          ctx.read<ProfileBloc>().add(
            FetchTabMedia(userId: state.user.id, tabType: type),
          );
        },
      );
    }

    if (state.postsError != null &&
        (state.postsErrorStatusCode == 400 ||
            state.postsErrorStatusCode == 403 ||
            state.postsErrorStatusCode == 404)) {
      return _buildPostsStatusView(
        message: state.postsError!,
        statusCode: state.postsErrorStatusCode,
      );
    }

    if (type == "image") {
      // Trigger GET /api/users/{userId}/photos automatically when user swipes OR taps onto Photo tab
      if (state.userPhotos == null &&
          !state.isMediaLoading &&
          state.mediaError == null &&
          state.user.id.isNotEmpty) {
        return _AutoFetchMediaTrigger(
          onTrigger: (ctx) => ctx.read<ProfileBloc>().add(
            FetchTabMedia(userId: state.user.id, tabType: "image"),
          ),
          child: const Padding(
            padding: EdgeInsets.all(50.0),
            child: Center(
              child: CircularProgressIndicator(color: primaryColor),
            ),
          ),
        );
      }

      final List<PostModel> fallbackImagePosts =
          (state.userImages ?? state.userPosts?.whereType<PostModel>().toList() ?? const <PostModel>[])
              .where((post) =>
                  post.audienceType.toLowerCase() != 'group' &&
                  !GroupPostsStorage.isGroupPostSync(post.id) &&
                  post.media.isNotEmpty)
              .toList();

      final List<ProfilePhotoItem> photoItems = state.userPhotos ??
          ProfilePhotoItem.flattenFromPosts(fallbackImagePosts);

      if (photoItems.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF0F6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: primaryColor,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "No photos yet",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(2.5),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2.5,
          mainAxisSpacing: 2.5,
        ),
        itemCount: photoItems.length,
        itemBuilder: (context, index) {
          final item = photoItems[index];
          final thumbUrl = item.displayThumbUrl;
          final isAlbum = item.source.toLowerCase() == 'album';

          return RepaintBoundary(
            child: GestureDetector(
              onTap: () {
                ProfileBloc? profileBloc;
                try {
                  profileBloc = context.read<ProfileBloc>();
                } catch (_) {}
                Navigator.of(context).push(
                  PageRouteBuilder(
                    opaque: true,
                    transitionDuration: const Duration(milliseconds: 220),
                    reverseTransitionDuration: const Duration(milliseconds: 180),
                    pageBuilder: (_, __, ___) => ProfilePhotoViewerPage(
                      photos: photoItems,
                      initialIndex: index,
                      owner: state.user,
                      profileBloc: profileBloc,
                    ),
                    transitionsBuilder: (_, anim, __, child) =>
                        FadeTransition(opacity: anim, child: child),
                  ),
                );
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'profile_photo_${item.id}_$index',
                    child: CachedNetworkImage(
                      imageUrl: thumbUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 420,
                      placeholder: (_, __) => Container(color: const Color(0xFFF1F2F6)),
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFFF1F2F6),
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.grey,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  if (isAlbum)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.photo_album_outlined,
                          color: Colors.white,
                          size: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    }

    // Clip (Video) Tab — trigger GET /users/{id}/posts?tab=video when swiping OR tapping onto Clip tab
    if (state.userVideos == null &&
        !state.isMediaLoading &&
        state.mediaError == null &&
        state.user.id.isNotEmpty) {
      return _AutoFetchMediaTrigger(
        onTrigger: (ctx) => ctx.read<ProfileBloc>().add(
          FetchTabMedia(userId: state.user.id, tabType: "video"),
        ),
        child: const Padding(
          padding: EdgeInsets.all(50.0),
          child: Center(
            child: CircularProgressIndicator(color: primaryColor),
          ),
        ),
      );
    }

    // Clip (Video) Tab — flatten all videos across video and mixed posts
    final List<PostModel> videoSourcePosts =
        (state.userVideos ?? state.userPosts?.whereType<PostModel>().toList() ?? const <PostModel>[])
            .where((post) =>
                post.audienceType.toLowerCase() != 'group' &&
                !GroupPostsStorage.isGroupPostSync(post.id) &&
                post.media.isNotEmpty)
            .toList();

    final List<({PostModel post, String? thumbUrl})> videoEntries = [];
    for (final post in videoSourcePosts) {
      final matchingVideos =
          post.media.where(ProfilePhotoItem.isVideoMedia).toList();
      if (matchingVideos.isNotEmpty) {
        for (final media in matchingVideos) {
          final rawThumb = media.thumbnailUrl;
          final validThumb = (rawThumb != null &&
                  rawThumb.isNotEmpty &&
                  !rawThumb.toLowerCase().endsWith('.mp4'))
              ? rawThumb
              : null;
          videoEntries.add((post: post, thumbUrl: validThumb));
        }
      } else if (post.type.toLowerCase() == 'video') {
        final rawThumb = post.media.firstOrNull?.thumbnailUrl;
        final validThumb = (rawThumb != null &&
                rawThumb.isNotEmpty &&
                !rawThumb.toLowerCase().endsWith('.mp4'))
            ? rawThumb
            : null;
        videoEntries.add((post: post, thumbUrl: validThumb));
      }
    }

    if (videoEntries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0F6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.videocam_outlined,
                  color: primaryColor,
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "No clips yet",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(2.5),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2.5,
        mainAxisSpacing: 2.5,
      ),
      itemCount: videoEntries.length,
      itemBuilder: (context, index) {
        final entry = videoEntries[index];
        final displayUrl = entry.thumbUrl;

        return RepaintBoundary(
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PostDetailsPage(post: entry.post),
                ),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (displayUrl != null && displayUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: displayUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 420,
                    placeholder: (_, __) => Container(color: Colors.black87),
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.black87,
                      child: const Icon(Icons.videocam, color: Colors.white70),
                    ),
                  )
                else
                  Container(
                    color: const Color(0xFF18181B),
                    child: const Icon(
                      Icons.play_circle_outline_rounded,
                      color: Colors.white70,
                      size: 34,
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActivityTab(
    ProfileModel user,
    ProfileState state, {
    bool shrinkWrap = false,
  }) {
    if (state is! ProfileLoaded) {
      return const Padding(
        padding: EdgeInsets.all(40.0),
        child: Center(child: Text("No posts yet")),
      );
    }

    if (state.postsError != null &&
        (state.userPosts == null || state.userPosts!.isEmpty)) {
      return _buildPostsStatusView(
        message: state.postsError!,
        statusCode: state.postsErrorStatusCode,
        onRetry: (ctx) {
          if (user.id.isNotEmpty && user.id != _currentUserId) {
            ctx.read<ProfileBloc>().add(
              FetchProfileDataById(user.id, forceRefresh: true),
            );
          } else {
            ctx.read<ProfileBloc>().add(
              FetchProfileData(forceRefresh: true),
            );
          }
        },
      );
    }

    final List<PostModel> validPosts = (state.userPosts ?? const <PostModel?>[])
        .whereType<PostModel>()
        .where((p) =>
            (p.user?.id == user.id || p.userId == user.id) &&
            p.audienceType.toLowerCase() != 'group' &&
            !GroupPostsStorage.isGroupPostSync(p.id))
        .toList();

    final targetFocusId = focusPostId?.trim() ?? '';
    if (targetFocusId.isNotEmpty &&
        focusPost != null &&
        !validPosts.any((p) => p.id == targetFocusId)) {
      final hydratedPost = (focusPost!.user == null ||
              focusPost!.user!.id.isEmpty)
          ? focusPost!.copyWith(
              userId: user.id,
              user: UserModel(
                id: user.id,
                username: user.username,
                fullName: user.fullName,
                profilePicture: user.profilePicture,
                isVerified: user.isVerified,
              ),
            )
          : focusPost!;
      validPosts.insert(0, hydratedPost);
    }

    if (validPosts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40.0),
        child: Center(child: Text("No posts yet")),
      );
    }

    if (targetFocusId.isNotEmpty) {
      return _FocusedProfilePostsList(
        posts: validPosts,
        focusPostId: targetFocusId,
        shrinkWrap: shrinkWrap,
        itemBuilder: (ctx, post) => _buildEnhancedFeedCard(
          ctx,
          post,
          primaryColor,
          profileOwner: user,
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 5, bottom: 20),
      itemCount: validPosts.length,
      itemBuilder: (context, index) {
        return RepaintBoundary(
          child: _buildEnhancedFeedCard(
            context,
            validPosts[index],
            primaryColor,
            profileOwner: user,
          ),
        );
      },
    );
  }

  Widget _buildEnhancedFeedCard(
    BuildContext context,
    PostModel post,
    Color color, {
    ProfileModel? profileOwner,
  }) {
    final user = post.user ?? UserModel(
      id: post.userId,
      username: '',
      fullName: '',
    );
    final bool isAuthorVerified = user.isVerified ||
        (profileOwner != null &&
            profileOwner.isVerified &&
            (user.id == profileOwner.id || post.userId == profileOwner.id));
    final List hashtags = post.hashtags;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ProfilePage(userId: user.id),
                  ),
                );
              },
              leading: CircleAvatar(
                backgroundImage: user.profilePicture.isNotEmpty
                    ? CachedNetworkImageProvider(user.profilePicture, maxWidth: 160)
                    : null,
                child: user.profilePicture.isEmpty
                    ? const Icon(Icons.person, size: 30, color: Colors.grey)
                    : null,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: user.fullName.isNotEmpty
                                ? user.fullName
                                : (profileOwner?.fullName ?? ''),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          if (post.type == 'share' || post.sharedPost != null)
                            TextSpan(
                              text: ' shared a post',
                              style: TextStyle(
                                fontWeight: FontWeight.normal,
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isAuthorVerified) ...[
                    const SizedBox(width: 4),
                    const VerifiedBadge(size: 16),
                  ],
                ],
              ),
              subtitle: Text(
                (user.username.isNotEmpty)
                    ? "@${user.username} • ${timeAgo(post.createdAt ?? DateTime.now())}"
                    : timeAgo(post.createdAt ?? DateTime.now()),
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.more_horiz),
            ),
            if (post.caption.isNotEmpty || hashtags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.caption.isNotEmpty)
                      Text(
                        post.caption,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                        ),
                      ),
                    if (hashtags.isNotEmpty) const SizedBox(height: 6),
                    if (hashtags.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        children: hashtags
                            .map(
                              (h) => Text(
                                "#${h.name}",
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            if (post.type == 'share' && post.sharedPost != null)
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PostDetailsPage(post: post.sharedPost!),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        onTap: () {
                          final origUser = post.sharedPost!.user;
                          if (origUser != null) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProfilePage(userId: origUser.id),
                              ),
                            );
                          }
                        },
                        leading: CircleAvatar(
                          backgroundColor: Colors.grey[200],
                          backgroundImage: post.sharedPost!.user?.profilePicture.isNotEmpty == true
                              ? CachedNetworkImageProvider(
                                  post.sharedPost!.user!.profilePicture,
                                  maxWidth: 160,
                                )
                              : null,
                          child: (post.sharedPost!.user?.profilePicture.isEmpty ?? true)
                              ? const Icon(Icons.person, color: Colors.grey)
                              : null,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                post.sharedPost!.user?.fullName ?? '',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            if (post.sharedPost!.user?.isVerified == true) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, color: Colors.blue, size: 14),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          timeAgo(post.sharedPost!.createdAt ?? DateTime.now()),
                          style: TextStyle(color: Colors.grey[600], fontSize: 11),
                        ),
                      ),
                      if (post.sharedPost!.caption.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                          child: Text(
                            post.sharedPost!.caption,
                            style: const TextStyle(color: Colors.black87, fontSize: 14),
                          ),
                        ),
                      PostContentSelector(post: post.sharedPost!),
                    ],
                  ),
                ),
              )
            else
              PostContentSelector(post: post),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0),
              child: BlocBuilder<FeedBloc, FeedState>(
                builder: (context, feedState) {
                  PostModel effectivePost = post;
                  if (feedState is FeedLoaded) {
                    final match = feedState.allPosts
                        .where((p) => p.id == post.id)
                        .firstOrNull;
                    if (match != null) {
                      effectivePost = post.copyWith(
                        totalLikeCount: match.totalLikeCount,
                        userReaction: match.userReaction,
                        isReacted: match.isReacted,
                        isSaved: match.isSaved,
                        totalCommentCount: match.totalCommentCount,
                        totalShareCount: match.totalShareCount,
                      );
                    }
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PostReactionButton(
                        post: effectivePost,
                        textColor: Colors.grey[700] ?? Colors.black,
                        onReactionChanged: (reaction, isRemoving) {
                          final prevReaction =
                              effectivePost.userReaction.toLowerCase();
                          final targetReaction = reaction.toLowerCase();
                          final nextReaction = isRemoving ? '' : targetReaction;
                          int nextLikeCount = effectivePost.totalLikeCount;
                          if (isRemoving) {
                            nextLikeCount =
                                nextLikeCount > 0 ? nextLikeCount - 1 : 0;
                          } else if (prevReaction.isEmpty) {
                            nextLikeCount += 1;
                          }
                          context.read<ProfileBloc>().add(
                            ToggleProfilePostReaction(
                              postId: effectivePost.id,
                              reaction: targetReaction,
                              isRemoving: isRemoving,
                            ),
                          );
                          context.read<FeedBloc>().add(
                            SyncPostStatsInFeed(
                              effectivePost.id,
                              userReaction: nextReaction,
                              isReacted: !isRemoving,
                              totalLikeCount: nextLikeCount,
                            ),
                          );
                        },
                      ),
                      GestureDetector(
                        onTap: () {
                          final parentContext = context;
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => CommentBottomSheet(
                              postId: effectivePost.id,
                              postOwnerId: effectivePost.userId.isNotEmpty
                                  ? effectivePost.userId
                                  : effectivePost.user?.id,
                              onTotalCommentsFetched: (totalCount) {
                                parentContext.read<FeedBloc>().add(
                                  SetPostCommentCount(effectivePost.id, totalCount),
                                );
                              },
                            ),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ImageIcon(
                              AssetImage("assets/icons/newcomment.png"),
                              color: Color(0xfff50083),
                              size: 22,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              effectivePost.totalCommentCount.toString(),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _actionIcon(
                        "assets/icons/newview.png",
                        effectivePost.totalViewCount.toInt().toString(),
                        "view",
                      ),
                      _actionIcon(
                        "assets/icons/newshear.png",
                        effectivePost.totalShareCount.toString(),
                        "share",
                      ),
                      GestureDetector(
                        onTap: () {
                          FeedBloc? feedBloc;
                          SavedPostsBloc? savedBloc;
                          try {
                            feedBloc = context.read<FeedBloc>();
                          } catch (_) {}
                          try {
                            savedBloc = context.read<SavedPostsBloc>();
                          } catch (_) {}
                          context.read<ProfileBloc>().add(
                            ToggleProfilePostSaved(
                              effectivePost.id,
                              onCompleted: (isSaved) {
                                feedBloc?.add(
                                  SyncPostStatsInFeed(
                                    effectivePost.id,
                                    isSaved: isSaved,
                                  ),
                                );
                                savedBloc?.add(
                                  SyncSavedPostStatus(
                                    postId: effectivePost.id,
                                    isSaved: isSaved,
                                    post: effectivePost.copyWith(
                                      isSaved: isSaved,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Icon(
                            effectivePost.isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: effectivePost.isSaved
                                ? const Color(0xfff50083)
                                : Colors.grey[700],
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionIcon(String assetPath, String count, String action) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            switch (action) {
              case "comment":
                Fluttertoast.showToast(msg: 'Comment action triggered');
                break;
              case "share":
                Fluttertoast.showToast(msg: 'Share action triggered');
                break;
              case "view":
                Fluttertoast.showToast(msg: 'View action triggered');
                break;
              default:
                Fluttertoast.showToast(msg: 'Unknown action');
            }
          },
          child: ImageIcon(
            AssetImage(assetPath),
            color: const Color(0xfff50083),
            size: 22,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          count,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewPreview(BuildContext context, ProfileModel user) {
    final review = user.latestReview!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Review',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                GestureDetector(
                  onTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileReviewsPage(user: user),
                      ),
                    );
                    if (changed == true && context.mounted) {
                      if (_currentUserId == user.id) {
                        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                      } else {
                        context.read<ProfileBloc>().add(FetchProfileDataById(user.id, forceRefresh: true));
                      }
                    }
                  },
                  child: const Text(
                    'See All',
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.grey[200],
                  radius: 14,
                  backgroundImage: review.author.profilePicture.isNotEmpty 
                      ? CachedNetworkImageProvider(review.author.profilePicture, maxWidth: 120) : null,
                  child: review.author.profilePicture.isEmpty 
                      ? const Icon(Icons.person, color: Colors.grey, size: 16) : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    review.author.fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 14,
                    );
                  }),
                )
              ],
            ),
            const SizedBox(height: 8),
            Text(
              review.reviewText,
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobsTab(BuildContext context, ProfileModel user) {
    final isOwn = _currentUserId == user.id;
    final isLockedForViewer = user.isProfileLocked &&
        !isOwn &&
        user.friendshipStatus.toUpperCase() != 'ACCEPTED';

    if (isLockedForViewer) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 42, color: Colors.grey),
              SizedBox(height: 10),
              Text("This profile is locked", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    if (user.workExperience.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.work_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 10),
              const Text(
                "No work experience added yet",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              if (isOwn) ...[
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () async {
                    final updated = await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => EditProfilePage(user: user)),
                    );
                    if (context.mounted && (updated == true || updated == null)) {
                      context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text("Add Work Experience"),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Work Experience",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            if (isOwn)
              TextButton.icon(
                onPressed: () async {
                  final updated = await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => EditProfilePage(user: user)),
                  );
                  if (context.mounted && (updated == true || updated == null)) {
                    context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
                  }
                },
                icon: const Icon(Icons.edit_note, color: primaryColor, size: 20),
                label: const Text(
                  "Edit",
                  style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ...user.workExperience.map((job) {
          final dates = [
            if (job.startDate.isNotEmpty) job.startDate,
            if (job.endDate.isNotEmpty) job.endDate,
          ].join(' - ');
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.work_outline, color: primaryColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.role.isNotEmpty ? job.role : "Role",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                      if (job.company.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          job.company,
                          style: const TextStyle(fontSize: 13, color: Colors.black87),
                        ),
                      ],
                      if (dates.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          dates,
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAlbumTab(ProfileModel user, {ScrollPhysics? physics}) {
    final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
    final isOwn = currentUserId == user.id;
    return ProfileAlbumTab(
      userId: user.id,
      isOwnProfile: isOwn,
      physics: physics,
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SliverAppBarDelegate({required this.child});

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

class _WebShellWithLoggedInUser extends StatefulWidget {
  final ProfileModel viewedUser;
  final Widget child;

  const _WebShellWithLoggedInUser({required this.viewedUser, required this.child});

  @override
  State<_WebShellWithLoggedInUser> createState() => _WebShellWithLoggedInUserState();
}

class _WebShellWithLoggedInUserState extends State<_WebShellWithLoggedInUser> {
  Future<ProfileModel?>? _loggedInUserFuture;

  @override
  void initState() {
    super.initState();
    _loggedInUserFuture = getIt<ProfileRepository>().getProfileData();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProfileModel?>(
      future: _loggedInUserFuture,
      builder: (context, snapshot) {
        final loggedInUser = snapshot.data ?? widget.viewedUser;
        return Row(
         crossAxisAlignment: CrossAxisAlignment.start,
         children: [
          ProfileWebSidebar(user: loggedInUser, primaryColor: ProfilePage.primaryColor),
          const VerticalDivider(width: 1, color: Color(0xFFE5E7EB)),
          Expanded(
            child: Column(
              children: [
                ProfileWebTopBar(
                  user: loggedInUser,
                  primaryColor: ProfilePage.primaryColor,
                  onHomePressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => AppShellView()),
                      (route) => false,
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                Expanded(
                  child: widget.child,
                ),
              ],
            ),
          ),
        ]);
      }
    );
  }
}

class _ProfileSavedTab extends StatefulWidget {
  final ProfileModel user;
  final Future<List<Map<String, dynamic>>> Function() loadSavedStories;
  final bool shrinkWrap;

  const _ProfileSavedTab({
    required this.user,
    required this.loadSavedStories,
    this.shrinkWrap = false,
  });

  @override
  State<_ProfileSavedTab> createState() => _ProfileSavedTabState();
}

class _ProfileSavedTabState extends State<_ProfileSavedTab> {
  static const Color _primaryColor = Color(0xfff50083);
  int _selectedSubTab = 0; // 0 = Saved Posts, 1 = Saved Stories
  late Future<List<Map<String, dynamic>>> _storiesFuture;

  @override
  void initState() {
    super.initState();
    _storiesFuture = widget.loadSavedStories();
    _fetchSavedPosts();
  }

  void _fetchSavedPosts() {
    final targetUserId = widget.user.id.isNotEmpty
        ? widget.user.id
        : (getIt<AuthLocalDataSource>().getUserIdSync() ?? '');
    if (targetUserId.isNotEmpty) {
      context.read<SavedPostsBloc>().add(FetchSavedPostsRequested(targetUserId));
    }
  }

  void _unsavePost(PostModel post) {
    FeedBloc? feedBloc;
    ProfileBloc? profileBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    context.read<SavedPostsBloc>().add(
      UnsaveSavedPostRequested(
        post.id,
        onCompleted: (isSaved) {
          feedBloc?.add(SyncPostStatsInFeed(post.id, isSaved: isSaved));
          profileBloc?.add(SyncProfilePostSaved(postId: post.id, isSaved: isSaved));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _buildSegmentPill(0, 'Saved Posts', Icons.bookmark_rounded),
                const SizedBox(width: 4),
                _buildSegmentPill(1, 'Saved Stories', Icons.auto_stories_outlined),
              ],
            ),
          ),
        ),
        if (_selectedSubTab == 0)
          _buildSavedPostsSection()
        else
          _buildSavedStoriesSection(),
      ],
    );

    if (widget.shrinkWrap) {
      return content;
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: content,
    );
  }

  Widget _buildSegmentPill(int index, String label, IconData icon) {
    final isSelected = _selectedSubTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_selectedSubTab != index) {
            setState(() => _selectedSubTab = index);
            if (index == 0) _fetchSavedPosts();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? _primaryColor : Colors.grey[600],
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? _primaryColor : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSavedPostsSection() {
    return BlocBuilder<SavedPostsBloc, SavedPostsState>(
      builder: (context, state) {
        if (state is SavedPostsLoading) {
          return const Padding(
            padding: EdgeInsets.all(44),
            child: Center(
              child: CircularProgressIndicator(color: _primaryColor),
            ),
          );
        }
        if (state is SavedPostsFailure) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.grey, size: 36),
                  const SizedBox(height: 10),
                  Text(
                    'Failed to load saved posts',
                    style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _fetchSavedPosts,
                    child: const Text('Retry', style: TextStyle(color: _primaryColor)),
                  ),
                ],
              ),
            ),
          );
        }
        if (state is SavedPostsLoaded) {
          if (state.posts.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF0F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.bookmark_border_rounded,
                        color: _primaryColor,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No saved posts yet',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap the bookmark icon on any post to save it here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 20),
            itemCount: state.posts.length,
            itemBuilder: (context, index) {
              final post = state.posts[index];
              final avatarUrl = post.user?.profilePicture ?? '';
              final username = post.user?.username ?? '';
              final authorId = (post.user?.id.isNotEmpty == true)
                  ? post.user!.id
                  : post.userId;
              final hasAuthor = authorId.isNotEmpty &&
                  authorId != '00000000-0000-0000-0000-000000000000';

              void openAuthorProfile({bool focusOnPost = false}) {
                if (hasAuthor) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProfilePage(
                        userId: authorId,
                        focusPostId: focusOnPost ? post.id : null,
                        focusPost: focusOnPost ? post : null,
                      ),
                    ),
                  );
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PostDetailsPage(post: post),
                    ),
                  );
                }
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFF0F1F5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => openAuthorProfile(focusOnPost: false),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.grey[200],
                                        backgroundImage: avatarUrl.isNotEmpty
                                            ? CachedNetworkImageProvider(
                                                avatarUrl,
                                                maxWidth: 160,
                                              )
                                            : null,
                                        child: avatarUrl.isEmpty
                                            ? const Icon(
                                                Icons.person,
                                                size: 18,
                                                color: Colors.grey,
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    post.user?.fullName.isNotEmpty ==
                                                            true
                                                        ? post.user!.fullName
                                                        : (username.isNotEmpty
                                                            ? username
                                                            : 'User'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ),
                                                if (post.user?.isVerified ==
                                                    true) ...[
                                                  const SizedBox(width: 4),
                                                  const Icon(
                                                    Icons.verified,
                                                    color: Colors.blue,
                                                    size: 14,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            Text(
                                              username.isNotEmpty
                                                  ? '@$username • ${timeAgo(post.createdAt ?? DateTime.now())}'
                                                  : timeAgo(
                                                      post.createdAt ??
                                                          DateTime.now(),
                                                    ),
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Unsave post',
                            icon: const Icon(
                              Icons.bookmark_rounded,
                              color: _primaryColor,
                              size: 22,
                            ),
                            onPressed: () => _unsavePost(post),
                          ),
                        ],
                      ),
                    ),
                    if (post.caption.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => openAuthorProfile(focusOnPost: true),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: Text(
                            post.caption,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ),
                      ),
                    GestureDetector(
                      onTap: () => openAuthorProfile(focusOnPost: true),
                      child: PostContentSelector(post: post),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildSavedStoriesSection() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _storiesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(50.0),
            child: Center(
              child: CircularProgressIndicator(color: _primaryColor),
            ),
          );
        }

        final savedStories = snapshot.data ?? [];
        if (savedStories.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Center(
              child: Text(
                "No saved stories.\nYou can save stories from the three-dots menu when viewing a story.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(2),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 3,
            mainAxisSpacing: 3,
          ),
          itemCount: savedStories.length,
          itemBuilder: (context, index) {
            final Map<String, dynamic> item = savedStories[index];
            final mediaUrl = item['media_url'] as String? ?? '';
            final type = item['type'] as String? ?? 'text';
            final textMetadata = item['text_metadata'] as String? ?? '';

            return GestureDetector(
              onTap: () {
                final story = StoryModel(
                  id: item['id'] ?? '',
                  type: type,
                  mediaUrl: mediaUrl,
                  textMetadata: textMetadata,
                  thumbnailUrl: item['thumbnail_url'] ?? '',
                  isViewed: item['is_viewed'] ?? true,
                  allowComments: item['allow_comments'] ?? true,
                  allowReactions: item['allow_reactions'] ?? true,
                  hasReacted: item['has_reacted'] ?? false,
                  reactionType: item['reaction_type'],
                  totalComments: item['total_comments'] ?? 0,
                  totalReactions: item['total_reactions'] ?? 0,
                  totalViews: item['total_views'] ?? 0,
                  videoDuration: item['video_duration'] ?? 0,
                  createdAt: DateTime.parse(item['created_at']),
                  expiredAt: DateTime.parse(item['expired_at']),
                );

                final group = UserStoryGroup(
                  user: StoryUser(
                    id: widget.user.id,
                    username: item['username'] ?? widget.user.username,
                    fullName: item['full_name'] ?? widget.user.fullName,
                    avatarUrl: item['avatar_url'] ?? widget.user.profilePicture,
                  ),
                  latestStory: Story(
                    id: story.id,
                    isViewed: story.isViewed,
                    thumbnailUrl: story.thumbnailUrl,
                    type: story.type,
                  ),
                );

                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StoryPlayerPage(
                      stories: [story],
                      group: group,
                      isHighlight: true,
                    ),
                  ),
                );
              },
              child: Container(
                color: Colors.grey[200],
                child: type == 'text'
                    ? Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF833ab4),
                              Color(0xFFfd1d1d),
                              Color(0xFFfcb045),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          textMetadata,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : mediaUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: mediaUrl,
                            memCacheWidth: 400,
                            fadeInDuration: const Duration(milliseconds: 100),
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey[200]),
                            errorWidget: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image, color: Colors.grey),
                            ),
                          )
                        : const Center(
                            child: Icon(Icons.image, color: Colors.grey),
                          ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FocusedProfilePostsList extends StatefulWidget {
  final List<PostModel> posts;
  final String focusPostId;
  final bool shrinkWrap;
  final Widget Function(BuildContext context, PostModel post) itemBuilder;

  const _FocusedProfilePostsList({
    required this.posts,
    required this.focusPostId,
    required this.shrinkWrap,
    required this.itemBuilder,
  });

  @override
  State<_FocusedProfilePostsList> createState() =>
      _FocusedProfilePostsListState();
}

class _FocusedProfilePostsListState extends State<_FocusedProfilePostsList> {
  static const Color _primaryColor = Color(0xFFF50083);
  final GlobalKey _targetKey = GlobalKey();
  bool _hasScrolled = false;
  bool _isHighlighted = true;

  @override
  void initState() {
    super.initState();
    _scheduleScrollToFocusedPost();
  }

  void _scheduleScrollToFocusedPost() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 260));
      if (!mounted || _hasScrolled) return;
      final ctx = _targetKey.currentContext;
      if (ctx != null && ctx.mounted) {
        _hasScrolled = true;
        await Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.06,
        );
      }
      await Future.delayed(const Duration(milliseconds: 2400));
      if (mounted) {
        setState(() => _isHighlighted = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.posts.map((post) {
      final isTarget = post.id == widget.focusPostId;
      if (!isTarget) {
        return RepaintBoundary(child: widget.itemBuilder(context, post));
      }
      return RepaintBoundary(
        key: _targetKey,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isHighlighted
                  ? _primaryColor
                  : _primaryColor.withValues(alpha: 0.2),
              width: _isHighlighted ? 2.0 : 1.0,
            ),
            boxShadow: _isHighlighted
                ? [
                    BoxShadow(
                      color: _primaryColor.withValues(alpha: 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isHighlighted)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFFFF0F6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.bookmark_rounded,
                        size: 14,
                        color: _primaryColor,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Saved Post',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              widget.itemBuilder(context, post),
            ],
          ),
        ),
      );
    }).toList();

    if (widget.shrinkWrap) {
      return Padding(
        padding: const EdgeInsets.only(top: 5, bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 5, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _AutoFetchMediaTrigger extends StatefulWidget {
  final void Function(BuildContext context) onTrigger;
  final Widget child;

  const _AutoFetchMediaTrigger({
    required this.onTrigger,
    required this.child,
  });

  @override
  State<_AutoFetchMediaTrigger> createState() => _AutoFetchMediaTriggerState();
}

class _AutoFetchMediaTriggerState extends State<_AutoFetchMediaTrigger> {
  bool _triggered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_triggered) {
        _triggered = true;
        widget.onTrigger(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
