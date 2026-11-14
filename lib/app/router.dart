import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:limlit_new/core/utils/deferred_widget.dart';
import 'package:limlit_new/modules/admin/middleware/admin_middleware.dart';
import 'package:limlit_new/modules/admin/ui/supper_admin_page.dart' deferred as supper_admin;
import 'package:limlit_new/modules/admin/ui/school_admin_page.dart' deferred as school_admin;
import 'package:limlit_new/modules/auth/ui/email_verification_page.dart';
import 'package:limlit_new/modules/auth/ui/forgot_password_page.dart';
import 'package:limlit_new/modules/auth/ui/reset_password_page.dart';
import 'package:limlit_new/modules/auth/ui/login_page.dart';
import 'package:limlit_new/modules/auth/ui/registration_page.dart';
import 'package:limlit_new/modules/auth/ui/welcome_page.dart';
import 'package:limlit_new/modules/auth/ui/legal_pages.dart';
import 'package:limlit_new/modules/social/posts/poll/ui/poll_create_page.dart' deferred as poll_create;
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart' deferred as create_post;
import 'package:limlit_new/modules/social/feed/ui/feed_page.dart' deferred as feed;
import 'package:limlit_new/modules/social/connections/follower/ui/follower_list_page.dart' deferred as follower_list;
import 'package:limlit_new/modules/social/connections/friend/ui/friend_list_page.dart' deferred as friend_list;
import 'package:limlit_new/modules/social/connections/friend/ui/friend_request_page.dart' deferred as friend_request;
import 'package:limlit_new/modules/social/connections/friend/ui/friends_page.dart' deferred as friends;
import 'package:limlit_new/modules/social/connections/friend/ui/friends_suggestion_page.dart' deferred as friends_suggestion;
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart' deferred as profile;
import 'package:limlit_new/modules/social/profiles/ui/verification/profile_verification_page.dart' deferred as profile_verification;

export 'package:limlit_new/core/utils/deferred_widget.dart';

class AppRoutes {
  static final routes = {
    '/welcome': (_) => const WelcomePage(),
    '/login': (_) => LoginPage(),
    '/logout': (_) => LoginPage(),
    '/privacy': (_) => const PrivacyPolicyPage(),
    '/terms': (_) => const TermsOfServicePage(),
    '/support': (_) => const SupportPage(),
    '/register': (_) => RegisterPage(),
    '/email_verification': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final email = args != null && args.containsKey('email')
          ? args['email'] as String
          : '';
      final token = args != null && args.containsKey('registrationToken')
          ? args['registrationToken'] as String?
          : null;
      return EmailVerificationPage(email: email, registrationToken: token);
    },
    '/forgot_password': (_) => ForgotPasswordPage(),
    '/reset_password': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final email = args != null && args.containsKey('email')
          ? args['email'] as String
          : '';
      final verificationCode = args != null && args.containsKey('verificationCode')
          ? args['verificationCode'] as String
          : '';
      return ResetPasswordPage(email: email, verificationCode: verificationCode);
    },

    '/create_post': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;

      return DeferredWidget(
        loader: create_post.loadLibrary,
        builder: () => create_post.CreatePostPage(
          userName: args?['userName'] ?? '',
          userAvatarUrl: args?['userAvatarUrl'],
        ),
      );
    },
    '/create_poll': (_) => DeferredWidget(
      loader: poll_create.loadLibrary,
      builder: () => poll_create.PollCreatePage(),
    ),
    '/friends': (_) => DeferredWidget(
      loader: friends.loadLibrary,
      builder: () => friends.FriendsPage(),
    ),
    '/home': (_) => DeferredWidget(
      loader: feed.loadLibrary,
      builder: () => feed.FeedPage(),
    ),
    '/suggestions': (_) => DeferredWidget(
      loader: friends_suggestion.loadLibrary,
      builder: () => friends_suggestion.FriendSuggestionsPage(),
    ),
    '/friend_list': (_) => DeferredWidget(
      loader: friend_list.loadLibrary,
      builder: () => friend_list.FriendListPage(),
    ),
    '/friend_requests': (_) => DeferredWidget(
      loader: friend_request.loadLibrary,
      builder: () => friend_request.FriendRequestPage(),
    ),
    '/profile': (_) => DeferredWidget(
      loader: profile.loadLibrary,
      builder: () => profile.ProfilePage(),
    ),
    '/profile_verification': (_) => DeferredWidget(
      loader: profile_verification.loadLibrary,
      builder: () => profile_verification.ProfileVerificationPage(),
    ),
    '/followers': (context) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final userId = args != null && args.containsKey('userId')
          ? args['userId'] as String
          : '';
      final fullName = args != null && args.containsKey('fullName')
          ? args['fullName'] as String
          : '';
      final username = args != null && args.containsKey('username')
          ? args['username'] as String
          : '';
      return DeferredWidget(
        loader: follower_list.loadLibrary,
        builder: () => follower_list.FollowerListPage(
          userId: userId,
          fullName: fullName,
          username: username,
        ),
      );
    },
  };

  static final getPages = [
    GetPage(
      name: '/super_admin',
      page: () => DeferredWidget(
        loader: supper_admin.loadLibrary,
        builder: () => supper_admin.SupperAdminPage(),
      ),
      middlewares: [AdminMiddleware()],
    ),
    GetPage(
      name: '/supper_admin',
      page: () => DeferredWidget(
        loader: supper_admin.loadLibrary,
        builder: () => supper_admin.SupperAdminPage(),
      ),
      middlewares: [AdminMiddleware()],
    ),
    GetPage(
      name: '/admin',
      page: () => DeferredWidget(
        loader: school_admin.loadLibrary,
        builder: () => school_admin.SchoolAdminPage(),
      ),
      middlewares: [AdminMiddleware()],
    ),
    GetPage(
      name: '/school_admin',
      page: () => DeferredWidget(
        loader: school_admin.loadLibrary,
        builder: () => school_admin.SchoolAdminPage(),
      ),
      middlewares: [AdminMiddleware()],
    ),
  ];
}
