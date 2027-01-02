import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/deferred_widget.dart';
import 'package:limlit_new/modules/admin/ui/school_admin_page.dart' deferred as school_admin;
import 'package:limlit_new/modules/admin/ui/supper_admin_page.dart' deferred as supper_admin;
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:limlit_new/modules/auth/ui/email_verification_page.dart';
import 'package:limlit_new/modules/auth/ui/forgot_password_page.dart';
import 'package:limlit_new/modules/auth/ui/google_auth_callback_page.dart';
import 'package:limlit_new/modules/auth/ui/legal_pages.dart';
import 'package:limlit_new/modules/auth/ui/login_page.dart';
import 'package:limlit_new/modules/auth/ui/login_two_factor_page.dart';
import 'package:limlit_new/modules/auth/ui/registration_page.dart';
import 'package:limlit_new/modules/auth/ui/reset_password_page.dart';
import 'package:limlit_new/modules/auth/ui/welcome_page.dart';
import 'package:limlit_new/modules/onboarding/splash/ui/splash_page.dart';
import 'package:limlit_new/modules/social/connections/follower/ui/follower_list_page.dart' deferred as follower_list;
import 'package:limlit_new/modules/social/connections/friend/ui/friend_list_page.dart' deferred as friend_list;
import 'package:limlit_new/modules/social/connections/friend/ui/friend_request_page.dart' deferred as friend_request;
import 'package:limlit_new/modules/social/connections/friend/ui/friends_page.dart' deferred as friends_lib;
import 'package:limlit_new/modules/social/connections/friend/ui/friends_suggestion_page.dart' deferred as friends_suggestion;
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/reels_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/hashtag_posts_page.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_details_page.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/groups/ui/create_group_page.dart';
import 'package:limlit_new/modules/social/groups/ui/edit_group_page.dart';
import 'package:limlit_new/modules/social/groups/ui/group_detail_page.dart';
import 'package:limlit_new/modules/social/groups/ui/group_member_posts_page.dart';
import 'package:limlit_new/modules/social/groups/ui/groups_list_page.dart';
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart' deferred as create_post;
import 'package:limlit_new/modules/social/posts/poll/ui/poll_create_page.dart' deferred as poll_create;
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/ui/edit/edit_profile_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart' deferred as profile_lib;
import 'package:limlit_new/modules/social/profiles/ui/profile_reviews_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_viewers_page.dart';
import 'package:limlit_new/modules/social/profiles/ui/verification/profile_verification_page.dart' deferred as profile_verification;
import 'package:limlit_new/modules/social/reports/ui/report_list_page.dart';
import 'package:limlit_new/modules/social/reports/ui/report_user_page.dart';
import 'package:limlit_new/modules/social/moderation/block/ui/blocked_users_page.dart';
import 'package:limlit_new/modules/social/notifications/ui/notifications_page.dart';
import 'package:limlit_new/modules/social/saved/ui/saved_posts_page.dart';
import 'package:limlit_new/modules/social/search/ui/search_page.dart';
import 'package:limlit_new/modules/social/stories/create_stories_page.dart';
import 'package:limlit_new/shared/widgets/app_shell.dart';

export 'package:limlit_new/core/utils/deferred_widget.dart';

class AppRoutes {
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String loginTwoFactor = '/login/two-factor';
  static const String googleAuthCallback = '/auth/google/callback';
  static const String logout = '/logout';
  static const String register = '/register';
  static const String emailVerification = '/email_verification';
  static const String forgotPassword = '/forgot_password';
  static const String resetPassword = '/reset_password';
  static const String privacy = '/privacy';
  static const String terms = '/terms';
  static const String support = '/support';

  static const String home = '/home';
  static const String clips = '/clips';
  static const String reels = '/reels';
  static const String school = '/school';
  static const String jobs = '/jobs';
  static const String aiAssistant = '/ai-assistant';
  static const String groups = '/groups';
  static const String createGroup = '/groups/create';
  static const String saved = '/saved';
  static const String search = '/search';
  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String friends = '/friends';
  static const String suggestions = '/suggestions';
  static const String friendList = '/friend_list';
  static const String friendRequests = '/friend_requests';
  static const String followers = '/followers';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String profileReviews = '/profile/reviews';
  static const String profileVerification = '/profile_verification';
  static const String reports = '/reports';
  static const String blockedUsers = '/blocked-users';
  static const String createPost = '/create_post';
  static const String createPoll = '/create_poll';
  static const String createStory = '/create_story';
  static const String superAdmin = '/super_admin';
  static const String admin = '/admin';

