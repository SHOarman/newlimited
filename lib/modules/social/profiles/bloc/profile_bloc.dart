import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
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
        emit(currentState.copyWith(isMediaLoading: true, clearMediaError: true));

        final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
        final actualUserId = event.userId.isNotEmpty
            ? event.userId
            : (currentState.user.id.isNotEmpty
                ? currentState.user.id
                : (currentUserId ?? ''));

        try {
          if (event.tabType == "image") {
            List<ProfilePhotoItem>? resolvedPhotos;
            List<PostModel>? resolvedImagePosts;

            try {
              final photosRes = await repository.getProfilePhotos(
                userId: actualUserId,
                page: 1,
                limit: 30,
              );
              final postById = <String, PostModel>{};
              for (final p in currentState.userPosts ?? const <PostModel?>[]) {
                if (p != null && p.id.isNotEmpty) {
                  postById[p.id] = p;
                }
              }
              resolvedPhotos = photosRes.photos
                  .map(
                    (photo) => photo.hasParentPost &&
                            postById.containsKey(photo.postId)
                        ? photo.copyWith(parentPost: postById[photo.postId])
                        : photo,
                  )
                  .toList();
            } on ApiException catch (e) {
              // If /users/{id}/photos is not deployed yet (404/405), fall back to /users/{id}/posts?tab=image
              if (e.statusCode != 404 && e.statusCode != 405) {
                rethrow;
              }
            } catch (_) {
              // Fall back cleanly to /posts?tab=image
            }

            if (resolvedPhotos == null) {
              final result = await repository.getProfilePosts(
                userId: actualUserId,
                tabType: "image",
              );
              if (result != null) {
                resolvedImagePosts = result.posts;
                resolvedPhotos = ProfilePhotoItem.flattenFromPosts(
                  result.posts,
                );
              }
            }

            final latest =
                state is ProfileLoaded ? state as ProfileLoaded : currentState;
            final nextState = latest.copyWith(
              userImages: resolvedImagePosts ?? latest.userImages,
              userPhotos: resolvedPhotos ?? latest.userPhotos,
              isMediaLoading: false,
              clearMediaError: true,
            );
            _updateCacheForUser(nextState);
            emit(nextState);
          } else {
            final result = await repository.getProfilePosts(
              userId: actualUserId,
              tabType: event.tabType,
            );

            final latest =
                state is ProfileLoaded ? state as ProfileLoaded : currentState;
            if (result != null) {
              final nextState = latest.copyWith(
                userVideos: result.posts,
                isMediaLoading: false,
                clearMediaError: true,
              );
              _updateCacheForUser(nextState);
              emit(nextState);
            } else {
              emit(latest.copyWith(isMediaLoading: false));
            }
          }
        } on ApiException catch (e) {
          final latest = state is ProfileLoaded ? state as ProfileLoaded : currentState;
          emit(
            latest.copyWith(
              isMediaLoading: false,
              mediaError: e.message,
              mediaErrorStatusCode: e.statusCode,
            ),
          );
        } catch (e) {
          final latest = state is ProfileLoaded ? state as ProfileLoaded : currentState;
          emit(
            latest.copyWith(
              isMediaLoading: false,
              mediaError: 'Failed to load media',
            ),
          );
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
    on<ToggleProfilePostSaved>(_onToggleProfilePostSaved);
    on<SyncProfilePostSaved>(_onSyncProfilePostSaved);
    on<ToggleProfilePostReaction>(_onToggleProfilePostReaction);
    on<SyncProfilePostReaction>(_onSyncProfilePostReaction);
    on<RemoveProfileHighlight>(_onRemoveProfileHighlight);
    on<UpdateProfileHighlightTitle>(_onUpdateProfileHighlightTitle);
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
      String? postsError;
      int? postsErrorStatusCode;
      final results = await Future.wait([
        repository.getUserStories(profile.id).catchError((_) => <StoryModel?>[]),
        repository.getUserFeeds(profile.id).catchError((Object e) {
          if (e is ApiException) {
            postsError = e.message;
            postsErrorStatusCode = e.statusCode;
          }
          return <PostModel>[];
        }),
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
        postsError: postsError,
        postsErrorStatusCode: postsErrorStatusCode,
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
          !profile.isFriendAccepted;

      List<StoryModel?>? userStories = const [];
      List<PostModel?>? userPosts = const [];
      List<Friend>? friends = const [];
      List<HighlightData> highlights = const [];
      String? postsError = isLockedForViewer ? 'This profile is locked' : null;
      int? postsErrorStatusCode = isLockedForViewer ? 403 : null;
      String? friendsError = isLockedForViewer ? 'Profile is locked' : null;
      int? friendsErrorStatusCode = isLockedForViewer ? 403 : null;

      if (!isLockedForViewer) {
        final isOwnViewed = viewerId.isNotEmpty && profile.id == viewerId;
        final results = await Future.wait([
          repository.getUserStories(profile.id).catchError((_) => <StoryModel?>[]),
          repository.getUserFeeds(profile.id).catchError((Object e) {
            if (e is ApiException) {
              postsError = e.message;
              postsErrorStatusCode = e.statusCode;
            }
            return <PostModel>[];
          }),
          (isOwnViewed
                  ? repository.getFriends()
                  : repository.getUserFriends(profile.id))
              .catchError((Object e) {
            if (e is ApiException) {
              friendsError = e.message;
              friendsErrorStatusCode = e.statusCode;
            }
            return <Friend>[];
          }),
          repository.getHighlights(profile.id).catchError((_) => <HighlightData>[]),
        ]).timeout(const Duration(seconds: 15));

        userStories = results[0] as List<StoryModel?>?;
        userPosts = results[1] as List<PostModel?>?;
        friends = results[2] as List<Friend>?;
        highlights = (results[3] as List<HighlightData>?) ?? [];
      }

      final resolvedProfile = await _resolveFriendRequestDirection(profile);

      final loadedState = ProfileLoaded(
        user: resolvedProfile,
        userStories: userStories,
        userPosts: userPosts,
        friends: friends,
        highlights: highlights,
        postsError: postsError,
        postsErrorStatusCode: postsErrorStatusCode,
        friendsError: friendsError,
        friendsErrorStatusCode: friendsErrorStatusCode,
      );
      _cache[targetKey] = (state: loadedState, fetchedAt: DateTime.now());
      emit(loadedState);
    } catch (e) {
      print("Error fetching profile by ID: $e");
      emit(ProfileError(e.toString()));
      return;
    }
  }

  /// Ensures `friendRequestDirection` and `friendRequestId` are populated.
  /// Prefers the backend's direct `friend_request_direction` field; falls back
  /// to checking incoming requests only when `friendship_status == "pending"`
  /// and direction is missing.
  Future<ProfileModel> _resolveFriendRequestDirection(
    ProfileModel profile,
  ) async {
    if (profile.normalizedFriendshipStatus != 'pending') {
      return profile;
    }
    if (profile.normalizedFriendRequestDirection.isNotEmpty) {
      return profile;
    }
    try {
      final incomingRequests = await getIt<FriendRepository>().getFriendsReqRe();
      final request = (incomingRequests ?? []).firstWhere(
        (r) => r.userId == profile.id,
        orElse: () => FriendRequest.empty(),
      );
      if (request.id.isNotEmpty) {
        return profile.copyWith(
          friendshipStatus: 'pending',
          friendRequestDirection: 'received',
          friendRequestId: profile.friendRequestId.isNotEmpty
              ? profile.friendRequestId
              : request.id,
        );
      }
      return profile.copyWith(friendRequestDirection: 'sent');
    } catch (e) {
      print("Error resolving friend request direction: $e");
      return profile;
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

  Future<void> _refreshProfileData(
    String userId,
    Emitter<ProfileState> emit, {
    bool reloadRelations = false,
  }) async {
    try {
      final freshProfile = await repository.getProfileDataById(userId);
      if (freshProfile != null && state is ProfileLoaded) {
        final currentLoaded = state as ProfileLoaded;
        final resolvedProfile =
            await _resolveFriendRequestDirection(freshProfile);

        final viewerId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
        if (viewerId.isNotEmpty) {
          _cache.remove('me_$viewerId');
        }

        if (reloadRelations) {
          String? postsError;
          int? postsErrorStatusCode;
          String? friendsError;
          int? friendsErrorStatusCode;
          final isLockedForViewer = resolvedProfile.isProfileLocked &&
              resolvedProfile.id != viewerId &&
              !resolvedProfile.isFriendAccepted;
          if (!isLockedForViewer) {
            final results = await Future.wait([
              repository
                  .getUserStories(resolvedProfile.id)
                  .catchError((_) => <StoryModel?>[]),
              repository.getUserFeeds(resolvedProfile.id).catchError((Object e) {
                if (e is ApiException) {
                  postsError = e.message;
                  postsErrorStatusCode = e.statusCode;
                }
                return <PostModel>[];
              }),
              repository
                  .getUserFriends(resolvedProfile.id)
                  .catchError((Object e) {
                if (e is ApiException) {
                  friendsError = e.message;
                  friendsErrorStatusCode = e.statusCode;
                }
                return <Friend>[];
              }),
              repository
                  .getHighlights(resolvedProfile.id)
                  .catchError((_) => <HighlightData>[]),
            ]).timeout(const Duration(seconds: 15));

            final updated = currentLoaded.copyWith(
              user: resolvedProfile,
              userStories: results[0] as List<StoryModel?>?,
              userPosts: results[1] as List<PostModel?>?,
              friends: results[2] as List<Friend>?,
              highlights: (results[3] as List<HighlightData>?) ?? [],
              postsError: postsError,
              postsErrorStatusCode: postsErrorStatusCode,
              clearPostsError: postsError == null,
              friendsError: friendsError,
              friendsErrorStatusCode: friendsErrorStatusCode,
              clearFriendsError: friendsError == null,
            );
            _updateCacheForUser(updated);
            emit(updated);
            return;
          }
        }

        final updated = currentLoaded.copyWith(user: resolvedProfile);
        _updateCacheForUser(updated);
        emit(updated);
        FeedBloc.syncUserFollow(
          resolvedProfile.id,
          isFollowing: resolvedProfile.isFollowing,
          invalidateRelationshipTabs: false,
        );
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
    final optimisticState = currentState.copyWith(user: updatedUser);
    _updateCacheForUser(optimisticState);
    emit(optimisticState);

    try {
      final followerRepo = getIt<FollowerRepository>();
      if (event.isFollowing) {
        await followerRepo.unFollowRequest(event.targetUserId);
        Fluttertoast.showToast(msg: "Unfollowed ${user.fullName}");
      } else {
        await followerRepo.followRequestSend(event.targetUserId);
        Fluttertoast.showToast(msg: "Following ${user.fullName}");
      }
      FeedBloc.syncUserFollow(
        event.targetUserId,
        isFollowing: nextFollowing,
        invalidateRelationshipTabs: true,
      );
      await Future.delayed(const Duration(milliseconds: 300));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error toggling follow: $e");
      Fluttertoast.showToast(msg: "Failed to update follow status");
      _updateCacheForUser(currentState);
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

    final wasFollowing = user.isFollowing;
    final updatedUser = user.copyWith(
      friendshipStatus: "pending",
      friendRequestDirection: "sent",
      isFollowing: true,
      followerCount: wasFollowing ? user.followerCount : user.followerCount + 1,
    );
    final optimisticState = currentState.copyWith(user: updatedUser);
    _updateCacheForUser(optimisticState);
    emit(optimisticState);

    try {
      final friendRepo = getIt<FriendRepository>();
      final response = await friendRepo.sendFriendRequest(event.targetUserId);
      // Backend auto-follows on Connect request; extract friend_request_id if returned.
      String newReqId = '';
      if (response is Map && response['data'] is Map) {
        final dataId = (response['data'] as Map)['id']?.toString() ?? '';
        if (dataId.isNotEmpty) newReqId = dataId;
      }
      if (newReqId.isNotEmpty && state is ProfileLoaded) {
        final withId = (state as ProfileLoaded).copyWith(
          user: (state as ProfileLoaded).user.copyWith(
            friendRequestId: newReqId,
          ),
        );
        _updateCacheForUser(withId);
        emit(withId);
      }
      FeedBloc.syncUserFollow(
        event.targetUserId,
        isFollowing: true,
        invalidateRelationshipTabs: true,
      );
      Fluttertoast.showToast(msg: "Connection request sent");
      await Future.delayed(const Duration(milliseconds: 300));
      await _refreshProfileData(event.targetUserId, emit);
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        final msg = e.message.trim().isNotEmpty
            ? e.message.trim()
            : "Request already sent";
        Fluttertoast.showToast(msg: msg);
        await _refreshProfileData(event.targetUserId, emit);
        return;
      }
      print("Error sending friend request: $e");
      Fluttertoast.showToast(msg: e.message);
      _updateCacheForUser(currentState);
      emit(currentState);
    } catch (e) {
      print("Error sending friend request: $e");
      Fluttertoast.showToast(msg: "Failed to send connection request");
      _updateCacheForUser(currentState);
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

    final wasAccepted = user.isFriendAccepted;
    final deleteId = (event.requestId != null &&
            event.requestId!.trim().isNotEmpty)
        ? event.requestId!.trim()
        : user.effectiveFriendRequestTargetId;

    final updatedUser = user.copyWith(
      friendshipStatus: "none",
      friendRequestDirection: "",
      friendRequestId: "",
      friendsCount:
          wasAccepted && user.friendsCount > 0 ? user.friendsCount - 1 : user.friendsCount,
    );
    final optimisticState = currentState.copyWith(user: updatedUser);
    _updateCacheForUser(optimisticState);
    emit(optimisticState);

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.cancleFriendRequestOrDelete(deleteId);
      FeedBloc.syncUserFollow(
        event.targetUserId,
        invalidateRelationshipTabs: true,
      );
      Fluttertoast.showToast(
        msg: (event.isUnfriend || wasAccepted)
            ? "Removed from connections"
            : "Request cancelled",
      );
      await Future.delayed(const Duration(milliseconds: 300));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error cancelling friend request: $e");
      Fluttertoast.showToast(msg: "Failed to update connection");
      _updateCacheForUser(currentState);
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

    final targetReqId = event.requestId.trim().isNotEmpty
        ? event.requestId.trim()
        : user.effectiveFriendRequestTargetId;
    final wasFollowing = user.isFollowing;
    final updatedUser = user.copyWith(
      friendshipStatus: "accepted",
      friendRequestDirection: "",
      isFollowing: true,
      followerCount: wasFollowing ? user.followerCount : user.followerCount + 1,
      friendsCount: user.friendsCount + 1,
    );
    final optimisticState = currentState.copyWith(user: updatedUser);
    _updateCacheForUser(optimisticState);
    emit(optimisticState);

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.sendFriendRequestAccept(
        targetReqId,
        event.targetUserId,
        "FRIENDS",
      );
      FeedBloc.syncUserFollow(
        event.targetUserId,
        isFollowing: true,
        invalidateRelationshipTabs: true,
      );
      Fluttertoast.showToast(msg: "You are now connected!");
      await Future.delayed(const Duration(milliseconds: 300));
      await _refreshProfileData(
        event.targetUserId,
        emit,
        reloadRelations: true,
      );
    } catch (e) {
      print("Error accepting friend request: $e");
      Fluttertoast.showToast(msg: "Failed to accept request");
      _updateCacheForUser(currentState);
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

    final targetReqId = event.requestId.trim().isNotEmpty
        ? event.requestId.trim()
        : user.effectiveFriendRequestTargetId;
    final updatedUser = user.copyWith(
      friendshipStatus: "none",
      friendRequestDirection: "",
      friendRequestId: "",
    );
    final optimisticState = currentState.copyWith(user: updatedUser);
    _updateCacheForUser(optimisticState);
    emit(optimisticState);

    try {
      final friendRepo = getIt<FriendRepository>();
      await friendRepo.sendFriendRequestReject(targetReqId);
      FeedBloc.syncUserFollow(
        event.targetUserId,
        invalidateRelationshipTabs: true,
      );
      Fluttertoast.showToast(msg: "Request declined");
      await Future.delayed(const Duration(milliseconds: 300));
      await _refreshProfileData(event.targetUserId, emit);
    } catch (e) {
      print("Error rejecting friend request: $e");
      Fluttertoast.showToast(msg: "Failed to decline request");
      _updateCacheForUser(currentState);
      emit(currentState);
    }
  }

  ProfileLoaded _mapProfilePosts(
    ProfileLoaded currentState,
    PostModel Function(PostModel) transform,
  ) {
    final updatedPosts = currentState.userPosts
        ?.map((p) => p == null ? null : transform(p))
        .toList();
    final updatedImages =
        currentState.userImages?.map(transform).toList();
    final updatedVideos =
        currentState.userVideos?.map(transform).toList();

    final Map<String, PostModel> updatedById = {};
    for (final p in updatedPosts ?? const <PostModel?>[]) {
      if (p != null && p.id.isNotEmpty) updatedById[p.id] = p;
    }
    for (final p in updatedImages ?? const <PostModel>[]) {
      if (p.id.isNotEmpty) updatedById[p.id] = p;
    }

    final updatedPhotos = currentState.userPhotos?.map((photo) {
      final matched = updatedById[photo.postId];
      if (matched != null) {
        return photo.copyWith(
          likeCount: matched.totalLikeCount,
          commentCount: matched.totalCommentCount,
          shareCount: matched.totalShareCount,
          isReacted: matched.isReacted,
          userReaction: matched.userReaction,
          isSaved: matched.isSaved,
          parentPost: matched,
        );
      }
      return photo;
    }).toList();

    final nextState = currentState.copyWith(
      userPosts: updatedPosts,
      userImages: updatedImages,
      userPhotos: updatedPhotos,
      userVideos: updatedVideos,
    );
    _updateCacheForUser(nextState);
    return nextState;
  }

  void _updateCacheForUser(ProfileLoaded updatedState) {
    final now = DateTime.now();
    for (final key in _cache.keys.toList()) {
      final entry = _cache[key];
      if (entry != null && entry.state.user.id == updatedState.user.id) {
        _cache[key] = (state: updatedState, fetchedAt: now);
      }
    }
  }

  PostModel? _findProfilePost(ProfileLoaded currentState, String postId) {
    for (final p in currentState.userPosts ?? const <PostModel?>[]) {
      if (p != null && p.id == postId) return p;
    }
    for (final p in currentState.userImages ?? const <PostModel>[]) {
      if (p.id == postId) return p;
    }
    for (final p in currentState.userVideos ?? const <PostModel>[]) {
      if (p.id == postId) return p;
    }
    return null;
  }

  void _onSyncProfilePostSaved(
    SyncProfilePostSaved event,
    Emitter<ProfileState> emit,
  ) {
    if (state is! ProfileLoaded) return;
    final current = state as ProfileLoaded;
    final mapped = _mapProfilePosts(
      current,
      (p) => p.id == event.postId
          ? p.copyWith(
              isSaved: event.isSaved,
              totalSaveCount: event.totalSaveCount ?? p.totalSaveCount,
            )
          : p,
    );
    final updatedPhotos = mapped.userPhotos?.map((photo) {
      if (photo.postId == event.postId) {
        return photo.copyWith(
          isSaved: event.isSaved,
          parentPost: photo.parentPost?.copyWith(
            isSaved: event.isSaved,
            totalSaveCount:
                event.totalSaveCount ?? photo.parentPost?.totalSaveCount,
          ),
        );
      }
      return photo;
    }).toList();
    final nextState = mapped.copyWith(userPhotos: updatedPhotos);
    _updateCacheForUser(nextState);
    emit(nextState);
  }

  void _onSyncProfilePostReaction(
    SyncProfilePostReaction event,
    Emitter<ProfileState> emit,
  ) {
    if (state is! ProfileLoaded) return;
    final current = state as ProfileLoaded;
    final mapped = _mapProfilePosts(
      current,
      (p) => p.id == event.postId
          ? p.copyWith(
              isReacted: event.isReacted,
              userReaction: event.userReaction,
              totalLikeCount: event.totalLikeCount,
            )
          : p,
    );
    final updatedPhotos = mapped.userPhotos?.map((photo) {
      if (photo.postId == event.postId) {
        return photo.copyWith(
          isReacted: event.isReacted,
          userReaction: event.userReaction,
          likeCount: event.totalLikeCount,
          parentPost: photo.parentPost?.copyWith(
            isReacted: event.isReacted,
            userReaction: event.userReaction,
            totalLikeCount: event.totalLikeCount,
          ),
        );
      }
      return photo;
    }).toList();
    final nextState = mapped.copyWith(userPhotos: updatedPhotos);
    _updateCacheForUser(nextState);
    emit(nextState);
  }

  Future<void> _onToggleProfilePostSaved(
    ToggleProfilePostSaved event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final target = _findProfilePost(currentState, event.postId);
    if (target == null) return;

    final prevSaved = target.isSaved;
    final nextSaved = !prevSaved;
    final prevCount = target.totalSaveCount;
    final optimisticCount =
        nextSaved ? prevCount + 1 : (prevCount > 0 ? prevCount - 1 : 0);

    emit(_mapProfilePosts(
      currentState,
      (p) => p.id == event.postId
          ? p.copyWith(isSaved: nextSaved, totalSaveCount: optimisticCount)
          : p,
    ));

    try {
      final feedRepo = getIt<FeedRepository>();
      final response = prevSaved
          ? await feedRepo.unsavePostById(event.postId)
          : await feedRepo.savePostById(event.postId);
      final parsed = PostSaveResult.fromResponse(response);
      final finalSaved = parsed.isSaved ?? nextSaved;
      final finalCount = parsed.saveCount ?? optimisticCount;

      if (state is ProfileLoaded) {
        emit(_mapProfilePosts(
          state as ProfileLoaded,
          (p) => p.id == event.postId
              ? p.copyWith(isSaved: finalSaved, totalSaveCount: finalCount)
              : p,
        ));
      }
      event.onCompleted?.call(finalSaved, finalCount);
      Fluttertoast.showToast(
        msg: finalSaved ? "Post saved" : "Removed from saved posts",
      );
    } catch (e) {
      if (state is ProfileLoaded) {
        emit(_mapProfilePosts(
          state as ProfileLoaded,
          (p) => p.id == event.postId
              ? p.copyWith(isSaved: prevSaved, totalSaveCount: prevCount)
              : p,
        ));
      }
      Fluttertoast.showToast(msg: "Failed to update saved status");
    }
  }

  Future<void> _onToggleProfilePostReaction(
    ToggleProfilePostReaction event,
    Emitter<ProfileState> emit,
  ) async {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final oldPost = _findProfilePost(currentState, event.postId);
    if (oldPost == null) return;

    final oldReaction = oldPost.userReaction.toLowerCase();
    final oldLikeCount = oldPost.totalLikeCount;
    final oldReactions = Map<String, int>.from(oldPost.reactions);
    final newReactions = Map<String, int>.from(oldPost.reactions);

    String newReaction = '';
    int newLikeCount = oldLikeCount;
    final targetReaction = event.reaction.toLowerCase();

    if (event.isRemoving) {
      newReaction = '';
      newLikeCount = oldLikeCount > 0 ? oldLikeCount - 1 : 0;
      if (oldReaction.isNotEmpty) {
        final prevCount = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prevCount > 0 ? prevCount - 1 : 0;
      }
    } else {
      newReaction = targetReaction;
      if (oldReaction.isNotEmpty && oldReaction != targetReaction) {
        final prevCount = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prevCount > 0 ? prevCount - 1 : 0;
        newReactions[targetReaction] = (newReactions[targetReaction] ?? 0) + 1;
      } else if (oldReaction.isEmpty) {
        newLikeCount = oldLikeCount + 1;
        newReactions[targetReaction] = (newReactions[targetReaction] ?? 0) + 1;
      }
    }

    final updatedPost = oldPost.copyWith(
      userReaction: newReaction,
      isReacted: newReaction.isNotEmpty,
      totalLikeCount: newLikeCount,
      reactions: newReactions,
    );

    emit(_mapProfilePosts(
      currentState,
      (p) => p.id == event.postId ? updatedPost : p,
    ));

    try {
      final feedRepo = getIt<FeedRepository>();
      if (event.isRemoving) {
        await feedRepo.removePostReaction(event.postId);
      } else {
        await feedRepo.setPostReaction(
          postId: event.postId,
          reaction: targetReaction,
        );
      }
    } catch (e) {
      if (state is ProfileLoaded) {
        emit(_mapProfilePosts(
          state as ProfileLoaded,
          (p) => p.id == event.postId
              ? oldPost.copyWith(
                  userReaction: oldPost.userReaction,
                  isReacted: oldPost.isReacted,
                  totalLikeCount: oldLikeCount,
                  reactions: oldReactions,
                )
              : p,
        ));
      }
      Fluttertoast.showToast(msg: "Failed to update reaction.");
    }
  }

  void _onRemoveProfileHighlight(
    RemoveProfileHighlight event,
    Emitter<ProfileState> emit,
  ) {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final currentHighlights = currentState.highlights;
    if (currentHighlights == null) return;
    final updated = currentHighlights
        .where((h) => h.id != event.highlightId)
        .toList();
    final nextState = currentState.copyWith(highlights: updated);
    _updateCacheForUser(nextState);
    emit(nextState);
  }

  void _onUpdateProfileHighlightTitle(
    UpdateProfileHighlightTitle event,
    Emitter<ProfileState> emit,
  ) {
    if (state is! ProfileLoaded) return;
    final currentState = state as ProfileLoaded;
    final currentHighlights = currentState.highlights;
    if (currentHighlights == null) return;
    final updated = currentHighlights
        .map(
          (h) => h.id == event.highlightId
              ? HighlightData(
                  id: h.id,
                  title: event.title,
                  coverMedia: h.coverMedia,
                  storyCount: h.storyCount,
                )
              : h,
        )
        .toList();
    final nextState = currentState.copyWith(highlights: updated);
    _updateCacheForUser(nextState);
    emit(nextState);
  }
}
