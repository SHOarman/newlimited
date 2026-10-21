import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository repository;
  ProfileBloc(this.repository) : super(ProfileInitial()) {
    on<ChangeTab>((event, emit) {
      if (state is ProfileLoaded) {
        final currentState = state as ProfileLoaded;

        // 1. Update the index so the UI switches immediately
        emit(currentState.copyWith(selectedTabIndex: event.index));

        // 2. Trigger the fetch event based on the index
        if (event.index == 2) {
          // Images Tab (Photo)
          add(FetchTabMedia(userId: currentState.user.id, tabType: "image"));
        } else if (event.index == 3) {
          // Videos Tab (Clip)
          add(FetchTabMedia(userId: currentState.user.id, tabType: "video"));
        }
      }
    });
    on<FetchProfileData>(_onFetchProfileData);
    on<FetchProfileDataById>(_onFetchProfileDataById);
    on<UpdateProfileSubmitted>((event, emit) async {
      emit(UpdateProfileLoading());
      try {
        final response = await repository.editProfile(
          fullName: event.fullName,
          username: event.username,
          bio: event.bio,
          about: event.about,
          city: event.city,
          country: event.country,
          gender: event.gender,
          relationshipStatus: event.relationshipStatus,
          familyMembers: event.familyMembers,
          workExperience: event.workExperience,
          educationDetails: event.educationDetails,
          isProfileLocked: event.isProfileLocked,
          dob: event.dob,
          profilePicture: event.profilePicture,
          coverPhoto: event.coverPhoto,
          email: event.email,
          phone: event.phone,
        );
        print("Profile update response: $response");
        ProfileBloc.clearCache();
        emit(UpdateProfileSuccess("Profile updated successfully"));
      } catch (e) {
        emit(UpdateProfileFailure(e.toString()));
      }
    });

    on<FetchTabMedia>((event, emit) async {
      if (state is ProfileLoaded) {
        final currentState = state as ProfileLoaded;

        // 1. Set loading to true while keeping the profile header visible
        emit(currentState.copyWith(isMediaLoading: true));

        final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
        final actualUserId = event.userId.isNotEmpty
            ? event.userId
            : (currentState.user.id.isNotEmpty
                ? currentState.user.id
                : (currentUserId ?? ''));

        final result = await repository.getProfilePosts(
          userId: actualUserId,
          tabType: event.tabType,
        );

        if (result != null) {
          // 2. Update the specific list based on the tab type
          if (event.tabType == "image") {
            emit(
              currentState.copyWith(
                userImages: result.posts,
                isMediaLoading: false,
              ),
            );
          } else {
            emit(
              currentState.copyWith(
                userVideos: result.posts,
                isMediaLoading: false,
              ),
            );
          }
        } else {
          emit(currentState.copyWith(isMediaLoading: false));
          // Optionally emit a failure state for a snackbar
        }
      }
    });

    // 🔥 2. ADD THIS LINE TO REGISTER THE DELETE HANDLER
    on<DeleteAccount>(_onDeleteAccount);
    on<ResetProfileRequested>((event, emit) {
      ProfileBloc.clearCache();
      emit(ProfileInitial());
    });

    on<ToggleFollowUser>(_onToggleFollowUser);
    on<AddFriendRequest>(_onAddFriendRequest);
    on<CancelFriendRequest>(_onCancelFriendRequest);
    on<AcceptFriendRequestOnProfile>(_onAcceptFriendRequestOnProfile);
    on<RejectFriendRequestOnProfile>(_onRejectFriendRequestOnProfile);
  }

  static final Map<String, ({ProfileLoaded state, DateTime fetchedAt})> _cache = {};
  static String? _cacheOwnerId;
  static const Duration _cacheTtl = Duration(minutes: 2);

  static bool _isFetchingMe = false;

  static void clearCache([String? key]) {
    if (key != null) {
      _cache.remove(key);
    } else {
      _cache.clear();
      _cacheOwnerId = null;
      _isFetchingMe = false;
    }
  }

  static void _ensureCacheOwner(String viewerId) {
    if (_cacheOwnerId != null && _cacheOwnerId != viewerId) {
      _cache.clear();
      _isFetchingMe = false;
    }
    _cacheOwnerId = viewerId;
  }

  Future<void> _onFetchProfileData(
    FetchProfileData event,
    Emitter<ProfileState> emit,
  ) async {
    final viewerId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
    _ensureCacheOwner(viewerId);

    final meKey = 'me_$viewerId';
    final cached = viewerId.isNotEmpty ? _cache[meKey] : null;
    if (!event.forceRefresh &&
        cached != null &&
        cached.state.user.id == viewerId &&
        DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      print('⚡ Using cached own profile (skipping redundant reload)');
      emit(cached.state);
      return;
    }

    if (_isFetchingMe && !event.forceRefresh) {
      print('⚡ Own profile fetch already in progress (skipping duplicate request)');
      return;
    }

    _isFetchingMe = true;
    emit(ProfileLoading());
    try {
      // 1. Fetch the Profile first to get the ID with 15-second timeout guard
      ProfileModel? profile = await repository
          .getProfileData()
          .timeout(const Duration(seconds: 15));
      if (profile == null) throw Exception("Profile not found");

      // 2. Fetch all other data in parallel for better performance with error guards
      final results = await Future.wait([
        repository.getUserStories(profile.id).catchError((_) => <StoryModel?>[]),
        repository.getUserFeeds(profile.id).catchError((_) => <PostModel>[]),
        repository.getFriends().catchError((_) => <Friend>[]),
        repository.getHighlights(profile.id).catchError((_) => <HighlightData>[]),
      ]).timeout(const Duration(seconds: 15));

      final userStories = results[0] as List<StoryModel?>?;
      final userPosts = results[1] as List<PostModel?>?;
      final friends = results[2] as List<Friend>?;
      final highlights = results[3] as List<HighlightData>?;

      print(
        "Fetched: ${userStories?.length ?? 0} stories, ${userPosts?.length ?? 0} posts, ${highlights?.length ?? 0} highlights",
      );

      // 3. Emit the final Loaded state and cache it scoped to this user
      final loadedState = ProfileLoaded(
        user: profile,
        userStories: userStories,
        userPosts: userPosts,
        friends: friends,
        highlights: highlights,
      );
      final activeOwner = viewerId.isNotEmpty ? viewerId : profile.id;
      _cacheOwnerId = activeOwner;
      _cache['me_$activeOwner'] = (state: loadedState, fetchedAt: DateTime.now());
      _cache['${activeOwner}_${profile.id}'] = (state: loadedState, fetchedAt: DateTime.now());
      emit(loadedState);
    } catch (e) {
      print("Profile Load Error: $e");
      emit(ProfileError(e.toString()));
    } finally {
      _isFetchingMe = false;
    }
  }

  void _onFetchProfileDataById(
    FetchProfileDataById event,
    Emitter<ProfileState> emit,
  ) async {
    final viewerId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
    _ensureCacheOwner(viewerId);

    final targetKey = '${viewerId}_${event.id}';
    final cached = _cache[targetKey];
    if (!event.forceRefresh &&
        cached != null &&
        cached.state.user.id == event.id &&
        DateTime.now().difference(cached.fetchedAt) < _cacheTtl) {
      print('⚡ Using cached profile for ${event.id} (skipping redundant reload)');
      emit(cached.state);
      return;
    }

    emit(ProfileLoading());
    try {
      ProfileModel? profile = await repository
          .getProfileDataById(event.id)
          .timeout(const Duration(seconds: 15));
      if (profile == null) throw Exception("Profile not found");
      print('Fetched data of profile object: ${profile.username}');

      final isLockedForViewer = profile.isProfileLocked &&
          profile.id != viewerId &&
          profile.friendshipStatus.toUpperCase() != 'ACCEPTED' &&
          profile.friendshipStatus.toUpperCase() != 'FRIENDS';

      List<StoryModel?>? userStories = const [];
      List<PostModel?>? userPosts = const [];
      List<Friend>? friends = const [];
      List<HighlightData> highlights = const [];

      if (!isLockedForViewer) {
        final results = await Future.wait([
          repository.getUserStories(profile.id).catchError((_) => <StoryModel?>[]),
          repository.getUserFeeds(profile.id).catchError((_) => <PostModel>[]),
          repository.getFriends().catchError((_) => <Friend>[]),
          repository.getHighlights(profile.id).catchError((_) => <HighlightData>[]),
        ]).timeout(const Duration(seconds: 15));

        userStories = results[0] as List<StoryModel?>?;
        userPosts = results[1] as List<PostModel?>?;
        friends = results[2] as List<Friend>?;
        highlights = (results[3] as List<HighlightData>?) ?? [];
      }

      List<FriendRequest>? incomingRequests;
      try {
        incomingRequests = await getIt<FriendRepository>().getFriendsReqRe();
      } catch (e) {
        print("Error fetching friend requests in ProfileBloc: $e");
      }

      String adjustedFriendshipStatus = profile.friendshipStatus;
      String incomingRequestId = '';
      if (profile.friendshipStatus.toUpperCase() == 'PENDING') {
        final request = (incomingRequests ?? []).firstWhere(
          (r) => r.userId == profile.id,
          orElse: () => FriendRequest.empty(),
        );
        if (request.id.isNotEmpty) {
          adjustedFriendshipStatus = 'PENDING_RECEIVED';
          incomingRequestId = request.id;
        }
      }

      final loadedState = ProfileLoaded(
        user: profile.copyWith(
          friendshipStatus: adjustedFriendshipStatus,
          friendRequestId: incomingRequestId,
        ),
        userStories: userStories,
        userPosts: userPosts,
        friends: friends,
        highlights: highlights,
      );
      _cache[targetKey] = (state: loadedState, fetchedAt: DateTime.now());
      emit(loadedState);
    } catch (e) {
      print("Error fetching profile by ID: $e");
      emit(ProfileError(e.toString()));
      return;
    }
  }

  void _onDeleteAccount(DeleteAccount event , Emitter<ProfileState> emit) async {
    emit(ProfileLoading());
    try {
      final data = await repository.remAccount();
      print(data); 
      emit(DeleteSucess(""));
    } catch (e) {
      emit(DeleteError(e.toString())); 
    }
  }

  Future<void> _refreshProfileData(String userId, Emitter<ProfileState> emit) async {
    try {
      final freshProfile = await repository.getProfileDataById(userId);
      if (freshProfile != null && state is ProfileLoaded) {
        final currentLoaded = state as ProfileLoaded;

        List<FriendRequest>? incomingRequests;
        try {
          incomingRequests = await getIt<FriendRepository>().getFriendsReqRe();
        } catch (e) {
          print("Error fetching friend requests in ProfileBloc refresh: $e");
        }

        String adjustedFriendshipStatus = freshProfile.friendshipStatus;
        String incomingRequestId = '';
        if (freshProfile.friendshipStatus.toUpperCase() == 'PENDING') {
          final request = (incomingRequests ?? []).firstWhere(
            (r) => r.userId == freshProfile.id,
            orElse: () => FriendRequest.empty(),
          );
          if (request.id.isNotEmpty) {
            adjustedFriendshipStatus = 'PENDING_RECEIVED';
            incomingRequestId = request.id;
          }
        }

        emit(currentLoaded.copyWith(
          user: freshProfile.copyWith(
            friendshipStatus: adjustedFriendshipStatus,
            friendRequestId: incomingRequestId,
          ),
        ));
      }
    } catch (e) {
      print("Error refreshing profile after action: $e");
    }
  }

  Future<void> _onToggleFollowUser(
    ToggleFollowUser event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final user = currentState.user;
    if (user.id != event.targetUserId) return;

    final nextFollowing = !event.isFollowing;
    final nextFollowerCount = nextFollowing ? user.followerCount + 1 : user.followerCount - 1;

    final updatedUser = user.copyWith(
      isFollowing: nextFollowing,
      followerCount: nextFollowerCount >= 0 ? nextFollowerCount : 0,
    );
    emit(currentState.copyWith(user: updatedUser));

    try {
      final followerRepo = getIt<FollowerRepository>();
      if (event.isFollowing) {
        await followerRepo.unFollowRequest(event.targetUserId);
      } else {
        await followerRepo.followRequestSend(event.targetUserId);
      }
      // Wait for backend replica/cache to sync before refreshing
      await Future.delayed(const Duration(milliseconds: 1500));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error toggling follow: $e");
      emit(currentState);
    }
  }

  Future<void> _onAddFriendRequest(
    AddFriendRequest event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final user = currentState.user;
    if (user.id != event.targetUserId) return;

    final updatedUser = user.copyWith(
      friendshipStatus: "PENDING",
      isFollowing: true,
      followerCount: user.followerCount + 1,
    );
    emit(currentState.copyWith(user: updatedUser));

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.sendFriendRequest(event.targetUserId);
      try {
        final followerRepo = getIt<FollowerRepository>();
        await followerRepo.followRequestSend(event.targetUserId);
      } catch (e) {
        print("Error auto-following user on profile add friend request: $e");
      }
      // Wait for backend replica/cache to sync before refreshing
      await Future.delayed(const Duration(milliseconds: 1500));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error sending friend request: $e");
      emit(currentState);
    }
  }

  Future<void> _onCancelFriendRequest(
    CancelFriendRequest event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final user = currentState.user;
    if (user.id != event.targetUserId) return;

    final nextFollowerCount = user.followerCount - 1;
    final updatedUser = user.copyWith(
      friendshipStatus: "NONE",
      isFollowing: false,
      followerCount: nextFollowerCount >= 0 ? nextFollowerCount : 0,
    );
    emit(currentState.copyWith(user: updatedUser));

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.cancleFriendRequestOrDelete(event.targetUserId);
      try {
        final followerRepo = getIt<FollowerRepository>();
        await followerRepo.unFollowRequest(event.targetUserId);
      } catch (e) {
        print("Error auto-unfollowing user on profile cancel friend request: $e");
      }
      // Wait for backend replica/cache to sync before refreshing
      await Future.delayed(const Duration(milliseconds: 1500));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error cancelling friend request: $e");
      emit(currentState);
    }
  }

  Future<void> _onAcceptFriendRequestOnProfile(
    AcceptFriendRequestOnProfile event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final user = currentState.user;
    if (user.id != event.targetUserId) return;

    final wasFollowing = user.isFollowing;
    final updatedUser = user.copyWith(
      friendshipStatus: "ACCEPTED",
      isFollowing: true,
      followerCount: wasFollowing ? user.followerCount : user.followerCount + 1,
    );
    emit(currentState.copyWith(user: updatedUser));

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.sendFriendRequestAccept(
        event.requestId,
        event.targetUserId,
        "FRIENDS",
      );
      // Wait for backend replica/cache to sync before refreshing
      await Future.delayed(const Duration(milliseconds: 1500));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error accepting friend request: $e");
      emit(currentState);
    }
  }

  Future<void> _onRejectFriendRequestOnProfile(
    RejectFriendRequestOnProfile event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final user = currentState.user;
    if (user.id != event.targetUserId) return;

    final updatedUser = user.copyWith(
      friendshipStatus: "NONE",
    );
    emit(currentState.copyWith(user: updatedUser));

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.sendFriendRequestReject(event.requestId);
      // Wait for backend replica/cache to sync before refreshing
      await Future.delayed(const Duration(milliseconds: 1500));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error rejecting friend request: $e");
      emit(currentState);
    }
  }
}