  static String webTabPath(int index) {
    switch (index) {
      case 0:
        return home;
      case 1:
        return clips;
      case 2:
        return school;
      case 3:
        return jobs;
      case 4:
        return aiAssistant;
      case 5:
        return groups;
      case 6:
        return saved;
      case 7:
        return settings;
      case 8:
        return superAdmin;
      case 9:
        return admin;
      default:
        return home;
    }
  }

  static String superAdminSectionSlug(String sectionName) {
    switch (sectionName.trim().toLowerCase()) {
      case 'overview':
        return 'overview';
      case 'review reports':
      case 'review-reports':
        return 'review-reports';
      case 'profile verification':
      case 'profile-verification':
        return 'profile-verification';
      case 'user reports':
      case 'user-reports':
        return 'user-reports';
      case 'user management':
      case 'user-management':
        return 'user-management';
      case 'products':
        return 'products';
      case 'roles':
        return 'roles';
      default:
        return 'review-reports';
    }
  }

  static String superAdminSectionFromSlug(String? slug) {
    switch ((slug ?? '').trim().toLowerCase()) {
      case 'overview':
        return 'Overview';
      case 'review-reports':
      case 'review reports':
        return 'Review Reports';
      case 'profile-verification':
      case 'profile verification':
        return 'Profile Verification';
      case 'user-reports':
      case 'user reports':
        return 'User Reports';
      case 'user-management':
      case 'user management':
        return 'User Management';
      case 'products':
        return 'Products';
      case 'roles':
        return 'Roles';
      default:
        return 'Review Reports';
    }
  }

  static String superAdminSectionPath(String sectionName) =>
      '$superAdmin/${superAdminSectionSlug(sectionName)}';

  static String profilePath(String userId, {String? focusPostId}) {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return profile;
    final base = '$profile/${Uri.encodeComponent(cleanId)}';
    if (focusPostId != null && focusPostId.trim().isNotEmpty) {
      return '$base?postId=${Uri.encodeQueryComponent(focusPostId.trim())}';
    }
    return base;
  }

  static String profileViewersPath(String profileId, {String? userName}) {
    final base = '$profile/${Uri.encodeComponent(profileId.trim())}/viewers';
    if (userName != null && userName.trim().isNotEmpty) {
      return '$base?name=${Uri.encodeQueryComponent(userName.trim())}';
    }
    return base;
  }

