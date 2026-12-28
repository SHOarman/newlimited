import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/core/network/api_client.dart';

class MenuPageV2 extends StatelessWidget {
  final ValueNotifier<bool> _isDarkModeNotifier = ValueNotifier<bool>(false);

  MenuPageV2({super.key});

  String? get _cachedUserId => getIt<AuthLocalDataSource>().getUserIdSync();

  Future<String?> _getUserId(String? stateUserId) async {
    if (_cachedUserId != null && _cachedUserId!.isNotEmpty) return _cachedUserId;
    try {
      final id = await getIt<AuthLocalDataSource>().getUserId();
      if (id != null && id.isNotEmpty) return id;
    } catch (e) {
      print("Error fetching user ID: $e");
    }
    if (stateUserId != null && stateUserId.isNotEmpty) return stateUserId;
    return null;
  }

  static const Color _primaryColor = Color(0xFFF50083);

  final List<Map<String, dynamic>> _shortcutItems = const [
    {
      'title': 'Friends',
      'subtitle': 'Connections & requests',
      'iconAsset': 'assets/images/Friend.png',
      'route': '/friends',
    },
    {
      'title': 'Groups',
      'subtitle': 'Communities you join',
      'iconAsset': 'assets/images/Groups.png',
      'route': '/groups',
    },
    {
      'title': 'Saved post',
      'subtitle': 'Bookmarked items',
      'iconAsset': 'assets/images/Savepost.png',
      'route': '/saved-posts',
    },
    {
      'title': 'Jobs',
      'subtitle': 'Opportunities & hiring',
      'iconData': Icons.work_outline_rounded,
      'iconColor': Color(0xFF2563EB),
      'iconBg': Color(0xFFEFF6FF),
      'route': '/jobs',
    },
    {
      'title': 'LTSS',
      'subtitle': 'Learning & tools',
      'iconData': Icons.featured_play_list_rounded,
      'iconColor': Color(0xFF374151),
      'iconBg': Color(0xFFF3F4F6),
      'route': '/ltss',
    },
    {
      'title': 'POS',
      'subtitle': 'Point of sale',
      'iconAsset': 'assets/images/POS.png',
      'route': '/pos',
    },
    {
      'title': 'Vendor',
      'subtitle': 'Store & seller tools',
      'iconData': Icons.storefront_rounded,
      'iconColor': Color(0xFF0D9488),
      'iconBg': Color(0xFFF0FDFA),
      'route': '/vendor',
    },
    {
      'title': 'Subscription',
      'subtitle': 'Plans & billing',
      'iconAsset': 'assets/images/Subscriptions.png',
      'route': '/subscription',
    },
    {
      'title': 'Dating',
      'subtitle': 'Meet new people',
      'iconAsset': 'assets/images/Dating.webp',
      'route': '/dating',
    },
    {
      'title': 'AI Balance',
      'subtitle': 'Credits & usage',
      'iconAsset': 'assets/images/Creditbalance.png',
      'route': '/ai-balance',
    },
    {
      'title': 'Shipment Tracking',
      'subtitle': 'Track your orders',
      'iconAsset': 'assets/images/Shipmenttrucking.png',
      'route': '/shipment-tracking',
    },
  ];

  final List<Map<String, dynamic>> _accountItems = const [
    {
      'title': 'My Reports',
      'subtitle': 'Submitted profile reports',
      'iconData': Icons.flag_outlined,
      'iconColor': Color(0xFFF50083),
      'iconBg': Color(0xFFFFF0F6),
      'route': '/my-reports',
    },
    {
      'title': 'Blocked Users',
      'subtitle': 'Manage blocked accounts',
      'iconData': Icons.block_rounded,
      'iconColor': Color(0xFFDC2626),
      'iconBg': Color(0xFFFEF2F2),
      'route': '/blocked-users',
    },
    {
      'title': 'Dark Mode',
      'subtitle': 'Switch app appearance',
      'iconData': Icons.brightness_6_rounded,
      'iconColor': Color(0xFF4F46E5),
      'iconBg': Color(0xFFEEF2FF),
      'isToggle': true,
    },
    {
      'title': 'Settings',
      'subtitle': 'Account preferences',
      'iconData': Icons.settings_outlined,
      'iconColor': Color(0xFF4B5563),
      'iconBg': Color(0xFFF3F4F6),
      'route': '/settings',
    },
    {
      'title': 'Log Out',
      'subtitle': 'Sign out of this device',
      'iconData': Icons.logout_rounded,
      'iconColor': Color(0xFFD97706),
      'iconBg': Color(0xFFFFFBEB),
      'route': '/logout',
    },
    {
      'title': 'Delete Account',
      'subtitle': 'Permanently remove account',
      'iconData': Icons.delete_forever_rounded,
      'iconColor': Color(0xFFDC2626),
      'iconBg': Color(0xFFFEF2F2),
      'route': '/delete-account',
      'textColor': Color(0xFFDC2626),
    },
  ];

