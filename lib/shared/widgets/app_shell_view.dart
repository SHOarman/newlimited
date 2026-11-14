import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart' hide FetchFriendsData;
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';
import 'package:limlit_new/shared/widgets/app_shell_mobile.dart';
import 'package:limlit_new/shared/widgets/app_shell_web.dart';

import '../../modules/social/connections/friend/bloc/friends_state.dart';
import '../../modules/social/feed/bloc/feed_state.dart';

extension BuildContextExt on BuildContext {
  double get width => MediaQuery.of(this).size.width;
  double get height => MediaQuery.of(this).size.height;
}

class AppShellView extends StatelessWidget {
  final ValueNotifier<int> _index = ValueNotifier<int>(
    _hasAdminSession() ? 8 : 0,
  );

  AppShellView({super.key});

  static bool _hasAdminSession() {
    final auth = getIt<AuthLocalDataSource>();
    final role = (auth.cachedRole ?? '').toLowerCase();
    return auth.cachedIsAdmin == true ||
        role == 'admin' || role == 'super_admin' || role == 'superadmin';
  }

  void _triggerInitialEvents(BuildContext context) {
    try {
      final feedBloc = context.read<FeedBloc>();
      if (feedBloc.state is FeedInitial) {
        feedBloc.add(FeedRequested());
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