  static String followersPath(
    String userId, {
    String? fullName,
    String? username,
    int initialIndex = 0,
  }) {
    final query = <String, String>{
      if (fullName != null && fullName.trim().isNotEmpty)
        'fullName': fullName.trim(),
      if (username != null && username.trim().isNotEmpty)
        'username': username.trim(),
      if (initialIndex != 0) 'tab': initialIndex.toString(),
    };
    return Uri(
      path: '$profile/${Uri.encodeComponent(userId.trim())}/followers',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static String groupPath(String groupId) =>
      '$groups/${Uri.encodeComponent(groupId.trim())}';

  static String editGroupPath(String groupId) =>
      '$groups/${Uri.encodeComponent(groupId.trim())}/edit';

  static String groupMemberPostsPath(
    String groupId,
    String userId, {
    String? groupName,
    String? initialName,
    String? initialAvatar,
  }) {
    final query = <String, String>{
      if (groupName != null && groupName.trim().isNotEmpty)
        'groupName': groupName.trim(),
      if (initialName != null && initialName.trim().isNotEmpty)
        'name': initialName.trim(),
      if (initialAvatar != null && initialAvatar.trim().isNotEmpty)
        'avatar': initialAvatar.trim(),
    };
    return Uri(
      path:
          '$groups/${Uri.encodeComponent(groupId.trim())}/members/${Uri.encodeComponent(userId.trim())}',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static String savedPath(String userId) =>
      userId.trim().isEmpty ? saved : '$saved/${Uri.encodeComponent(userId.trim())}';

  static String searchPath({String? query, String? type}) {
    final cleanQuery = (query ?? '').trim();
    final cleanType = (type ?? '').trim().toLowerCase();
    final params = <String, String>{
      if (cleanQuery.isNotEmpty) 'q': cleanQuery,
      if (cleanType.isNotEmpty && cleanType != 'all') 'type': cleanType,
    };
    return Uri(
      path: search,
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  static String hashtagPath(String tag) {
    final clean = tag.trim().replaceFirst(RegExp(r'^#+'), '');
    return '/hashtag/${Uri.encodeComponent(clean)}';
  }

  static String postPath(String postId) =>
      '/post/${Uri.encodeComponent(postId.trim())}';

  static String reportUserPath(String userId) =>
      '$reports/create/${Uri.encodeComponent(userId.trim())}';

  static const Set<String> _publicPaths = {
    splash,
    welcome,
    login,
    loginTwoFactor,
    googleAuthCallback,
    logout,
    register,
    emailVerification,
    forgotPassword,
    resetPassword,
    privacy,
    terms,
    support,
  };

  static int _parseHomeTab(String? rawTab) {
    switch ((rawTab ?? '').trim().toLowerCase()) {
      case 'reels':
      case 'clips':
      case '1':
        return 1;
      case 'school':
      case '2':
        return 2;
      case 'jobs':
      case '3':
        return 3;
      case 'ai':
      case '4':
        return 4;
      case 'groups':
      case 'menu':
      case '5':
        return 5;
      case 'saved':
      case '6':
        return 6;
      case 'settings':
      case '7':
        return 7;
      case 'super_admin':
      case '8':
        return 8;
      case 'admin':
      case '9':
        return 9;
      default:
        return 0;
    }
  }

  static final GoRouter router = GoRouter(
    navigatorKey: appNavigatorKey,
    initialLocation: splash,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final token = getIt<AuthLocalDataSource>().cachedToken;
      final isLoggedIn = token != null && token.isNotEmpty;

      // Support Google OAuth Web callback landed on path URL (without `#`)
      if (kIsWeb &&
          loc != googleAuthCallback &&
          Uri.base.path == googleAuthCallback) {
        final code = Uri.base.queryParameters['code']?.trim() ?? '';
        final error = Uri.base.queryParameters['error']?.trim() ?? '';
        if ((code.isNotEmpty && !GoogleAuthCallbackPage.hasHandledCode(code)) ||
            error.isNotEmpty) {
          return Uri(
            path: googleAuthCallback,
            queryParameters: {
              if (code.isNotEmpty) 'code': code,
              if (error.isNotEmpty) 'error': error,
            },
          ).toString();
        }
      }

      if (loc == logout) {
        return login;
      }

      if (kIsWeb && loc == welcome) {
        return isLoggedIn ? home : login;
      }

      if (!isLoggedIn && !_publicPaths.contains(loc)) {
        return kIsWeb ? login : welcome;
      }

      if (isLoggedIn && (loc == login || loc == welcome)) {
        return home;
      }

      return null;
    },
    routes: [
      // Onboarding & Auth
      GoRoute(
        path: splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: welcome,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: login,
        builder: (context, state) => LoginPage(),
      ),
      GoRoute(
        path: loginTwoFactor,
        builder: (context, state) {
          if (state.extra is TwoFactorChallenge) {
            return LoginTwoFactorPage(
              challenge: state.extra as TwoFactorChallenge,
            );
          }
          final extraMap = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final challenge = TwoFactorChallenge(
            challengeToken: (extraMap['challenge_token'] ??
                    state.uri.queryParameters['challenge_token'] ??
                    '')
                .toString(),
            email: (extraMap['email'] ??
                    state.uri.queryParameters['email'] ??
                    '')
                .toString(),
            maskedEmail: (extraMap['masked_email'] ??
                    state.uri.queryParameters['masked_email'] ??
                    '')
                .toString(),
          );
          if (!challenge.isValid) {
            return LoginPage();
          }
          return LoginTwoFactorPage(challenge: challenge);
        },
      ),
      GoRoute(
        path: googleAuthCallback,
        builder: (context, state) {
          final code = state.uri.queryParameters['code'] ??
              (kIsWeb ? (Uri.base.queryParameters['code'] ?? '') : '');
          final error = state.uri.queryParameters['error'] ??
              (kIsWeb ? Uri.base.queryParameters['error'] : null);
          return GoogleAuthCallbackPage(code: code, error: error);
        },
      ),
      GoRoute(
        path: logout,
        redirect: (_, __) => login,
      ),
      GoRoute(
        path: register,
        builder: (context, state) => RegisterPage(),
      ),
      GoRoute(
        path: emailVerification,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final email = (extra['email'] ??
                  state.uri.queryParameters['email'] ??
                  '')
              .toString();
          final token = (extra['registrationToken'] ??
                  state.uri.queryParameters['registrationToken'])
              ?.toString();
          return EmailVerificationPage(
            email: email,
            registrationToken: token,
          );
        },
      ),
      GoRoute(
        path: forgotPassword,
        builder: (context, state) => ForgotPasswordPage(),
      ),
      GoRoute(
        path: resetPassword,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final email = (extra['email'] ??
                  state.uri.queryParameters['email'] ??
                  '')
              .toString();
          final code = (extra['verificationCode'] ??
                  state.uri.queryParameters['verificationCode'] ??
                  '')
              .toString();
          return ResetPasswordPage(
            email: email,
            verificationCode: code,
          );
        },
      ),
      GoRoute(
        path: privacy,
        builder: (context, state) => const PrivacyPolicyPage(),
      ),
      GoRoute(
        path: terms,
        builder: (context, state) => const TermsOfServicePage(),
      ),
      GoRoute(
        path: support,
        builder: (context, state) => const SupportPage(),
      ),

      // Main Shell & Web Tabs (persistent AppShell with zero-flicker URL sync)
      GoRoute(
        path: home,
        pageBuilder: (context, state) {
          final tabIdx = _parseHomeTab(state.uri.queryParameters['tab']);
          return NoTransitionPage<void>(
            key: const ValueKey('app_shell_root'),
            child: AppShell(initialIndex: tabIdx),
          );
        },
      ),
      GoRoute(
        path: '/feed',
        redirect: (_, __) => home,
      ),
      GoRoute(
        path: clips,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          key: ValueKey('app_shell_root'),
          child: AppShell(initialIndex: 1),
        ),
      ),
      GoRoute(
        path: school,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          key: ValueKey('app_shell_root'),
          child: AppShell(initialIndex: 2),
        ),
      ),
      GoRoute(
        path: jobs,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          key: ValueKey('app_shell_root'),
          child: AppShell(initialIndex: 3),
        ),
      ),
      GoRoute(
        path: aiAssistant,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          key: ValueKey('app_shell_root'),
          child: AppShell(initialIndex: 4),
        ),
      ),
      GoRoute(
        path: settings,
        pageBuilder: (context, state) => const NoTransitionPage<void>(
          key: ValueKey('app_shell_root'),
          child: AppShell(initialIndex: 7),
        ),
      ),
      GoRoute(
        path: reels,
        pageBuilder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final videoPosts = extra?['videoPosts'] as List<PostModel>?;
          final initialIndex = extra?['initialIndex'] as int?;
          final feedBloc = extra?['feedBloc'] as FeedBloc?;
          if (videoPosts != null) {
            final page = ReelsPage(
              videoPosts: videoPosts,
              initialIndex: initialIndex,
            );
            return MaterialPage<void>(
              key: state.pageKey,
              child: feedBloc != null
                  ? BlocProvider<FeedBloc>.value(value: feedBloc, child: page)
                  : page,
            );
          }
          return const NoTransitionPage<void>(
            key: ValueKey('app_shell_root'),
            child: AppShell(initialIndex: 1),
          );
        },
      ),

