import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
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

final getIt = GetIt.instance;

Future<void> setupDI() async {
  const baseUrl = "http://localhost:8080/api";

  getIt.registerSingleton<ApiClient>(ApiClient(baseUrl));

  final secureStorage = const FlutterSecureStorage();

  getIt.registerSingleton<FlutterSecureStorage>(secureStorage);

  getIt.registerLazySingleton<SplashLocalDataSource>(
    () => SplashLocalDataSourceImpl(getIt()),
  );

  getIt.registerLazySingleton<SplashRepository>(
    () => SplashRepositoryImpl(getIt()),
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
  apiClient.getRefreshToken = () => authLocal.getRefreshToken();
  apiClient.onTokenRefreshed = (accessToken, refreshToken) async {
    if (accessToken.isEmpty) {
      print("⚠️ Refreshed token is empty. Clearing local auth details...");
      await authLocal.clearAll();
    } else {
      print("💾 Saving refreshed access token and refresh token...");
      await authLocal.saveToken(accessToken);
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await authLocal.saveRefreshToken(refreshToken);
      }
    }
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
