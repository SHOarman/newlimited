import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/admin/ui/supper_admin_page.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart' hide FetchFriendsData;
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';
import 'package:limlit_new/modules/social/notifications/notification_badge_controller.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/shared/widgets/app_shell_mobile.dart';
import 'package:limlit_new/shared/widgets/app_shell_web.dart';

import '../../modules/social/connections/friend/bloc/friends_state.dart';
import '../../modules/social/feed/bloc/feed_state.dart';

extension BuildContextExt on BuildContext {
  double get width => MediaQuery.of(this).size.width;
  double get height => MediaQuery.of(this).size.height;
}

class AppShellView extends StatefulWidget {
  final int initialIndex;
  final String? adminSection;
  const AppShellView({
    super.key,
    this.initialIndex = 0,
    this.adminSection,
  });

  @override
  State<AppShellView> createState() => _AppShellViewState();
}

class _AppShellViewState extends State<AppShellView> {
  // Always land on initialIndex (Home/Feed by default); admin tabs open on click.
  late final ValueNotifier<int> _index = ValueNotifier<int>(widget.initialIndex);

  @override
  void initState() {
    super.initState();
    _syncAdminSection(widget.adminSection);
    final token = getIt<AuthLocalDataSource>().cachedToken;
    if (token != null && token.isNotEmpty) {
      NotificationBadgeController.instance.startPolling();
    }
  }

  @override
  void didUpdateWidget(covariant AppShellView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex &&
        _index.value != widget.initialIndex) {
      FocusManager.instance.primaryFocus?.unfocus();
      FeedMediaView.pauseAll();
      _index.value = widget.initialIndex;
    }
    if (widget.adminSection != oldWidget.adminSection) {
      _syncAdminSection(widget.adminSection);
    }
  }

  void _syncAdminSection(String? section) {
    if (section != null &&
        section.isNotEmpty &&
        SuperAdminState.activeSection.value != section) {
      SuperAdminState.activeSection.value = section;
    }
  }

  @override
  void dispose() {
    NotificationBadgeController.instance.stopPolling();
    _index.dispose();
    super.dispose();
  }

  void _triggerInitialEvents(BuildContext context) {
    final token = getIt<AuthLocalDataSource>().cachedToken;
    if (token == null || token.isEmpty) return;

    try {
      final feedBloc = context.read<FeedBloc>();
      if (feedBloc.state is FeedInitial) {
        feedBloc.add(FeedRequested());
      }
    } catch (_) {}
    try {
      final profileBloc = context.read<ProfileBloc>();
      if (profileBloc.state is ProfileInitial) {
        profileBloc.add(FetchProfileData());
      }
    } catch (_) {}
    try {
      final friendsBloc = context.read<FriendsBloc>();
      if (friendsBloc.state is FriendsInitial) {
        friendsBloc.add(FetchFriendsData());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    FeedBloc? feedBloc;
    FriendsBloc? friendsBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}
    try {
      friendsBloc = context.read<FriendsBloc>();
    } catch (_) {}

    return MultiBlocProvider(
      providers: [
        feedBloc != null
            ? BlocProvider<FeedBloc>.value(value: feedBloc)
            : BlocProvider<FeedBloc>(create: (_) => getIt<FeedBloc>()),
        friendsBloc != null
            ? BlocProvider<FriendsBloc>.value(value: friendsBloc)
            : BlocProvider<FriendsBloc>(create: (_) => getIt<FriendsBloc>()),
      ],
      child: Builder(
        builder: (context) {
          _triggerInitialEvents(context);
          return ValueListenableBuilder<int>(
            valueListenable: _index,
            builder: (context, index, _) {
              final double screenWidth = context.width;
              if (screenWidth < 900) {
                return AppShellMobile(
                  // The admin workspace is currently a desktop layout.
                  currentIndex: index >= 8 ? 0 : index,
                  onTabSelected: (val) {
                    if (val != index) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      FeedMediaView.pauseAll();
                      _index.value = val;
                    }
                  },
                );
              } else {
                return AppShellWeb(
                  currentIndex: index,
                  onTabSelected: (val) {
                    if (val != index) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      FeedMediaView.pauseAll();
                      _index.value = val;
                    }
                    final targetPath = val == 8
                        ? AppRoutes.superAdminSectionPath(
                            SuperAdminState.activeSection.value,
                          )
                        : AppRoutes.webTabPath(val);
                    context.go(targetPath);
                  },
                );
              }
            },
          );
        },
      ),
    );
  }
}