      // Groups (Web desktop stays in persistent AppShell; Mobile pushes standalone)
      GoRoute(
        path: groups,
        pageBuilder: (context, state) {
          if (MediaQuery.sizeOf(context).width >= 900) {
            return const NoTransitionPage<void>(
              key: ValueKey('app_shell_root'),
              child: AppShell(initialIndex: 5),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            child: BlocProvider<GroupBloc>(
              create: (_) => getIt<GroupBloc>(),
              child: const GroupsListPage(),
            ),
          );
        },
      ),
      GoRoute(
        path: createGroup,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final existingBloc = extra?['groupBloc'] as GroupBloc?;
          if (existingBloc != null) {
            return BlocProvider<GroupBloc>.value(
              value: existingBloc,
              child: CreateGroupPage(),
            );
          }
          return BlocProvider<GroupBloc>(
            create: (_) => getIt<GroupBloc>(),
            child: CreateGroupPage(),
          );
        },
      ),
      GoRoute(
        path: '$groups/:groupId/edit',
        builder: (context, state) {
          final groupId = state.pathParameters['groupId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final group = extra?['group'] as GroupModel? ??
              (state.extra is GroupModel
                  ? state.extra as GroupModel
                  : GroupModel(id: groupId));
          final existingBloc = extra?['groupBloc'] as GroupBloc?;
          if (existingBloc != null) {
            return BlocProvider<GroupBloc>.value(
              value: existingBloc,
              child: EditGroupPage(group: group),
            );
          }
          return BlocProvider<GroupBloc>(
            create: (_) => getIt<GroupBloc>(),
            child: EditGroupPage(group: group),
          );
        },
      ),
      GoRoute(
        path: '$groups/:groupId/members/:userId',
        builder: (context, state) {
          final groupId = state.pathParameters['groupId'] ?? '';
          final userId = state.pathParameters['userId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return GroupMemberPostsPage(
            groupId: groupId,
            groupName: (extra['groupName'] ??
                    state.uri.queryParameters['groupName'] ??
                    'Group')
                .toString(),
            userId: userId,
            initialName: (extra['initialName'] ??
                    state.uri.queryParameters['name'])
                ?.toString(),
            initialAvatar: (extra['initialAvatar'] ??
                    state.uri.queryParameters['avatar'])
                ?.toString(),
          );
        },
      ),
      GoRoute(
        path: '$groups/:groupId',
        builder: (context, state) {
          final groupId = state.pathParameters['groupId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final group = extra?['group'] as GroupModel? ??
              (state.extra is GroupModel
                  ? state.extra as GroupModel
                  : GroupModel(id: groupId));
          final existingBloc = extra?['groupBloc'] as GroupBloc?;
          if (existingBloc != null) {
            return BlocProvider<GroupBloc>.value(
              value: existingBloc,
              child: GroupDetailPage(group: group),
            );
          }
          return BlocProvider<GroupBloc>(
            create: (_) => getIt<GroupBloc>(),
            child: GroupDetailPage(group: group),
          );
        },
      ),

      // Saved Posts (Web desktop stays in persistent AppShell; Mobile pushes standalone)
      GoRoute(
        path: saved,
        pageBuilder: (context, state) {
          if (MediaQuery.sizeOf(context).width >= 900) {
            return const NoTransitionPage<void>(
              key: ValueKey('app_shell_root'),
              child: AppShell(initialIndex: 6),
            );
          }
          final userId = state.uri.queryParameters['userId'] ??
              getIt<AuthLocalDataSource>().getUserIdSync() ??
              '';
          return MaterialPage<void>(
            key: state.pageKey,
            child: SavedPostsPage(userId: userId),
          );
        },
      ),
      GoRoute(
        path: '$saved/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ??
              getIt<AuthLocalDataSource>().getUserIdSync() ??
              '';
          return SavedPostsPage(userId: userId);
        },
      ),

      // Profiles (Static sub-routes declared before :userId)
      GoRoute(
        path: profile,
        builder: (context, state) => DeferredWidget(
          loader: profile_lib.loadLibrary,
          builder: () => profile_lib.ProfilePage(),
        ),
      ),
      GoRoute(
        path: editProfile,
        builder: (context, state) {
          final user = state.extra is ProfileModel
              ? state.extra as ProfileModel
              : null;
          if (user != null) {
            return EditProfilePage(user: user);
          }
          return DeferredWidget(
            loader: profile_lib.loadLibrary,
            builder: () => profile_lib.ProfilePage(),
          );
        },
      ),
      GoRoute(
        path: profileReviews,
        builder: (context, state) {
          final user = state.extra is ProfileModel
              ? state.extra as ProfileModel
              : null;
          if (user != null) {
            return ProfileReviewsPage(user: user);
          }
          return DeferredWidget(
            loader: profile_lib.loadLibrary,
            builder: () => profile_lib.ProfilePage(),
          );
        },
      ),
      GoRoute(
        path: '$profile/:userId/viewers',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final userName = (extra['userName'] ??
                  state.uri.queryParameters['name'] ??
                  '')
              .toString();
          return ProfileViewersPage(
            profileId: userId,
            userName: userName,
          );
        },
      ),
      GoRoute(
        path: '$profile/:userId/followers',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final fullName = (extra['fullName'] ??
                  state.uri.queryParameters['fullName'] ??
                  '')
              .toString();
          final username = (extra['username'] ??
                  state.uri.queryParameters['username'] ??
                  '')
              .toString();
          final initialIndex = extra['initialIndex'] is int
              ? extra['initialIndex'] as int
              : (int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0);
          return DeferredWidget(
            loader: follower_list.loadLibrary,
            builder: () => follower_list.FollowerListPage(
              userId: userId,
              fullName: fullName,
              username: username,
              initialIndex: initialIndex,
            ),
          );
        },
      ),
      GoRoute(
        path: '$profile/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final focusPostId = (extra['focusPostId'] ??
                  state.uri.queryParameters['postId'])
              ?.toString();
          final focusPost = extra['focusPost'] as PostModel?;
          return DeferredWidget(
            loader: profile_lib.loadLibrary,
            builder: () => profile_lib.ProfilePage(
              userId: userId,
              focusPostId: focusPostId,
              focusPost: focusPost,
            ),
          );
        },
      ),
      GoRoute(
        path: notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: search,
        builder: (context, state) {
          final q = state.uri.queryParameters['q'] ?? '';
          final type = state.uri.queryParameters['type'] ?? 'all';
          return UnifiedSearchPage(
            initialQuery: q,
            initialType: type,
          );
        },
      ),
      GoRoute(
        path: profileVerification,
        builder: (context, state) => DeferredWidget(
          loader: profile_verification.loadLibrary,
          builder: () => profile_verification.ProfileVerificationPage(),
        ),
      ),

      // Connections
      GoRoute(
        path: friends,
        builder: (context, state) => DeferredWidget(
          loader: friends_lib.loadLibrary,
          builder: () => friends_lib.FriendsPage(),
        ),
      ),
      GoRoute(
        path: suggestions,
        builder: (context, state) => DeferredWidget(
          loader: friends_suggestion.loadLibrary,
          builder: () => friends_suggestion.FriendSuggestionsPage(),
        ),
      ),
      GoRoute(
        path: friendList,
        builder: (context, state) => DeferredWidget(
          loader: friend_list.loadLibrary,
          builder: () => friend_list.FriendListPage(),
        ),
      ),
      GoRoute(
        path: friendRequests,
        builder: (context, state) => DeferredWidget(
          loader: friend_request.loadLibrary,
          builder: () => friend_request.FriendRequestPage(),
        ),
      ),
      GoRoute(
        path: followers,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          final userId = (extra['userId'] ??
                  state.uri.queryParameters['userId'] ??
                  '')
              .toString();
          final fullName = (extra['fullName'] ??
                  state.uri.queryParameters['fullName'] ??
                  '')
              .toString();
          final username = (extra['username'] ??
                  state.uri.queryParameters['username'] ??
                  '')
              .toString();
          final initialIndex = extra['initialIndex'] is int
              ? extra['initialIndex'] as int
              : (int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0);
          return DeferredWidget(
            loader: follower_list.loadLibrary,
            builder: () => follower_list.FollowerListPage(
              userId: userId,
              fullName: fullName,
              username: username,
              initialIndex: initialIndex,
            ),
          );
        },
      ),

      // Posts, Hashtags & Stories
      GoRoute(
        path: '/post/:postId',
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final post = extra?['post'] as PostModel? ??
              (state.extra is PostModel ? state.extra as PostModel : null);
          final showComposer = extra?['showCommentComposer'] as bool? ?? true;
          final openComments = extra?['openComments'] as bool? ??
              (state.uri.queryParameters['openComments'] == 'true');
          final highlightCommentId = (extra?['highlightCommentId'] ??
                  state.uri.queryParameters['commentId'])
              ?.toString();
          final parentCommentId = (extra?['parentCommentId'] ??
                  state.uri.queryParameters['parentCommentId'])
              ?.toString();
          if (post != null) {
            return PostDetailsPage(
              post: post,
              showCommentComposer: showComposer,
              openComments: openComments,
              highlightCommentId: highlightCommentId,
              parentCommentId: parentCommentId,
            );
          }
          return const AppShell();
        },
      ),
      GoRoute(
        path: '/hashtag/:tag',
        builder: (context, state) {
          final rawTag = state.pathParameters['tag'] ?? '';
          final tag = rawTag.startsWith('#') ? rawTag : '#$rawTag';
          return HashtagPostsPage(hashtag: tag);
        },
      ),
      GoRoute(
        path: createPost,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return DeferredWidget(
            loader: create_post.loadLibrary,
            builder: () => create_post.CreatePostPage(
              userName: (extra['userName'] ?? '').toString(),
              userAvatarUrl: extra['userAvatarUrl']?.toString(),
              initialAudience: extra['initialAudience']?.toString(),
              initialVisibilityIds:
                  extra['initialVisibilityIds'] as List<String>?,
              groupName: extra['groupName']?.toString(),
              groupPrivacy: extra['groupPrivacy']?.toString(),
            ),
          );
        },
      ),
      GoRoute(
        path: createPoll,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return DeferredWidget(
            loader: poll_create.loadLibrary,
            builder: () => poll_create.PollCreatePage(
              userName: extra['userName']?.toString(),
              userProfilePic: extra['userProfilePic']?.toString(),
            ),
          );
        },
      ),
      GoRoute(
        path: createStory,
        builder: (context, state) => const CreateStoryPage(),
      ),

      // Reports
      GoRoute(
        path: reports,
        builder: (context, state) => const ReportListPage(),
      ),
      GoRoute(
        path: blockedUsers,
        builder: (context, state) => const BlockedUsersPage(),
      ),
      GoRoute(
        path: '$reports/create/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : const <String, dynamic>{};
          return ReportUserPage(
            reportedProfileId: userId,
            accessToken: (extra['accessToken'] ?? '').toString(),
            reportedUserName: extra['reportedUserName']?.toString(),
            editReportId: extra['editReportId']?.toString(),
            initialReason: extra['initialReason']?.toString(),
            initialDescription: extra['initialDescription']?.toString(),
          );
        },
      ),

      // Admin Dashboards (Persistent AppShell on Web desktop + section URLs)
      GoRoute(
        path: superAdmin,
        pageBuilder: (context, state) {
          if (MediaQuery.sizeOf(context).width >= 900) {
            return const NoTransitionPage<void>(
              key: ValueKey('app_shell_root'),
              child: AppShell(initialIndex: 8),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            child: DeferredWidget(
              loader: supper_admin.loadLibrary,
              builder: () => supper_admin.SupperAdminPage(),
            ),
          );
        },
      ),
      GoRoute(
        path: '$superAdmin/:section',
        pageBuilder: (context, state) {
          final sectionName =
              superAdminSectionFromSlug(state.pathParameters['section']);
          if (MediaQuery.sizeOf(context).width >= 900) {
            return NoTransitionPage<void>(
              key: const ValueKey('app_shell_root'),
              child: AppShell(
                initialIndex: 8,
                adminSection: sectionName,
              ),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            child: DeferredWidget(
              loader: supper_admin.loadLibrary,
              builder: () => supper_admin.SupperAdminPage(),
            ),
          );
        },
      ),
      GoRoute(
        path: '/supper_admin',
        redirect: (_, __) => superAdmin,
      ),
      GoRoute(
        path: admin,
        pageBuilder: (context, state) {
          if (MediaQuery.sizeOf(context).width >= 900) {
            return const NoTransitionPage<void>(
              key: ValueKey('app_shell_root'),
              child: AppShell(initialIndex: 9),
            );
          }
          return MaterialPage<void>(
            key: state.pageKey,
            child: DeferredWidget(
              loader: school_admin.loadLibrary,
              builder: () => school_admin.SchoolAdminPage(),
            ),
          );
        },
      ),
      GoRoute(
        path: '/school_admin',
        redirect: (_, __) => admin,
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFFF50083),
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(home);
            }
          },
        ),
        title: const Text(
          'Limlat',
          style: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.explore_outlined,
                size: 56,
                color: Color(0xFFF50083),
              ),
              const SizedBox(height: 14),
              const Text(
                'Page Coming Soon',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                state.uri.toString(),
                style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => context.go(home),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF50083),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
