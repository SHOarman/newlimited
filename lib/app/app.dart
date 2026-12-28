import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_bloc.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_event.dart';
import 'package:limlit_new/modules/onboarding/splash/ui/splash_page.dart';

import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';

import '../modules/social/profiles/bloc/profile_event.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SplashBloc>(
          create: (_) => getIt<SplashBloc>()..add(SplashStarted()),
        ),
        BlocProvider<AuthBloc>(create: (_) => getIt<AuthBloc>()),
        BlocProvider<FeedBloc>(
          create: (_) => getIt<FeedBloc>(),
        ),
        BlocProvider<FriendsBloc>(
          create: (_) => getIt<FriendsBloc>(),
        ),
        BlocProvider<ProfileBloc>(
          create: (_) => getIt<ProfileBloc>()..add(FetchProfileData()),
        ),
        BlocProvider<SavedPostsBloc>(
          create: (_) => getIt<SavedPostsBloc>(),
        ),
        BlocProvider<GroupBloc>(
          create: (_) => getIt<GroupBloc>(),
        ),
      ],
      child: GetMaterialApp(
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'Inter',
          primaryColor: const Color(0xfff50083),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0.5,
            iconTheme: IconThemeData(color: Color(0xfff50083)),
          ),
        ),
        home: const SplashPage(),
        routes: AppRoutes.routes,
        getPages: AppRoutes.getPages,
      ),
    );
  }
}
