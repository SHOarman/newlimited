import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/core/utils/deferred_widget.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/ui/feed_page.dart';
import 'package:limlit_new/modules/social/feed/ui/reels_page.dart';
import 'package:limlit_new/modules/settings/menu/ui/menue_v2_page.dart';
import 'package:limlit_new/modules/social/groups/ui/groups_list_page.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/saved/ui/saved_posts_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/hashtag_posts_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart' hide FetchFriendsData;
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart' deferred as create_post;
import 'package:limlit_new/modules/admin/ui/supper_admin_page.dart';
import 'package:limlit_new/modules/admin/ui/school_admin_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

class AppShellWeb extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  final Color primaryColor = const Color(0xfff50083);
  final Color activeBgColor = const Color(0xFFFFF5F8);
  final Color textGreyColor = const Color(0xFF6B7280);

  final ValueNotifier<bool> _isAdminNotifier = ValueNotifier<bool>(
    getIt<AuthLocalDataSource>().cachedIsAdmin ?? false,
  );

  AppShellWeb({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  String? get _userId => getIt<AuthLocalDataSource>().getUserIdSync();

  @override
  Widget build(BuildContext context) {
    try {
      context.read<FriendsBloc>().add(FetchFriendsData());
    } catch (_) {}

    ProfileBloc? parentProfileBloc;
    try {
      parentProfileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    Widget bodyWidget = Builder(
      builder: (context) => BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileLoaded) {
            final user = state.user;
            final role = user.role.toLowerCase();
            final isUserAdmin = user.isAdmin ||
                                role == 'admin' ||
                                role == 'super_admin' ||
                                role == 'superadmin';
            if (isUserAdmin != _isAdminNotifier.value) {
              _isAdminNotifier.value = isUserAdmin;
              if (isUserAdmin) {
                final roleToSave = (user.role.isNotEmpty && user.role != 'user') ? user.role : 'admin';
                getIt<AuthLocalDataSource>().saveRole(roleToSave);
                getIt<AuthLocalDataSource>().saveIsAdmin(true);
              } else {
                getIt<AuthLocalDataSource>().saveRole('user');
                getIt<AuthLocalDataSource>().saveIsAdmin(false);
              }
            }
          }
        },
        builder: (context, profileState) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Row(
              children: [
                _buildLeftSidebar(context),
                const VerticalDivider(width: 1, color: Color(0xFFE5E7EB)),

                Expanded(
                  child: Column(
                    children: [
                      _buildTopBar(context, profileState),
                      const Divider(height: 1, color: Color(0xFFE5E7EB)),
                      Expanded(
                        child: _buildMiddleContent(),
                      ),
                    ],
                  ),
                ),

                if (currentIndex == 0 && MediaQuery.of(context).size.width >= 1200) ...[
                  const VerticalDivider(width: 1, color: Color(0xFFE5E7EB)),
                  _buildRightSidebar(context),
                ],
              ],
            ),
          );
        },
      ),
    );

    if (parentProfileBloc != null) {
      return BlocProvider<ProfileBloc>.value(
        value: parentProfileBloc,
        child: bodyWidget,
      );
    } else {
      return BlocProvider<ProfileBloc>(
        create: (context) => ProfileBloc(getIt())..add(FetchProfileData()),
        child: bodyWidget,
      );
    }
  }


  Widget _buildLeftSidebar(BuildContext context) {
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
            child: Image.asset('assets/images/Logo.png', height: 42),
          ),
  // Menu items
          Expanded(
            child: ListView(
              children: [
                _buildSidebarItem(
                  assetPath: "assets/images/Home.png",
                  label: "Community",
                  index: 0,
                ),
                _buildSidebarItem(
                  icon: Icons.video_library_outlined,
                  label: "Clips",
                  index: 1,
                ),
                _buildSidebarItem(
                  icon: Icons.school_outlined,
                  label: "School",
                  index: 2,
                ),
                _buildSidebarItem(
                  icon: Icons.work_outline,
                  label: "Jobs",
                  index: 3,
                ),
                _buildSidebarItem(
                  icon: Icons.assistant_outlined,
                  label: "AI Assistant",
                  index: 4,
                ),
                _buildSidebarItem(
                  assetPath: "assets/images/Groups.png",
                  label: "Groups",
                  index: 5,
                ),
                _buildSidebarItem(
                  icon: Icons.shield_outlined,
                  label: "Super Admin",
                  index: 8,
                ),
                if (currentIndex == 8) ...[
                  _buildSubSidebarItem("Overview", "Overview"),
                  _buildSubSidebarItem("Review Reports", "Review Reports"),
                  _buildSubSidebarItem("Profile Verification", "Profile Verification"),
                  _buildSubSidebarItem("User Reports", "User Reports"),
                  _buildSubSidebarItem("User Management", "User Management"),
                  _buildSubSidebarItem("Products", "Products"),
                  _buildSubSidebarItem("Roles", "Roles"),
                  const SizedBox(height: 6),
                ],
                _buildSidebarItem(
                  icon: Icons.admin_panel_settings_outlined,
                  label: "Admin",
                  index: 9,
                ),
                _buildSidebarItem(
                  icon: Icons.bookmark_outline,
                  label: "Saved",
                  index: 6,
                ),
                _buildSidebarItem(
                  icon: Icons.settings_outlined,
                  label: "Settings",
                  index: 7,
                ),
              ],
            ),
          ),

          // User Profile Card at Bottom Left
          const Divider(color: Color(0xFFE5E7EB)),
          const SizedBox(height: 12),
          _buildUserProfileCard(context),
        ],
      ),
    );
  }

  Widget _buildSubSidebarItem(String title, String sectionKey) {
    return ValueListenableBuilder<String>(
      valueListenable: SuperAdminState.activeSection,
      builder: (context, activeSection, _) {
        final bool isSubActive = activeSection == sectionKey;
        return Padding(
          padding: const EdgeInsets.only(left: 36.0, top: 2.0, bottom: 2.0, right: 12.0),
          child: InkWell(
            onTap: () {
              SuperAdminState.activeSection.value = sectionKey;
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
              decoration: BoxDecoration(
                color: isSubActive ? const Color(0xFFFAF5FF) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isSubActive ? Icons.circle : Icons.circle_outlined,
                    size: 8,
                    color: isSubActive ? const Color(0xff7C3AED) : textGreyColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSubActive ? FontWeight.bold : FontWeight.normal,
                        color: isSubActive ? const Color(0xff7C3AED) : textGreyColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebarItem({
    IconData? icon,
    String? assetPath,
    required String label,
    required int index,
    VoidCallback? onTap,
    Color? customColor,
  }) {
    final bool isActive = currentIndex == index;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6.0),
        child: Material(
          color: isActive ? activeBgColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: onTap ?? () => onTabSelected(index),
            leading: assetPath != null
                ? Image.asset(
                    assetPath,
                    width: 22,
                    height: 22,
                    color: customColor ?? (isActive ? primaryColor : textGreyColor),
                  )
                : Icon(
                    icon,
                    color: customColor ?? (isActive ? primaryColor : textGreyColor),
                    size: 22,
                  ),
            title: Text(
              label,
              style: TextStyle(
                color: customColor ?? (isActive ? primaryColor : Colors.black87),
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
              ),
            ),
            dense: true,
            horizontalTitleGap: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfileCard(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is ProfileLoaded) {
          final user = state.user;
          return InkWell(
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
          );
        }

        if (state is ProfileError) {
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                const Icon(Icons.error, color: Colors.red, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(state.message, style: const TextStyle(fontSize: 12, color: Colors.red))),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: const [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xfff50083)),
              ),
              SizedBox(width: 12),
              Text("Loading profile...", style: TextStyle(fontSize: 12)),
            ],
          ),
        );
      },
    );
  }

  // --- Top Bar (Header) ---
  Widget _buildTopBar(BuildContext context, ProfileState profileState) {
    return Container(
      height: 70,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          // What's new input search mockup
          Expanded(
            child: GestureDetector(
              onTap: () {
                String userName = 'User';
                String userAvatarUrl = '';
                if (profileState is ProfileLoaded) {
                  userName = profileState.user.fullName.isNotEmpty
                      ? profileState.user.fullName
                      : profileState.user.username;
                  userAvatarUrl = profileState.user.profilePicture;
                }
                showDialog(
                  context: context,
                  barrierColor: Colors.black.withValues(alpha: 0.4),
                  builder: (dialogContext) => Dialog(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: DeferredWidget(
                      loader: create_post.loadLibrary,
                      builder: () => create_post.CreatePostPage(
                        userName: userName,
                        userAvatarUrl: userAvatarUrl,
                      ),
                    ),
                  ),
                ).then((_) {
                  if (context.mounted) {
                    try {
                      context.read<FeedBloc>().add(FeedRequested());
                    } catch (_) {}
                  }
                });
              },
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),
                height: 36, // size oo coot hobea
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5F8), // colors oo same oii rokhm hoba
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFD5E5)), // same pinkish border
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          String firstName = "";
                          if (profileState is ProfileLoaded) {
                            final fullName = profileState.user.fullName;
                            if (fullName.isNotEmpty) {
                              firstName = fullName.split(" ").first;
                            } else {
                              firstName = profileState.user.username;
                            }
                          }
                          final displayName = firstName.isNotEmpty ? firstName : "User";
                          return Text(
                            "What's new, $displayName?",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 11, // size oo coot hobea
                            ),
                          );
                        }
                      ),
                    ),
                    const Icon(
                      Icons.image_outlined,
                      color: Color(0xfff50083), // same pink color
                      size: 18, // size oo coot hobea
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),

          // Topbar actions
          IconButton(
            icon: Icon(Icons.search, color: textGreyColor, size: 22),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.people_outline, color: textGreyColor, size: 22),
            onPressed: () => Navigator.of(context).pushNamed('/friends'),
          ),
          IconButton(
            icon: Icon(Icons.chat_bubble_outline, color: textGreyColor, size: 22),
            onPressed: () {
              Fluttertoast.showToast(msg: "Messaging will be added soon!");
            },
          ),
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: Icon(Icons.notifications_none, color: textGreyColor, size: 22),
                onPressed: () {
                  Fluttertoast.showToast(msg: "Notifications will be added soon!");
                },
              ),
              Container(
                margin: const EdgeInsets.only(top: 6, right: 6),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                child: const Text(
                  '2',
                  style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),

          // User Avatar on far right
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              if (state is ProfileLoaded) {
                return SizedBox(
                  width: 36,
                  height: 36,
                  child: ClipOval(
                    child: state.user.profilePicture.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: state.user.profilePicture,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(color: Colors.grey[200]),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[300],
                              child: const Icon(Icons.person, color: Colors.white, size: 18),
                            ),
                          )
                        : Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.person, color: Colors.white, size: 18),
                          ),
                  ),
                );
              }
              return SizedBox(
                width: 36,
                height: 36,
                child: ClipOval(
                  child: Container(
                    color: Colors.grey,
                    child: const Icon(Icons.person, size: 18, color: Colors.white),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- Middle Content Stack ---
  Widget _buildMiddleContent() {
    switch (currentIndex) {
      case 0:
        return const FeedPage();
      case 1:
        return ReelsPage(isActive: currentIndex == 1);
      case 2:
        return _buildPlaceholder("School Dashboard & Online Classrooms");
      case 3:
        return _buildPlaceholder("Limlat Job Portal & Career Opportunities");
      case 4:
        return _buildPlaceholder("AI Assistant Chat & Balance");
      case 5:
        return BlocProvider<GroupBloc>(
          create: (_) => getIt<GroupBloc>(),
          child: GroupsListPage(),
        );
      case 6:
        if (_userId != null && _userId!.isNotEmpty) {
          return SavedPostsPage(userId: _userId!);
        }
        return const Center(child: CircularProgressIndicator(color: Color(0xfff50083)));
      case 7:
        return MenuPageV2();
      case 8:
        return const SupperAdminPage();
      case 9:
        return const SchoolAdminPage();
      default:
        return const FeedPage();
    }
  }

  Widget _buildPlaceholder(String title) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.featured_play_list_outlined, size: 64, color: primaryColor.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            "This section will be added soon. Stay tuned!",
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
        ],
      ),
    );
  }

  // --- Right Sidebar ---
  Widget _buildRightSidebar(BuildContext context) {
    return Container(
      width: 320,
      color: Colors.white,
      padding: const EdgeInsets.all(20.0),
      child: ListView(
        children: [
          // Trending Hashtags
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Trending Hashtags",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              TextButton(
                onPressed: () {},
                child: const Text("View All", style: TextStyle(color: Color(0xfff50083), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const TrendingHashtagsWidget(),

          const SizedBox(height: 28),

          // Suggested for You
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Suggested for You",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pushNamed('/suggestions');
                },
                child: const Text("View All", style: TextStyle(color: Color(0xfff50083), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          BlocBuilder<FriendsBloc, FriendsState>(
            builder: (context, state) {
              if (state is FriendsLoading) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.0),
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xfff50083)),
                  ),
                );
              }
              if (state is FriendsLoaded) {
                final suggestions = state.suggestions;
                if (suggestions.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10.0),
                    child: Text(
                      "No suggestions available",
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  );
                }
                final displayCount = suggestions.length > 3 ? 3 : suggestions.length;
                return Column(
                  children: List.generate(displayCount, (index) {
                    return _buildSuggestedUserRow(context, suggestions[index]);
                  }),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pushNamed('/suggestions');
              },
              child: const Text("See More", style: TextStyle(color: Color(0xfff50083), fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildSuggestedUserRow(BuildContext context, FriendSuggestion suggestion) {
    final status = suggestion.normalizedFriendshipStatus;
    final bool isPending = status == "pending";
    final bool isAccepted = status == "accepted" || status == "friends";
    final bool isFollowing = suggestion.isFollowing;

    Future<void> openSuggestedProfile() async {
      if (suggestion.id.trim().isEmpty) return;
      final friendsBloc = context.read<FriendsBloc>();
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProfilePage(userId: suggestion.id),
        ),
      );
      if (context.mounted) {
        friendsBloc.add(FetchFriendsData());
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Expanded(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: openSuggestedProfile,
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: ClipOval(
                        child: suggestion.profilePicture.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: suggestion.profilePicture,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(color: Colors.grey[200]),
                                errorWidget: (context, url, error) => Container(
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                                ),
                              )
                            : Container(
                                color: Colors.grey[300],
                                child: const Icon(Icons.person, color: Colors.white, size: 18),
                              ),
                      ),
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
                                  suggestion.fullName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (suggestion.isVerified) ...[
                                const SizedBox(width: 4),
                                const VerifiedBadge(size: 13),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            suggestion.totalScore > 0
                                ? "${suggestion.totalScore} mutual connections"
                                : (suggestion.username.isNotEmpty
                                    ? "@${suggestion.username}"
                                    : [suggestion.city, suggestion.country]
                                        .where((e) => e.trim().isNotEmpty)
                                        .join(', ')),
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              if (isPending) {
                context.read<FriendsBloc>().add(
                  CancelFriend(suggestion.id, requestId: suggestion.friendRequestId),
                );
              } else if (!isAccepted) {
                context.read<FriendsBloc>().add(AddFriend(suggestion.id));
              } else {
                openSuggestedProfile();
              }
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: isPending ? Colors.grey : const Color(0xfff50083)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              minimumSize: const Size(70, 26),
              backgroundColor: isAccepted ? const Color(0xFFE4E6EB) : Colors.transparent,
            ),
            child: Text(
              isAccepted
                  ? "Connected"
                  : isPending
                      ? "Cancel"
                      : "Connect",
              style: TextStyle(
                color: isPending
                    ? Colors.grey
                    : isAccepted
                        ? Colors.black87
                        : const Color(0xfff50083),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          OutlinedButton(
            onPressed: () {
              if (isFollowing) {
                context.read<FriendsBloc>().add(UnfollowUser(suggestion.id));
              } else {
                context.read<FriendsBloc>().add(FollowUser(suggestion.id));
              }
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: isFollowing ? Colors.grey : const Color(0xfff50083)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              minimumSize: const Size(70, 26),
              backgroundColor: isFollowing ? const Color(0xFFE4E6EB) : Colors.transparent,
            ),
            child: Text(
              isFollowing
                  ? "Following"
                  : (suggestion.isFollowedBy ? "Follow Back" : "Follow"),
              style: TextStyle(
                color: isFollowing 
                    ? Colors.black87 
                    : const Color(0xfff50083),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TrendingHashtagsWidget extends StatefulWidget {
  const TrendingHashtagsWidget({super.key});

  @override
  State<TrendingHashtagsWidget> createState() => _TrendingHashtagsWidgetState();
}

class _TrendingHashtagsWidgetState extends State<TrendingHashtagsWidget> {
  Future<List<Map<String, dynamic>>>? _hashtagsFuture;

  @override
  void initState() {
    super.initState();
    _hashtagsFuture = _fetchTrendingHashtags();
  }

  Future<List<Map<String, dynamic>>> _fetchTrendingHashtags() async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) return [];
      final response = await getIt<ApiClient>().getTrendingHashtags(token);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
           return decoded.map((e) => {"name": e.toString(), "count": 0}).toList();
        } else if (decoded is Map && decoded['data'] is List) {
           final dataList = decoded['data'] as List;
           return dataList.map((e) {
             if (e is Map) {
               final name = e['name']?.toString() ?? e['hashtag']?.toString() ?? e['tag']?.toString() ?? '';
               final count = int.tryParse(e['count']?.toString() ?? e['usage_count']?.toString() ?? e['posts_count']?.toString() ?? '0') ?? 0;
               return {"name": name, "count": count};
             }
             return {"name": e.toString(), "count": 0};
           }).where((e) => (e["name"] as String).isNotEmpty).toList();
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch trending hashtags: $e");
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _hashtagsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20.0),
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xfff50083)),
            ),
          );
        }
        
        final hashtags = snapshot.data ?? [];
        if (hashtags.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text("No trending hashtags yet.", style: TextStyle(color: Colors.grey, fontSize: 12)),
          );
        }

        return Column(
          children: hashtags.map((h) {
            String name = h["name"];
            if (!name.startsWith('#')) {
              name = '#$name';
            }
            int count = h["count"];
            String countText = count > 0 ? (count >= 1000 ? '${(count/1000).toStringAsFixed(1)}K posts' : '$count posts') : 'Trending';
            return _buildHashtagRow(name, countText);
          }).toList(),
        );
      },
    );
  }

  Widget _buildHashtagRow(String hashtag, String posts) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HashtagPostsPage(hashtag: hashtag),
          ),
        );
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              hashtag,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xfff50083),
                fontSize: 13,
              ),
            ),
            Text(
              posts,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
