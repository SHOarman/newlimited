import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart' hide FetchFriendsData;
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/core/config/env.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/data/auth_remote_ds.dart';
import 'package:limlit_new/modules/auth/data/auth_repo_impl.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/modules/social/comments/bloc/comment_bloc.dart';
import 'package:limlit_new/modules/social/comments/data/comment_remote_ds.dart';
import 'package:limlit_new/modules/social/comments/data/comment_repo_impl.dart';
import 'package:limlit_new/modules/social/comments/domain/comment_repository.dart';
import 'package:limlit_new/modules/social/posts/create/bloc/create_post_bloc.dart';
import 'package:limlit_new/modules/social/posts/create/data/create_post_remote_data_source.dart';
import 'package:limlit_new/modules/social/posts/create/data/create_post_repo_impl.dart';
import 'package:limlit_new/modules/social/posts/create/domain/create_post_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/data/feed_remote_datasource.dart';
import 'package:limlit_new/modules/social/feed/data/feed_repository_impl.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_bloc.dart';
import 'package:limlit_new/modules/social/connections/follower/data/follower_remote_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/data/follower_repo_impl.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/data/friend_local_ds.dart';
import 'package:limlit_new/modules/social/connections/friend/data/friend_repo_impl.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/profile_remote_ds.dart';
import 'package:limlit_new/modules/social/profiles/data/profile_repo_impl.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_bloc.dart';
import 'package:limlit_new/modules/social/reports/data/report_remote_ds.dart';
import 'package:limlit_new/modules/social/reports/data/report_repo_impl.dart';
import 'package:limlit_new/modules/social/reports/domain/report_repository.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/data/saved_posts_remote_ds.dart';
import 'package:limlit_new/modules/social/saved/data/saved_posts_repo_impl.dart';
import 'package:limlit_new/modules/social/saved/domain/saved_repository.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_bloc.dart';
import 'package:limlit_new/modules/social/sound/data/sound_remote_datasource.dart';
import 'package:limlit_new/modules/social/sound/data/sound_repository_impl.dart';
import 'package:limlit_new/modules/social/sound/domain/sound_repository.dart';
import 'package:limlit_new/modules/onboarding/splash/bloc/splash_bloc.dart';
import 'package:limlit_new/modules/onboarding/splash/data/splash_local_ds.dart';
import 'package:limlit_new/modules/onboarding/splash/data/splash_repo_impl.dart';
import 'package:limlit_new/modules/onboarding/splash/domain/splash_repository.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_block.dart';
import 'package:limlit_new/modules/social/stories/data/database/story_remote_ds.dart';
import 'package:limlit_new/modules/social/stories/data/story_repo_impl.dart';
import 'package:limlit_new/modules/social/stories/domain/story_repository.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/database/highlight_remote_ds.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/hightlight_repo_impl.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/data/group_remote_datasource.dart';
import 'package:limlit_new/modules/social/groups/data/group_repository_impl.dart';
import 'package:limlit_new/modules/social/groups/domain/group_repository.dart';
import 'package:limlit_new/modules/social/notifications/notification_badge_controller.dart';

final getIt = GetIt.instance;
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
void Function(String location)? appGoToRoute;

/// Clears cached user/session state across global BLoCs on logout, 401 expiry,
/// or fresh login. When [loadFreshData] is true, immediately dispatches fresh
/// Feed, Profile, and Friends fetches for the newly authenticated account.
void resetUserSessionState(
  BuildContext? context, {
  bool loadFreshData = false,
}) {
  ProfileBloc.clearCache();
  NotificationBadgeController.instance.reset();
  if (loadFreshData) {
    NotificationBadgeController.instance.startPolling();
  }
  final targetContext = context ?? appNavigatorKey.currentContext;
  if (targetContext == null || !targetContext.mounted) return;

  try {
    final feedBloc = targetContext.read<FeedBloc>();
    feedBloc.add(ResetFeedRequested());
    if (loadFreshData) {
      feedBloc.add(FeedRequested(forceRefresh: true));
    }
  } catch (_) {}

  try {
    final profileBloc = targetContext.read<ProfileBloc>();
    profileBloc.add(ResetProfileRequested());
    if (loadFreshData) {
      profileBloc.add(FetchProfileData(forceRefresh: true));
    }
  } catch (_) {}

  try {
    final friendsBloc = targetContext.read<FriendsBloc>();
    friendsBloc.add(ResetFriendsRequested());
    if (loadFreshData) {
      friendsBloc.add(FetchFriendsData());
    }
  } catch (_) {}
}

