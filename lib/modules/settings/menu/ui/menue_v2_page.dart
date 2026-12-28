import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/modules/social/saved/ui/saved_posts_page.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/ui/groups_list_page.dart';
import 'package:limlit_new/modules/social/reports/ui/report_list_page.dart';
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

  final List<Map<String, dynamic>> _menuItems = const [
    {
      'title': 'LTSS',
      'iconData': Icons.featured_play_list,
      'route': '/ltss',
    },
    {'title': 'POS', 'iconAsset': 'assets/images/POS.png', 'route': '/pos'},
    {
      'title': 'Subscription',
      'iconAsset': 'assets/images/Subscriptions.png',
      'route': '/subscription',
    },
    {
      'title': 'Dating',
      'iconAsset': 'assets/images/Dating.webp',
      'route': '/dating',
    },
    {
      'title': 'AI Balance',
      'iconAsset': 'assets/images/Creditbalance.png',
      'route': '/ai-balance',
    },
    {
      'title': 'Shipment Tracking',
      'iconAsset': 'assets/images/Shipmenttrucking.png',
      'route': '/shipment-tracking',
    },
    {
      'title': 'Friends',
      'iconAsset': 'assets/images/Friend.png',
      'route': '/friends',
    },
    {
      'title': 'Groups',
      'iconAsset': 'assets/images/Groups.png',
      'route': '/groups',
    },
    {
      'title': 'Vendor',
      'iconData': Icons.storefront,
      'route': '/vendor',
    },
    {
      'title': 'Jobs',
      'iconData': Icons.work_outline,
      'route': '/jobs',
    },
    {
      'title': 'Saved post',
      'iconAsset': 'assets/images/Savepost.png',
      'route': '/saved-posts',
    },
    {
      'title': 'My Reports',
      'iconData': Icons.flag_outlined,
      'iconColor': Color(0xFFF50083),
      'route': '/my-reports',
    },
    {'title': 'Dark Mode', 'iconData': Icons.brightness_6, 'isToggle': true},
    {
      'title': 'Settings',
      'iconData': Icons.settings,
      'route': '/settings',
    },
    {'title': 'Log Out', 'iconData': Icons.logout, 'route': '/logout'},
    {'title': 'Delete Account', 'iconData': Icons.delete_forever, 'route': '/delete-account', 'textColor': Colors.red},
  ];

  @override
  Widget build(BuildContext context) {
    ProfileBloc? parentProfileBloc;
    try {
      parentProfileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    Widget bodyWidget = Builder(
      builder: (context) => Scaffold(
        backgroundColor: const Color(0xFFF0F2F5),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: const Color(0xFFF0F2F5),
          elevation: 0,
          title: const Text(
            'Menu',
            style: TextStyle(
              color: Colors.black,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            final String? currentUserId = (state is ProfileLoaded)
                ? state.user.id
                : _cachedUserId;

            return SingleChildScrollView(
              child: Column(
                children: [
                  if (state is ProfileLoaded)
                    _buildProfileSection(context, state)
                  else
                    const LinearProgressIndicator(),

                  _buildMenuGrid(context, currentUserId),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );

    if (parentProfileBloc != null) {
      if (parentProfileBloc.state is! ProfileLoaded && parentProfileBloc.state is! ProfileLoading) {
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

  Widget _buildProfileSection(BuildContext context, ProfileLoaded state) {
    final bool hasImage = state.user.profilePicture.isNotEmpty;

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProfilePage(userId: state.user.id)),
        );
        if (context.mounted) {
          context.read<ProfileBloc>().add(FetchProfileData());
        }
      },
      child: Card(
        color: Colors.white,
        elevation: 1,
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundImage: hasImage
                    ? CachedNetworkImageProvider(state.user.profilePicture)
                    : null,
                backgroundColor: Colors.grey[200],
                child: !hasImage
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 12),
              Text(
                state.user.fullName.isNotEmpty ? state.user.fullName : state.user.username,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuGrid(BuildContext context, String? userId) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.3,
      ),
      itemCount: _menuItems.length,
      itemBuilder: (context, index) =>
          _buildMenuItemCard(context, _menuItems[index], userId),
    );
  }

  Widget _buildMenuItemCard(
    BuildContext context,
    Map<String, dynamic> item,
    String? userId,
  ) {
    final bool isToggle = item['isToggle'] ?? false;

    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: isToggle
            ? null
            : () => _handleNavigation(
                context,
                item['route'],
                userId,
              ),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isToggle) ...[
              ValueListenableBuilder<bool>(
                valueListenable: _isDarkModeNotifier,
                builder: (context, isDarkMode, _) {
                  return Switch(
                    value: isDarkMode,
                    onChanged: (v) => _isDarkModeNotifier.value = v,
                    activeThumbColor: const Color(0xfff50083),
                  );
                },
              ),
              const Text(
                "Dark Mode",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ] else ...[
              item['iconAsset'] != null
                  ? Image.asset(item['iconAsset'], width: 32, height: 32)
                  : Icon(
                      item['iconData'],
                      size: 32,
                      color: item['iconColor'] ?? item['textColor'],
                    ),
              const SizedBox(height: 8),
              Text(
                item['title'],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: item['textColor'],
                ),
              ),
            ],
          ],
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
      if (userId != null) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SavedPostsPage(userId: userId)),
        );
      } else {
        Fluttertoast.showToast(msg: "Please wait for profile to load");
      }
    } else if (route == "/my-account") {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfilePage()),
      );
      if (context.mounted) {
        context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
      }
    } else if (route == "/my-reports") {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportListPage()),
      );
    } else if (route == "/groups") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider<GroupBloc>(
            create: (_) => getIt<GroupBloc>(),
            child: const GroupsListPage(),
          ),
        ),
      );
    } else {
      Navigator.pushNamed(context, route);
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
              try {
                if (parentContext.mounted) {
                  parentContext.read<FeedBloc>().add(ResetFeedRequested());
                  parentContext.read<ProfileBloc>().add(ResetProfileRequested());
                }
              } catch (_) {}
              if (parentContext.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  parentContext,
                  '/login',
                  (route) => false,
                );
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
                              try {
                                if (context.mounted) {
                                  context.read<FeedBloc>().add(ResetFeedRequested());
                                }
                              } catch (_) {}
                              
                              if (context.mounted) {
                                Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  '/login',
                                  (route) => false,
                                );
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