  @override
  Widget build(BuildContext context) {
    ProfileBloc? parentProfileBloc;
    try {
      parentProfileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    Widget bodyWidget = Builder(
      builder: (context) => Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 640;
            return BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) {
                final String? currentUserId =
                    (state is ProfileLoaded) ? state.user.id : _cachedUserId;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : 16,
                    vertical: isWide ? 20 : 14,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isWide)
                            SizedBox(
                              height: MediaQuery.paddingOf(context).top > 0
                                  ? MediaQuery.paddingOf(context).top
                                  : 4,
                            ),
                          const Text(
                            'Menu & Settings',
                            style: TextStyle(
                              color: Color(0xFF111827),
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Quick shortcuts, safety controls, and account preferences',
                            style: TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (state is ProfileLoaded)
                            _buildProfileSection(context, state)
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: const LinearProgressIndicator(
                                color: _primaryColor,
                                backgroundColor: Color(0xFFFFE4F1),
                              ),
                            ),
                          const SizedBox(height: 22),
                          _buildSectionHeader('PRIVACY, SAFETY & ACCOUNT'),
                          const SizedBox(height: 10),
                          _buildResponsiveGrid(
                            context,
                            items: _accountItems,
                            userId: currentUserId,
                            maxWidth: constraints.maxWidth,
                          ),
                          const SizedBox(height: 22),
                          _buildSectionHeader('SHORTCUTS & SERVICES'),
                          const SizedBox(height: 10),
                          _buildResponsiveGrid(
                            context,
                            items: _shortcutItems,
                            userId: currentUserId,
                            maxWidth: constraints.maxWidth,
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );

    if (parentProfileBloc != null) {
      if (parentProfileBloc.state is! ProfileLoaded &&
          parentProfileBloc.state is! ProfileLoading) {
        parentProfileBloc.add(FetchProfileData());
      }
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

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: Color(0xFF6B7280),
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context, ProfileLoaded state) {
    final bool hasImage = state.user.profilePicture.isNotEmpty;
    final displayName = state.user.fullName.isNotEmpty
        ? state.user.fullName
        : state.user.username;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await context.push(AppRoutes.profilePath(state.user.id));
          if (context.mounted) {
            context.read<ProfileBloc>().add(FetchProfileData());
          }
        },
        hoverColor: const Color(0xFFFFF7FB),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 23,
                  backgroundImage: hasImage
                      ? CachedNetworkImageProvider(state.user.profilePicture)
                      : null,
                  backgroundColor: const Color(0xFFF3F4F6),
                  child: !hasImage
                      ? const Icon(Icons.person_rounded, color: Colors.grey)
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.user.username.isNotEmpty
                          ? '@${state.user.username} • View your profile'
                          : 'View your profile',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Profile',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _primaryColor,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: _primaryColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResponsiveGrid(
    BuildContext context, {
    required List<Map<String, dynamic>> items,
    required String? userId,
    required double maxWidth,
  }) {
    final bool isHorizontalCard = maxWidth >= 520;
    final int crossAxisCount = maxWidth >= 780 ? 3 : 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: isHorizontalCard ? 74 : 96,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildMenuItemCard(
        context,
        items[index],
        userId,
        isHorizontal: isHorizontalCard,
      ),
    );
  }

  Widget _buildMenuItemCard(
    BuildContext context,
    Map<String, dynamic> item,
    String? userId, {
    required bool isHorizontal,
  }) {
    final bool isToggle = item['isToggle'] == true;
    final Color? textColor = item['textColor'] as Color?;
    final Color iconColor =
        (item['iconColor'] as Color?) ?? textColor ?? const Color(0xFF374151);
    final Color iconBg =
        (item['iconBg'] as Color?) ?? const Color(0xFFF3F4F6);
    final String title = (item['title'] ?? '').toString();
    final String subtitle = (item['subtitle'] ?? '').toString();

    Widget iconBadge = Container(
      width: isHorizontal ? 40 : 38,
      height: isHorizontal ? 40 : 38,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: item['iconAsset'] != null
          ? Image.asset(item['iconAsset'], width: 24, height: 24)
          : Icon(item['iconData'] as IconData, size: 22, color: iconColor),
    );

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: textColor == const Color(0xFFDC2626)
              ? const Color(0xFFFECACA)
              : const Color(0xFFE5E7EB),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isToggle
            ? () => _isDarkModeNotifier.value = !_isDarkModeNotifier.value
            : () => _handleNavigation(context, item['route'], userId),
        hoverColor: textColor == const Color(0xFFDC2626)
            ? const Color(0xFFFEF2F2)
            : const Color(0xFFFFF7FB),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isHorizontal ? 13 : 12,
            vertical: isHorizontal ? 10 : 12,
          ),
          child: isHorizontal
              ? Row(
                  children: [
                    iconBadge,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: textColor ?? const Color(0xFF111827),
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isToggle)
                      ValueListenableBuilder<bool>(
                        valueListenable: _isDarkModeNotifier,
                        builder: (context, isDarkMode, _) {
                          return Transform.scale(
                            scale: 0.85,
                            child: Switch(
                              value: isDarkMode,
                              onChanged: (v) => _isDarkModeNotifier.value = v,
                              activeThumbColor: _primaryColor,
                            ),
                          );
                        },
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: (textColor ?? const Color(0xFF9CA3AF))
                            .withValues(alpha: 0.7),
                      ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isToggle)
                      SizedBox(
                        height: 36,
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _isDarkModeNotifier,
                          builder: (context, isDarkMode, _) {
                            return Switch(
                              value: isDarkMode,
                              onChanged: (v) => _isDarkModeNotifier.value = v,
                              activeThumbColor: _primaryColor,
                            );
                          },
                        ),
                      )
                    else
                      iconBadge,
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textColor ?? const Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  void _handleNavigation(BuildContext context, String? route, String? stateUserId) async {
    if (route == null) return;

    if (route == "/logout") {
      _showLogoutDialog(context);
    } else if (route == "/delete-account") {
      _showDeleteAccountDialog(context);
    } else if (route == "/saved-posts") {
      final userId = await _getUserId(stateUserId);
      if (!context.mounted) return;
      if (MediaQuery.sizeOf(context).width >= 900) {
        context.go(AppRoutes.saved);
      } else if (userId != null) {
        context.push(AppRoutes.savedPath(userId));
      } else {
        Fluttertoast.showToast(msg: "Please wait for profile to load");
      }
    } else if (route == "/my-account") {
      await context.push(AppRoutes.profile);
      if (context.mounted) {
        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
      }
    } else if (route == "/my-reports") {
      context.push(AppRoutes.reports);
    } else if (route == "/blocked-users") {
      context.push(AppRoutes.blockedUsers);
    } else if (route == "/groups") {
      if (MediaQuery.sizeOf(context).width >= 900) {
        context.go(AppRoutes.groups);
      } else {
        context.push(AppRoutes.groups);
      }
    } else if (MediaQuery.sizeOf(context).width >= 900 &&
        (route == AppRoutes.jobs ||
            route == AppRoutes.settings ||
            route == AppRoutes.school ||
            route == AppRoutes.aiAssistant ||
            route == AppRoutes.clips)) {
      context.go(route);
    } else {
      context.push(route);
    }
  }

  void _showLogoutDialog(BuildContext context) {
    final parentContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Log Out"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await getIt<AuthRepository>().logout();
              if (parentContext.mounted) {
                resetUserSessionState(parentContext);
                parentContext.go(AppRoutes.login);
              }
            },
            child: const Text("Log Out", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: const [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                  SizedBox(width: 8),
                  Text("Delete Account"),
                ],
              ),
              content: const Text(
                "Are you absolutely sure you want to delete your account? This action cannot be undone and you will lose all your data.",
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          setState(() => isLoading = true);
                          try {
                            final token = await getIt<AuthLocalDataSource>().getToken();
                            if (token != null) {
                              await getIt<ApiClient>().deleteAccount(accessToken: token);
                            }

                            if (context.mounted) {
                              // Clear auth state & all user caches via logout
                              await getIt<AuthRepository>().logout();
                              if (context.mounted) {
                                resetUserSessionState(context);
                                context.go(AppRoutes.login);
                              }
                            }
                          } catch (e) {
                            setState(() => isLoading = false);
                            Fluttertoast.showToast(msg: "Failed to delete account");
                          }
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text("Delete"),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