String _formatSuspensionDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final dt = DateTime.tryParse(raw.trim());
  if (dt == null || dt.year <= 1) return '';
  return DateFormat('MMM dd, yyyy • hh:mm a').format(dt.toLocal());
}

Future<void> setupDI() async {
  getIt.registerSingleton<ApiClient>(ApiClient(Env.apiBaseUrl));

  final secureStorage = const FlutterSecureStorage();

  getIt.registerSingleton<FlutterSecureStorage>(secureStorage);

  getIt.registerLazySingleton<SplashLocalDataSource>(
    () => SplashLocalDataSourceImpl(getIt()),
  );

  getIt.registerLazySingleton<SplashRepository>(
    () => SplashRepositoryImpl(getIt(), apiClient: getIt()),
  );

  getIt.registerFactory(() => SplashBloc(getIt()));


  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(getIt()),
  );

  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSource(getIt()),
  );

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt(), getIt()),
  );

  // Configure token refresh callbacks for ApiClient
  final apiClient = getIt<ApiClient>();
  final authLocal = getIt<AuthLocalDataSource>();
  apiClient.getCurrentAccessToken = () => authLocal.cachedToken;
  apiClient.getRefreshToken = () => authLocal.getRefreshToken();
  apiClient.onTokenRefreshed = (accessToken, refreshToken) async {
    if (accessToken.isEmpty) {
      print("⚠️ Refreshed token is empty. Clearing local auth details...");
      await authLocal.clearAll();
      resetUserSessionState(appNavigatorKey.currentContext);
      if (appGoToRoute != null) {
        appGoToRoute!('/login');
      }
    } else {
      print("💾 Saving refreshed access token and refresh token...");
      await authLocal.saveToken(accessToken);
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await authLocal.saveRefreshToken(refreshToken);
      }
    }
  };
  apiClient.onAccountSuspended = ({
    required String reason,
    String? suspendedUntil,
    required bool isLoginAttempt,
  }) async {
    await authLocal.clearAll();
    ProfileBloc.clearCache();

    if (isLoginAttempt) {
      return;
    }

    final trimmedReason = reason.trim();
    final message = trimmedReason.isEmpty
        ? 'Account suspended'
        : (trimmedReason.toLowerCase().startsWith('account suspended')
            ? trimmedReason
            : 'Account suspended: $trimmedReason');
    final formattedUntil = _formatSuspensionDate(suspendedUntil);

    resetUserSessionState(appNavigatorKey.currentContext);

    try {
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_LONG,
      );
    } catch (_) {}

    if (appGoToRoute != null) {
      appGoToRoute!('/login');
    } else {
      appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dialogContext = appNavigatorKey.currentState?.overlay?.context;
      if (dialogContext == null || !dialogContext.mounted) return;
      showDialog<void>(
        context: dialogContext,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.all(22),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFFDC2626),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.block_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Account Suspended',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  trimmedReason.isNotEmpty
                      ? 'Reason: $trimmedReason'
                      : 'Your account has been suspended by an administrator.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
              if (formattedUntil.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Suspended until: $formattedUntil',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF50083),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  };

  getIt.registerFactory(() => AuthBloc(getIt()));

  getIt.registerFactory(() => FeedBloc(getIt()));

  getIt.registerLazySingleton<FeedRemoteDatasource>(
    () => FeedRemoteDatasource(getIt()),
  );

  getIt.registerLazySingleton<FeedRepositoryImpl>(
    () =>
        FeedRepositoryImpl(remoteDatasource: getIt(), localDataSource: getIt()),
  );

  getIt.registerLazySingleton<FeedRepository>(
    () =>
        FeedRepositoryImpl(remoteDatasource: getIt(), localDataSource: getIt()),
  );

  getIt.registerFactory(() => FriendsBloc(getIt()));

  getIt.registerLazySingleton<FriendRepoImpl>(
    () => FriendRepoImpl(localDataSource: getIt(), friendLocalDs: getIt()),
  );

  getIt.registerLazySingleton<FriendLocalDs>(() => FriendLocalDs(getIt()));

  getIt.registerLazySingleton<FriendRepository>(
    () => FriendRepoImpl(localDataSource: getIt(), friendLocalDs: getIt()),
  );

  getIt.registerFactory(() => CreatePostBloc(getIt()));

  getIt.registerLazySingleton<CreatePostRepository>(
    () =>
        CreatePostRepoImpl(remoteDataSource: getIt(), localDataSource: getIt()),
  );

  getIt.registerLazySingleton<CreatePostRemoteDataSource>(
    () => CreatePostRemoteDataSource(apiClient: getIt()),
  );

  getIt.registerFactory(() => ProfileBloc(getIt()));

  getIt.registerLazySingleton<ProfileRepository>(
    () => ProfileRepoImpl(localDataSource: getIt(), remoteDs: getIt()),
  );

  getIt.registerLazySingleton<ProfileRemoteDs>(() => ProfileRemoteDs(getIt()));

  getIt.registerFactory(() => FollowerBloc(getIt()));

  getIt.registerLazySingleton<FollowerRepository>(
    () => FollowerRepoImpl(localDataSource: getIt(), remoteDS: getIt()),
  );

  getIt.registerLazySingleton<FollowerRemoteDS>(
    () => FollowerRemoteDS(getIt()),
  );

  getIt.registerFactory(() => StoryBloc(getIt()));

  getIt.registerLazySingleton<StoryRepository>(
    () => StoryRepoImpl(localDataSource: getIt(), remoteDataSource: getIt()),
  );

  getIt.registerLazySingleton<StoryRemoteDataSource>(
    () => StoryRemoteDataSource(getIt()),
  );

  getIt.registerFactory(() => CommentBloc(getIt()));

  getIt.registerLazySingleton<CommentRepository>(
    () => CommentRepoImpl(remoteDs: getIt(), localDataSource: getIt()),
  );

  getIt.registerLazySingleton(() => CommentRemoteDs(getIt()));

  getIt.registerFactory(() => HighlightBloc(getIt()));

  getIt.registerLazySingleton<HighlightRepository>(
    () => HighlightRepositoryImpl(
      localDataSource: getIt(),
      remoteDataSource: getIt(),
    ),
  );

  getIt.registerLazySingleton<HighlightRemoteDataSource>(
    () => HighlightRemoteDataSource(getIt()),
  );

  getIt.registerFactory(() => ReportBloc(getIt()));

  getIt.registerLazySingleton<ReportRepository>(
    () => ReportRepoImpl(getIt(), getIt()),
  );
  getIt.registerLazySingleton<ReportRemoteDs>(() => ReportRemoteDs(getIt()));

  getIt.registerFactory(() => SoundBloc(getIt()));
  // Inside di.dart
  getIt.registerLazySingleton<SoundRepository>(
    () => SoundRepositoryImpl(getIt(), getIt()),
  );

  getIt.registerLazySingleton<SoundRemoteDatasource>(
    () => SoundRemoteDatasource(apiClient: getIt()),
  );

  getIt.registerLazySingleton<SavedPostsRemoteDs>(
    () => SavedPostsRemoteDs(getIt()),
  );
  getIt.registerFactory<SavedPostsBloc>(() => SavedPostsBloc(getIt()));
  getIt.registerLazySingleton<SavedPostsRepository>(
    () => SavedPostsRepoImpl(getIt(), getIt()),
  );

  // Group DI
  getIt.registerFactory(() => GroupBloc(getIt()));
  getIt.registerLazySingleton<GroupRepository>(
    () => GroupRepositoryImpl(remoteDataSource: getIt(), localDataSource: getIt()),
  );
  getIt.registerLazySingleton<GroupRemoteDataSource>(
    () => GroupRemoteDataSource(getIt()),
  );

  await getIt<AuthLocalDataSource>().initCache();
}
