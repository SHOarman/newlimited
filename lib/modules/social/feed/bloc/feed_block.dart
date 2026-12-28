import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';
import 'package:limlit_new/modules/social/groups/domain/group_repository.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  static FeedBloc? activeInstance;

  static void syncUserFollow(
    String userId, {
    bool? isFollowing,
    bool invalidateRelationshipTabs = true,
  }) {
    final bloc = activeInstance;
    if (bloc == null || bloc.isClosed || userId.trim().isEmpty) return;
    bloc.add(
      SyncUserFollowInFeed(
        userId,
        isFollowing: isFollowing,
        invalidateRelationshipTabs: invalidateRelationshipTabs,
      ),
    );
  }

  static void syncUserBlocked(String userId) {
    final bloc = activeInstance;
    if (bloc == null || bloc.isClosed || userId.trim().isEmpty) return;
    bloc.add(SyncUserBlockedInFeed(userId.trim()));
  }

  static void syncUserUnblocked(String userId) {
    final bloc = activeInstance;
    if (bloc == null || bloc.isClosed || userId.trim().isEmpty) return;
    bloc.add(
      SyncUserFollowInFeed(
        userId.trim(),
        isFollowing: false,
        invalidateRelationshipTabs: true,
      ),
    );
  }

  @override
  Future<void> close() {
    if (identical(activeInstance, this)) {
      activeInstance = null;
    }
    return super.close();
  }

  final FeedRepository repository;
  DateTime? _lastFetchedAt;
  bool _isFetching = false;
  int _sessionEpoch = 0;
  final Set<String> _inFlightTabs = {};
  static const Duration _cacheTtl = Duration(minutes: 2);

  FeedBloc(this.repository) : super(FeedInitial()) {
    activeInstance = this;
    on<SyncGroupMembershipInFeed>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;
      emit(_mapPostsInState(currentState, (p) {
        if (p.group != null && p.group!.id == event.groupId) {
          final isOwner = p.group!.isOwner;
          final effectiveMember = isOwner || event.isMember;
          return p.copyWith(
            group: p.group!.copyWith(
              isMember: effectiveMember,
              canJoin: !effectiveMember,
              canLeave: !isOwner && effectiveMember,
            ),
          );
        }
        return p;
      }));
    });
    on<SyncPostStatsInFeed>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;
      emit(_mapPostsInState(currentState, (p) {
        if (p.id == event.postId) {
          return p.copyWith(
            userReaction: event.userReaction ?? p.userReaction,
            isReacted: event.isReacted ??
                (event.userReaction != null
                    ? event.userReaction!.isNotEmpty
                    : p.isReacted),
            isSaved: event.isSaved ?? p.isSaved,
            totalLikeCount: event.totalLikeCount ?? p.totalLikeCount,
            reactions: event.reactions ?? p.reactions,
            totalCommentCount: event.totalCommentCount ?? p.totalCommentCount,
            totalShareCount: event.totalShareCount ?? p.totalShareCount,
          );
        }
        return p;
      }));
    });
    on<RemoveGroupPostsFromFeed>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;
      bool matchesGroup(PostModel p) =>
          p.groupId == event.groupId || p.group?.id == event.groupId;

      final updatedTabFeeds = <String, FeedTabData>{};
      currentState.tabFeeds.forEach((key, tab) {
        updatedTabFeeds[key] = tab.copyWith(
          posts: tab.posts.where((p) => !matchesGroup(p)).toList(),
        );
      });

      emit(currentState.copyWith(
        allPosts: currentState.allPosts.where((p) => !matchesGroup(p)).toList(),
        visiblePosts: currentState.visiblePosts.where((p) => !matchesGroup(p)).toList(),
        tabFeeds: updatedTabFeeds,
      ));
    });
    on<SyncUserFollowInFeed>((event, emit) {
      if (event.invalidateRelationshipTabs) {
        _lastFetchedAt = null;
      }
      if (state is! FeedLoaded) return;
      var updatedState = state as FeedLoaded;

      if (event.isFollowing != null) {
        updatedState = _mapPostsInState(updatedState, (post) {
          PostModel next = post;
          if (next.user?.id == event.userId && next.user != null) {
            next = next.copyWith(
              user: next.user!.copyWith(
                isFollowing: event.isFollowing!,
                followRequested: false,
              ),
            );
          }
          if (next.sharedPost?.user?.id == event.userId &&
              next.sharedPost?.user != null) {
            next = next.copyWith(
              sharedPost: next.sharedPost!.copyWith(
                user: next.sharedPost!.user!.copyWith(
                  isFollowing: event.isFollowing!,
                  followRequested: false,
                ),
              ),
            );
          }
          return next;
        });
      }

      if (event.invalidateRelationshipTabs) {
        updatedState = _invalidateRelationshipTabs(updatedState);
      }

      emit(updatedState);
    });
    on<SyncUserBlockedInFeed>((event, emit) {
      _lastFetchedAt = null;
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;
      final targetId = event.userId.trim();

      bool belongsToBlockedUser(PostModel p) {
        return p.userId.trim() == targetId ||
            p.user?.id.trim() == targetId ||
            p.sharedPost?.userId.trim() == targetId ||
            p.sharedPost?.user?.id.trim() == targetId;
      }

      final updatedTabFeeds = <String, FeedTabData>{};
      currentState.tabFeeds.forEach((key, tab) {
        updatedTabFeeds[key] = tab.copyWith(
          posts: tab.posts.where((p) => !belongsToBlockedUser(p)).toList(),
        );
      });

      final updatedFriends = currentState.friends.where((f) {
        return f.id.trim() != targetId &&
            f.userId.trim() != targetId &&
            f.friendId.trim() != targetId &&
            f.nestedUserId.trim() != targetId;
      }).toList();

      final updatedRequests = currentState.friendRequests.where((r) {
        return r.id.trim() != targetId &&
            r.userId.trim() != targetId &&
            r.friendId.trim() != targetId;
      }).toList();

      final updatedSuggestions = currentState.friendSuggestions
          .where((s) => s.id.trim() != targetId)
          .toList();

      final updatedStories = currentState.stories
          ?.where((g) => g.user.id.trim() != targetId)
          .toList();

      final nextState = _invalidateRelationshipTabs(
        currentState.copyWith(
          allPosts: currentState.allPosts
              .where((p) => !belongsToBlockedUser(p))
              .toList(),
          visiblePosts: currentState.visiblePosts
              .where((p) => !belongsToBlockedUser(p))
              .toList(),
          tabFeeds: updatedTabFeeds,
          stories: updatedStories,
          friends: updatedFriends,
          friendRequests: updatedRequests,
          friendSuggestions: updatedSuggestions,
          connectionsCount: updatedFriends.length < currentState.connectionsCount
              ? updatedFriends.length
              : currentState.connectionsCount,
        ),
      );
      emit(nextState);
    });
    on<FeedRequested>(_onFeedRequested);
    on<FeedTabRequested>(_onFeedTabRequested);
    on<LoadMoreTabFeedRequested>(_onLoadMoreTabFeedRequested);
    on<ResetFeedRequested>((event, emit) {
      _sessionEpoch++;
      _lastFetchedAt = null;
      _isFetching = false;
      _inFlightTabs.clear();
      localViewedStoryIds.clear();
      emit(FeedInitial());
    });
    on<PostCreated>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;
      final updatedAll = [
        event.post,
        ...currentState.allPosts.where((p) => p.id != event.post.id),
      ];
      final updatedVisible = [
        event.post,
        ...currentState.visiblePosts.where((p) => p.id != event.post.id),
      ];
      final updatedTabFeeds = Map<String, FeedTabData>.from(currentState.tabFeeds);
      final allKey = FeedLoaded.tabKey('all', isReels: false);
      if (updatedTabFeeds.containsKey(allKey)) {
        final tab = updatedTabFeeds[allKey]!;
        updatedTabFeeds[allKey] = tab.copyWith(
          posts: [event.post, ...tab.posts.where((p) => p.id != event.post.id)],
        );
      }
      final isVideo = event.post.type == 'video' ||
          (event.post.media.isNotEmpty && event.post.media[0].mediaType == 'video');
      final reelsKey = FeedLoaded.tabKey('all', isReels: true);
      if (isVideo && updatedTabFeeds.containsKey(reelsKey)) {
        final tab = updatedTabFeeds[reelsKey]!;
        updatedTabFeeds[reelsKey] = tab.copyWith(
          posts: [event.post, ...tab.posts.where((p) => p.id != event.post.id)],
        );
      }
      emit(currentState.copyWith(
        allPosts: updatedAll,
        visiblePosts: updatedVisible,
        tabFeeds: updatedTabFeeds,
      ));
    });
    on<RefreshStoriesRequested>((event, emit) async {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;

      // 1. Optimistically flip the viewed user's ring right away
      if (event.viewedUserId != null && currentState.stories != null) {
        final remaining = event.remainingUnseenCount ?? 0;
        final updatedStories = currentState.stories!.map((g) {
          if (g.user.id == event.viewedUserId) {
            return g.copyWith(
              hasUnseen: remaining > 0,
              isSeen: remaining == 0,
              unseenCount: remaining,
            );
          }
          return g;
        }).toList();
        // Keep unseen users first, seen users after (matches backend order)
        updatedStories.sort((a, b) {
          if (a.hasUnseen == b.hasUnseen) return 0;
          return a.hasUnseen ? -1 : 1;
        });
        emit(currentState.copyWith(stories: updatedStories));
      }

      // 2. Sync fresh stories & userStories from server without reloading the whole feed
      try {
        final freshStories = await repository.getStories();
        final uid = currentState.userId ?? await repository.getUserId();
        final freshUserStories = uid.isNotEmpty
            ? await repository.getUserStories(uid)
            : <StoryModel?>[];
        if (state is FeedLoaded) {
          final latest = state as FeedLoaded;
          emit(latest.copyWith(
            stories: freshStories ?? latest.stories,
            userStories: freshUserStories.whereType<StoryModel>().toList(),
          ));
        }
      } catch (_) {}
    });
    on<LoadMoreFeedRequested>(_onLoadMoreFeedRequested);
    on<FeedSearchRequested>(_onSearchChanged);
    on<FilterChanged>(_onFilterChanged);
    on<PollOptionSelected>(_onPollOptionSelected);
    // ... existing handlers ...
    on<PostReactionToggled>(_onPostReactionToggled);
    on<UpdatePostCommentCount>(_onUpdatePostCommentCount);
    on<SetPostCommentCount>(_onSetPostCommentCount);
    on<CommentSubmitted>(_onCommentSubmitted);
    on<FetchFriendsData>(_onFetchFriends);
    on<SavePostById>(_onSavePosById);
    on<FollowUserRequested>(_onFollowUserRequested);
    on<UnfollowUserRequested>(_onUnfollowUserRequested);
    on<SharePostInternalEvent>((event, emit) async {
      try {
        final response = await repository.sharePost(
          event.postId,
          caption: event.caption,
          visibility: event.visibility,
        );
        Fluttertoast.showToast(msg: "Post shared successfully");

        if (state is FeedLoaded) {
          final currentState = state as FeedLoaded;
          Map<String, dynamic>? dataMap;
          if (response is Map<String, dynamic>) {
            dataMap = response['data'] is Map<String, dynamic>
                ? response['data'] as Map<String, dynamic>
                : response;
          }

          final int? serverShareCount = (dataMap != null && dataMap['share_count'] is num)
              ? (dataMap['share_count'] as num).toInt()
              : null;

          // Update original post's share_count across all loaded tabs
          var updatedState = _mapPostsInState(currentState, (p) {
            if (p.id == event.postId) {
              return p.copyWith(
                totalShareCount: serverShareCount ?? (p.totalShareCount + 1),
              );
            }
            return p;
          });

          // Prepend newly created share post to feed unless visibility is private
          if (event.visibility.toLowerCase() != 'private' &&
              dataMap != null &&
              (dataMap['id']?.toString().isNotEmpty ?? false)) {
            try {
              final sharedPostModel = PostModel.fromJson(dataMap);
              if (sharedPostModel.id.isNotEmpty) {
                final updatedTabFeeds = Map<String, FeedTabData>.from(updatedState.tabFeeds);
                final allKey = FeedLoaded.tabKey('all', isReels: false);
                if (updatedTabFeeds.containsKey(allKey)) {
                  final tab = updatedTabFeeds[allKey]!;
                  updatedTabFeeds[allKey] = tab.copyWith(
                    posts: [
                      sharedPostModel,
                      ...tab.posts.where((p) => p.id != sharedPostModel.id),
                    ],
                  );
                }
                updatedState = updatedState.copyWith(
                  allPosts: [
                    sharedPostModel,
                    ...updatedState.allPosts.where((p) => p.id != sharedPostModel.id),
                  ],
                  visiblePosts: [
                    sharedPostModel,
                    ...updatedState.visiblePosts.where((p) => p.id != sharedPostModel.id),
                  ],
                  tabFeeds: updatedTabFeeds,
                );
              }
            } catch (_) {}
          }

          emit(updatedState);
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to share post");
      }
    });
    on<DeleteStoryRequested>((event, emit) async {
      try {
        await repository.deleteStory(event.storyId);
        Fluttertoast.showToast(msg: "Story deleted successfully");
        add(FeedRequested(forceRefresh: true));
      } catch (e) {
        emit(FeedFailure(e.toString()));
      }
    });
    on<CommentCountIncremented>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;

      final updatedAllPosts = currentState.allPosts.map((post) {
        if (post.id == event.postId) {
          final currentCount = post.totalCommentCount;
          return post.copyWith(totalCommentCount: currentCount + 1);
        }
        return post;
      }).toList();

      final updatedVisiblePosts = currentState.visiblePosts.map((post) {
        if (post.id == event.postId) {
          final currentCount = post.totalCommentCount;
          return post.copyWith(totalCommentCount: currentCount + 1);
        }
        return post;
      }).toList();

      emit(currentState.copyWith(
        allPosts: updatedAllPosts,
        visiblePosts: updatedVisiblePosts,
      ));
    });
    
    on<CommentCountDecremented>((event, emit) {
      if (state is! FeedLoaded) return;
      final currentState = state as FeedLoaded;

      final updatedAllPosts = currentState.allPosts.map((post) {
        if (post.id == event.postId) {
          final currentCount = post.totalCommentCount;
          return post.copyWith(totalCommentCount: currentCount > 0 ? currentCount - 1 : 0);
        }
        return post;
      }).toList();

      final updatedVisiblePosts = currentState.visiblePosts.map((post) {
        if (post.id == event.postId) {
          final currentCount = post.totalCommentCount;
          return post.copyWith(totalCommentCount: currentCount > 0 ? currentCount - 1 : 0);
        }
        return post;
      }).toList();

      emit(currentState.copyWith(
        allPosts: updatedAllPosts,
        visiblePosts: updatedVisiblePosts,
      ));
    });

  }

  Future<void> _onFeedRequested(FeedRequested event, Emitter<FeedState> emit) async {
    if (_isFetching && !event.forceRefresh) {
      print('⚡ Feed fetch already in progress (skipping duplicate request)');
      return;
    }

    if (!event.forceRefresh &&
        state is FeedLoaded &&
        (state as FeedLoaded).allPosts.isNotEmpty &&
        _lastFetchedAt != null &&
        DateTime.now().difference(_lastFetchedAt!) < _cacheTtl) {
      print('⚡ Using cached feed (skipping redundant reload)');
      return;
    }

    final int requestEpoch = _sessionEpoch;
    _isFetching = true;
    if (state is! FeedLoaded) {
      emit(FeedLoading());
    }
    try {
      // Preserve exact backend order (Unseen-first -> Seen-second); do NOT sort locally.
      final pageRes = await repository.getFeedPage(tab: 'all', limit: 15);
      if (requestEpoch != _sessionEpoch) return;
      final posts = pageRes.posts;
      _lastFetchedAt = DateTime.now();

      List<UserStoryGroup>? stories = await repository.getStories();
      if (requestEpoch != _sessionEpoch) return;
      // Clear local viewed cache once server returns authoritative per-user seen state
      localViewedStoryIds.clear();
      print(
        'Fetched ${posts.length} posts and ${stories?.length ?? 0} stories from repository',
      );
      String userName = await repository.getUserName();
      String userId = await repository.getUserId();

      List<StoryModel?>? userStories = <StoryModel?>[];
      try {
        userStories = await repository.getUserStories(userId);
      } catch (e) {
        print("Error fetching user stories: $e");
      }

      UserDetails details;
      try {
        details = await repository.getAuthUserDetails();
      } catch (e) {
        print("Error fetching /auth/user/me (using fallback): $e");
        details = UserDetails(
          id: userId,
          username: userName,
          fullName: userName,
          profilePicture: '',
          isVerified: false,
        );
      }
      final savedPollSelections = await _loadPollSelections(userId, posts);

      final allTabKey = FeedLoaded.tabKey('all', isReels: false);
      final Map<String, FeedTabData> initialTabFeeds = event.forceRefresh
          ? {}
          : (state is FeedLoaded
              ? Map<String, FeedTabData>.from((state as FeedLoaded).tabFeeds)
              : {});
      initialTabFeeds[allTabKey] = FeedTabData(
        posts: posts,
        nextCursor: pageRes.nextCursor,
        hasNextPage: pageRes.hasNextPage,
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
      );

      if (requestEpoch != _sessionEpoch) return;
      emit(
        FeedLoaded(
          userDetails: details,
          allPosts: posts,
          visiblePosts: posts,
          tabFeeds: initialTabFeeds,
          appliedFilter: state is FeedLoaded ? (state as FeedLoaded).appliedFilter : null,
          selectedPollOptions: savedPollSelections,
          userName: userName,
          userId: userId,
          stories: stories,
          userStories: (userStories ?? const []).whereType<StoryModel>().toList(),
          currentPage: 1,
          hasReachedMax: !pageRes.hasNextPage,
          isLoadingMore: false,
          groupCount: 0,
          connectionsCount: 0,
          friends: const [],
        ),
      );

      List<Friend> friendsList = [];
      int groupCount = 0;
      int connectionsCount = 0;

      try {
        final results = await Future.wait([
          repository.getFriendList().catchError((e) {
            print("Error fetching friends: $e");
            return <Friend>[];
          }),
          getIt<GroupRepository>().getGroups().catchError((e) {
            print("Error fetching groups count: $e");
            return <GroupModel>[];
          }),
          getIt<FollowerRepository>().getFollowingsOfUser(userId).catchError((e) {
            print("Error fetching connections count: $e");
            return <Follower?>[];
          }),
        ]);

        final resFriends = results[0];
        if (resFriends is List) {
          friendsList = resFriends.whereType<Friend>().toList();
        }

        final resGroups = results[1];
        if (resGroups is List) {
          groupCount = resGroups.length;
        }

        final resConns = results[2];
        if (resConns is List) {
          connectionsCount = resConns.length;
        }
      } catch (e) {
        print("Error fetching concurrent metadata: $e");
      }

      if (requestEpoch != _sessionEpoch) return;
      if (state is FeedLoaded) {
        final latest = state as FeedLoaded;
        emit(latest.copyWith(
          groupCount: groupCount,
          connectionsCount: connectionsCount,
          friends: friendsList,
        ));
      }
    } catch (e) {
      if (requestEpoch != _sessionEpoch) return;
      emit(FeedFailure(e.toString()));
      return;
    } finally {
      if (requestEpoch == _sessionEpoch) {
        _isFetching = false;
      }
    }
  }

  bool _isReelVideoPost(PostModel post) {
    if (post.media.isEmpty) return false;
    final lowerType = post.type.toLowerCase();
    if (lowerType == 'image' ||
        lowerType == 'mixed' ||
        lowerType == 'text' ||
        lowerType == 'poll') {
      return false;
    }
    final first = post.media.first;
    final lowerUrl = first.url.toLowerCase();
    if (lowerUrl.endsWith('.jpg') ||
        lowerUrl.endsWith('.jpeg') ||
        lowerUrl.endsWith('.png') ||
        lowerUrl.endsWith('.webp') ||
        lowerUrl.endsWith('.gif') ||
        lowerUrl.endsWith('.heic') ||
        lowerUrl.endsWith('.heif')) {
      return false;
    }
    return lowerType == 'video' || first.mediaType.toLowerCase() == 'video';
  }

  Future<void> _onFeedTabRequested(
    FeedTabRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final key = FeedLoaded.tabKey(event.tab, isReels: event.isReels);
    if (_inFlightTabs.contains(key)) return;

    final currentState = state as FeedLoaded;
    final existing = currentState.tabData(event.tab, isReels: event.isReels);
    if (!event.forceRefresh && existing.hasLoaded) {
      return;
    }

    _inFlightTabs.add(key);
    final loadingMap = Map<String, FeedTabData>.from(currentState.tabFeeds);
    loadingMap[key] = existing.copyWith(isLoading: true, clearError: true);
    emit(currentState.copyWith(tabFeeds: loadingMap));

    try {
      // Omit cursor & page on first load / pull-to-refresh; backend returns Unseen -> Seen
      final res = await repository.getFeedPage(
        tab: event.tab,
        type: event.isReels ? 'video' : null,
        limit: 15,
      );

      if (state is! FeedLoaded) return;
      final latest = state as FeedLoaded;
      final List<PostModel> tabPosts = event.isReels
          ? res.posts.where(_isReelVideoPost).toList()
          : res.posts;
      final updatedMap = Map<String, FeedTabData>.from(latest.tabFeeds);
      updatedMap[key] = FeedTabData(
        posts: tabPosts,
        nextCursor: res.nextCursor,
        hasNextPage: res.hasNextPage,
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
      );

      final mergedPolls = Map<String, String>.from(latest.selectedPollOptions);
      for (final p in res.posts) {
        final voted = p.poll?.userVotedOptionId;
        if (p.poll != null && voted != null && voted.isNotEmpty) {
          mergedPolls[p.poll!.id] = voted;
        }
      }

      final isCommunityFeed = !event.isReels && event.tab == 'all';
      emit(latest.copyWith(
        tabFeeds: updatedMap,
        selectedPollOptions: mergedPolls,
        allPosts: isCommunityFeed ? res.posts : latest.allPosts,
        visiblePosts: isCommunityFeed ? res.posts : latest.visiblePosts,
        hasReachedMax: isCommunityFeed ? !res.hasNextPage : latest.hasReachedMax,
      ));
    } catch (e) {
      if (state is! FeedLoaded) return;
      final latest = state as FeedLoaded;
      final errMap = Map<String, FeedTabData>.from(latest.tabFeeds);
      errMap[key] = latest
          .tabData(event.tab, isReels: event.isReels)
          .copyWith(isLoading: false, error: e.toString());
      emit(latest.copyWith(tabFeeds: errMap));
    } finally {
      _inFlightTabs.remove(key);
    }
  }

  Future<void> _onLoadMoreTabFeedRequested(
    LoadMoreTabFeedRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final key = FeedLoaded.tabKey(event.tab, isReels: event.isReels);
    if (_inFlightTabs.contains(key)) return;

    final currentState = state as FeedLoaded;
    final tabData = currentState.tabData(event.tab, isReels: event.isReels);
    if (!tabData.hasNextPage ||
        tabData.nextCursor.isEmpty ||
        tabData.isLoadingMore ||
        tabData.isLoading) {
      return;
    }

    _inFlightTabs.add(key);
    final loadingMap = Map<String, FeedTabData>.from(currentState.tabFeeds);
    loadingMap[key] = tabData.copyWith(isLoadingMore: true);
    emit(currentState.copyWith(tabFeeds: loadingMap));

    try {
      final res = await repository.getFeedPage(
        tab: event.tab,
        type: event.isReels ? 'video' : null,
        cursor: tabData.nextCursor,
        limit: 15,
      );

      if (state is! FeedLoaded) return;
      final latest = state as FeedLoaded;
      final latestTab = latest.tabData(event.tab, isReels: event.isReels);

      final existingIds = latestTab.posts.map((p) => p.id).toSet();
      final incomingPosts = event.isReels
          ? res.posts.where(_isReelVideoPost)
          : res.posts;
      final uniqueNew = incomingPosts
          .where((p) => p.id.isNotEmpty && !existingIds.contains(p.id))
          .toList();

      final combined = List<PostModel>.from(latestTab.posts)..addAll(uniqueNew);
      final bool moreAvailable =
          res.hasNextPage && res.nextCursor.isNotEmpty && uniqueNew.isNotEmpty;

      final updatedMap = Map<String, FeedTabData>.from(latest.tabFeeds);
      updatedMap[key] = latestTab.copyWith(
        posts: combined,
        nextCursor: moreAvailable ? res.nextCursor : '',
        hasNextPage: moreAvailable,
        isLoadingMore: false,
      );

      final isCommunityFeed = !event.isReels && event.tab == 'all';
      emit(latest.copyWith(
        tabFeeds: updatedMap,
        allPosts: isCommunityFeed ? combined : latest.allPosts,
        visiblePosts: isCommunityFeed ? combined : latest.visiblePosts,
        hasReachedMax: isCommunityFeed ? !moreAvailable : latest.hasReachedMax,
        isLoadingMore: isCommunityFeed ? false : latest.isLoadingMore,
      ));
    } catch (_) {
      if (state is! FeedLoaded) return;
      final latest = state as FeedLoaded;
      final errMap = Map<String, FeedTabData>.from(latest.tabFeeds);
      errMap[key] = latest
          .tabData(event.tab, isReels: event.isReels)
          .copyWith(isLoadingMore: false);
      emit(latest.copyWith(tabFeeds: errMap));
    } finally {
      _inFlightTabs.remove(key);
    }
  }

  void _onLoadMoreFeedRequested(
    LoadMoreFeedRequested event,
    Emitter<FeedState> emit,
  ) async {
    await _onLoadMoreTabFeedRequested(
      LoadMoreTabFeedRequested(tab: 'all', isReels: false),
      emit,
    );
  }

  PostModel? _findPostInState(FeedLoaded state, String postId) {
    for (final p in state.allPosts) {
      if (p.id == postId) return p;
    }
    for (final tab in state.tabFeeds.values) {
      for (final p in tab.posts) {
        if (p.id == postId) return p;
      }
    }
    return null;
  }

  FeedLoaded _mapPostsInState(
    FeedLoaded state,
    PostModel Function(PostModel) transform,
  ) {
    final updatedAll = state.allPosts.map(transform).toList();
    final updatedVisible = state.visiblePosts.map(transform).toList();
    final updatedTabs = state.tabFeeds.map(
      (k, v) => MapEntry(k, v.copyWith(posts: v.posts.map(transform).toList())),
    );
    return state.copyWith(
      allPosts: updatedAll,
      visiblePosts: updatedVisible,
      tabFeeds: updatedTabs,
    );
  }

  void _onSearchChanged(
    FeedSearchRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;

    final currentState = state as FeedLoaded;

    final query = event.query.toLowerCase().trim();
    String userName = await repository.getUserName();
    String userId = await repository.getUserId();

    final filtered = query.isEmpty
        ? currentState.allPosts
        : currentState.allPosts.where((post) {
            return post.caption.toLowerCase().contains(query) ||
                post.user!.username.toLowerCase().contains(query) ||
                post.hashtags.any(
                  (h) => h.name.toLowerCase().contains(query),
                );
          }).toList();

    emit(
      currentState.copyWith(
        visiblePosts: filtered,
        userName: userName,
        userId: userId,
      ),
    );
  }

  void _onFilterChanged(FilterChanged event, Emitter<FeedState> emit) async {
    if (state is! FeedLoaded) return;

    final currentState = state as FeedLoaded;
    final filter = event.filter;

    List<PostModel> filteredPosts;

    switch (filter) {
      case 'Community':
        filteredPosts = currentState.allPosts;
        break;
      case 'Following':
        filteredPosts = currentState.allPosts
            .where((post) => post.user?.isFollowing == true)
            .toList();
        break;
      case 'Connections':
        filteredPosts = currentState.allPosts
            .where((post) => post.user?.isFollowing == true && post.user?.isFollowedBy == true)
            .toList();
        break;
      case 'Groups':
        filteredPosts = currentState.allPosts
            .where((post) =>
                post.audienceType.toLowerCase() == 'group' ||
                post.audienceType.toLowerCase() == 'groups')
            .toList();
        break;
      default:
        switch (filter) {
          case 'Most Recent':
            filteredPosts = List.from(currentState.allPosts)
              ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
            break;
          case 'Most Liked':
            filteredPosts = List.from(currentState.allPosts)
              ..sort((a, b) => b.totalLikeCount.compareTo(a.totalLikeCount));
            break;
          case 'Most Commented':
            filteredPosts = List.from(currentState.allPosts)
              ..sort((a, b) => b.totalCommentCount.compareTo(a.totalCommentCount));
            break;
          default:
            filteredPosts = currentState.allPosts;
        }
    }

    emit(
      currentState.copyWith(
        visiblePosts: filteredPosts,
        appliedFilter: filter,
      ),
    );
  }

  Future<Map<String, String>> _loadPollSelections(
    String userId,
    List<PostModel> posts,
  ) async {
    final Map<String, String> selections = {};
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('saved_poll_votes_$userId');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (k != null && v != null && v.toString().isNotEmpty) {
              selections[k.toString()] = v.toString();
            }
          });
        }
      }
    } catch (_) {}
    for (final p in posts) {
      final voted = p.poll?.userVotedOptionId;
      if (p.poll != null && voted != null && voted.isNotEmpty) {
        selections[p.poll!.id] = voted;
      }
    }
    return selections;
  }

  Future<void> _savePollSelections(
    String userId,
    Map<String, String> selections,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_poll_votes_$userId', jsonEncode(selections));
    } catch (_) {}
  }

  void _onPollOptionSelected(
    PollOptionSelected event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;

    final currentState = state as FeedLoaded;

    // 1. Update UI Map (Use pollId as key to track which option was picked for THIS poll)
    final newSelections = Map<String, String>.from(
      currentState.selectedPollOptions,
    );

    // Save old state for error recovery
    final String? oldSelection = newSelections[event.pollId];
    if (oldSelection == event.optionId) return;

    List<PostModel> updatePollCounts(List<PostModel> posts, String? prevId, String? nextId) {
      return posts.map((post) {
        if (post.poll == null || post.poll!.id != event.pollId) return post;
        final updatedOptions = post.poll!.options.map((opt) {
          int count = opt.voteCount;
          if (prevId != null && opt.id == prevId && count > 0) count -= 1;
          if (nextId != null && opt.id == nextId) count += 1;
          return opt.copyWith(
            voteCount: count,
            isVoted: nextId != null && opt.id == nextId,
          );
        }).toList();
        final newTotal = updatedOptions.fold(0, (sum, o) => sum + o.voteCount);
        return post.copyWith(
          poll: post.poll!.copyWith(
            options: updatedOptions,
            totalVotes: newTotal,
            hasVoted: nextId != null && nextId.isNotEmpty,
            userVotedOptionId: nextId,
          ),
        );
      }).toList();
    }

    // Optimistic update: Mark the option as selected & update vote counts across all tabs
    newSelections[event.pollId] = event.optionId;
    emit(_mapPostsInState(currentState, (post) {
      if (post.poll == null || post.poll!.id != event.pollId) return post;
      return updatePollCounts([post], oldSelection, event.optionId).first;
    }).copyWith(selectedPollOptions: newSelections));

    // Log to verify - you will see they are now correct
    print(
      "Voting on Poll: ${event.pollId} with Option: ${event.optionId} for Post: ${event.postId}",
    );

    try {
      // 2. Call API with correct order
      // Ensure setVotOnPoll takes (pollId, optionId)
      final response = await repository.setVotOnPoll(
        event.pollId,
        event.optionId,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception("API Error");
      }
      await _savePollSelections(currentState.userId ?? '', newSelections);
    } catch (e) {
      // 3. Revert UI on failure
      final latestState = state is FeedLoaded ? state as FeedLoaded : currentState;
      final reverted = Map<String, String>.from(latestState.selectedPollOptions);
      if (oldSelection == null) {
        reverted.remove(event.pollId);
      } else {
        reverted[event.pollId] = oldSelection;
      }
      emit(_mapPostsInState(latestState, (post) {
        if (post.poll == null || post.poll!.id != event.pollId) return post;
        return updatePollCounts([post], event.optionId, oldSelection).first;
      }).copyWith(selectedPollOptions: reverted));

      Fluttertoast.showToast(msg: "Vote failed. Please try again.");
    }
  }

  Future<void> _onPostReactionToggled(
    PostReactionToggled event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Find the post across all loaded tabs (including Following, Connections, Groups, Reels)
    final oldPost = _findPostInState(currentState, event.postId);
    if (oldPost == null) return;
    final String oldReaction = oldPost.userReaction.toLowerCase();
    final int oldLikeCount = oldPost.totalLikeCount;
    final Map<String, int> oldReactions = Map<String, int>.from(oldPost.reactions);
    final Map<String, int> newReactions = Map<String, int>.from(oldPost.reactions);

    // Calculate new values optimistically
    String newReaction = '';
    int newLikeCount = oldLikeCount;
    final targetReaction = event.reaction.toLowerCase();

    if (event.isRemoving) {
      newReaction = '';
      newLikeCount = (oldLikeCount > 0) ? oldLikeCount - 1 : 0;
      if (oldReaction.isNotEmpty) {
        final prevCount = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prevCount > 0 ? prevCount - 1 : 0;
      }
    } else {
      newReaction = targetReaction;
      if (oldReaction.isNotEmpty && oldReaction != targetReaction) {
        // Switching reaction: old - 1, new + 1, total stays same
        final prevCount = newReactions[oldReaction] ?? 0;
        newReactions[oldReaction] = prevCount > 0 ? prevCount - 1 : 0;
        newReactions[targetReaction] = (newReactions[targetReaction] ?? 0) + 1;
      } else if (oldReaction.isEmpty) {
        // Brand new reaction: new + 1, total + 1
        newLikeCount = oldLikeCount + 1;
        newReactions[targetReaction] = (newReactions[targetReaction] ?? 0) + 1;
      }
    }

    // Update the post optimistically across all loaded tabs
    final updatedPost = oldPost.copyWith(
      userReaction: newReaction,
      isReacted: newReaction.isNotEmpty,
      totalLikeCount: newLikeCount,
      reactions: newReactions,
    );

    emit(_mapPostsInState(
      currentState,
      (p) => p.id == event.postId ? updatedPost : p,
    ));

    try {
      dynamic response;
      if (event.isRemoving) {
        response = await repository.removePostReaction(event.postId);
      } else {
        response = await repository.setPostReaction(
          postId: event.postId,
          reaction: targetReaction,
        );
      }

      // Log the API response to the console as requested by the user
      print("🚀 API RESPONSE FOR POST REACTION ($targetReaction, removing=${event.isRemoving}): $response");
      
    } catch (e) {
      // Revert if API fails
      print("❌ POST REACTION API FAILED: $e. Reverting to old state.");
      final revertedPost = oldPost.copyWith(
        userReaction: oldPost.userReaction,
        isReacted: oldPost.isReacted,
        totalLikeCount: oldLikeCount,
        reactions: oldReactions,
      );

      if (state is FeedLoaded) {
        final stateNow = state as FeedLoaded;
        emit(_mapPostsInState(
          stateNow,
          (p) => p.id == event.postId ? revertedPost : p,
        ));
      }
      
      Fluttertoast.showToast(msg: "Failed to update reaction.");
    }
  }

  Future<void> _onCommentSubmitted(
    CommentSubmitted event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    try {
      await repository.createComment(
        postId: event.postId,
        message: event.message,
      );
      // Don't call FeedRequested() here — local CommentCountIncremented already updated the count
    } catch (e) {
      emit(FeedFailure(e.toString()));
    }
  }

  void _onUpdatePostCommentCount(
    UpdatePostCommentCount event,
    Emitter<FeedState> emit,
  ) {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;
    emit(_mapPostsInState(currentState, (post) {
      if (post.id == event.postId) {
        final next = post.totalCommentCount + event.delta;
        return post.copyWith(totalCommentCount: next < 0 ? 0 : next);
      }
      return post;
    }));
  }

  void _onSetPostCommentCount(
    SetPostCommentCount event,
    Emitter<FeedState> emit,
  ) {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;
    emit(_mapPostsInState(currentState, (post) {
      if (post.id == event.postId) {
        return post.copyWith(totalCommentCount: event.count);
      }
      return post;
    }));
  }

  void _onFetchFriends(FetchFriendsData event, Emitter<FeedState> emit) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Set loading for friends only
    emit(currentState.copyWith(isLoadingFriends: true));

    try {
      final friends = await repository.getFriendList(); // Assuming this exists
      emit(currentState.copyWith(friends: friends, isLoadingFriends: false));
    } catch (e) {
      emit(currentState.copyWith(isLoadingFriends: false));
      // Optionally emit a side-effect error
    }
  }

  bool? _extractIsSavedFromResponse(dynamic response) {
    if (response is Map) {
      final data = response['data'];
      if (data is Map) {
        if (data['is_saved'] is bool) return data['is_saved'] as bool;
        final action = data['action']?.toString().toLowerCase();
        if (action == 'unsaved') return false;
        if (action == 'saved') return true;
      }
      if (response['is_saved'] is bool) return response['is_saved'] as bool;
      final action = response['action']?.toString().toLowerCase();
      if (action == 'unsaved') return false;
      if (action == 'saved') return true;
    }
    return null;
  }

  Future<void> _onSavePosById(SavePostById event, Emitter<FeedState> emit) async {
    PostModel? oldPost;
    if (state is FeedLoaded) {
      oldPost = _findPostInState(state as FeedLoaded, event.postId);
    }

    final bool wasSaved = event.isCurrentlySaved ?? oldPost?.isSaved ?? false;
    final bool nextIsSaved = !wasSaved;

    if (oldPost != null && state is FeedLoaded) {
      emit(_mapPostsInState(
        state as FeedLoaded,
        (p) => p.id == event.postId ? p.copyWith(isSaved: nextIsSaved) : p,
      ));
    }

    try {
      final response = wasSaved
          ? await repository.unsavePostById(event.postId)
          : await repository.savePostById(event.postId);
      final bool finalSaved =
          _extractIsSavedFromResponse(response) ?? nextIsSaved;

      if (state is FeedLoaded) {
        emit(_mapPostsInState(
          state as FeedLoaded,
          (p) => p.id == event.postId ? p.copyWith(isSaved: finalSaved) : p,
        ));
      }
      event.onCompleted?.call(finalSaved);
      Fluttertoast.showToast(
        msg: finalSaved ? "Post saved" : "Removed from saved posts",
      );
    } catch (e) {
      if (oldPost != null && state is FeedLoaded) {
        emit(_mapPostsInState(
          state as FeedLoaded,
          (p) => p.id == event.postId ? p.copyWith(isSaved: wasSaved) : p,
        ));
      }
      Fluttertoast.showToast(msg: "Failed to update saved status");
    }
  }

  FeedLoaded _invalidateRelationshipTabs(FeedLoaded currentState) {
    final cleanedTabs = Map<String, FeedTabData>.from(currentState.tabFeeds)
      ..remove(FeedLoaded.tabKey('following', isReels: false))
      ..remove(FeedLoaded.tabKey('following', isReels: true))
      ..remove(FeedLoaded.tabKey('connections', isReels: false))
      ..remove(FeedLoaded.tabKey('connections', isReels: true));
    return currentState.copyWith(tabFeeds: cleanedTabs);
  }

  Future<void> _onFollowUserRequested(
    FollowUserRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Save previous user models for reversion on failure
    final Map<String, UserModel> originalUsers = {};
    void captureOriginal(PostModel post) {
      if (post.user?.id == event.userId && post.user != null) {
        originalUsers[post.id] = post.user!;
      }
    }
    for (final post in currentState.allPosts) {
      captureOriginal(post);
    }
    for (final tab in currentState.tabFeeds.values) {
      for (final post in tab.posts) {
        captureOriginal(post);
      }
    }

    // Optimistic update: instant Follow across all loaded tabs (backend follows immediately)
    emit(_mapPostsInState(currentState, (post) {
      PostModel next = post;
      if (next.user?.id == event.userId && next.user != null) {
        next = next.copyWith(
          user: next.user!.copyWith(
            isFollowing: true,
            followRequested: false,
          ),
        );
      }
      if (next.sharedPost?.user?.id == event.userId &&
          next.sharedPost?.user != null) {
        next = next.copyWith(
          sharedPost: next.sharedPost!.copyWith(
            user: next.sharedPost!.user!.copyWith(
              isFollowing: true,
              followRequested: false,
            ),
          ),
        );
      }
      return next;
    }));

    try {
      final followerRepo = getIt<FollowerRepository>();
      await followerRepo.followRequestSend(event.userId);
      ProfileBloc.clearCache();
      _lastFetchedAt = null;
      if (state is FeedLoaded) {
        emit(_invalidateRelationshipTabs(state as FeedLoaded));
      }
    } catch (e) {
      print("❌ Error following user: $e");
      Fluttertoast.showToast(msg: "Failed to follow user");

      // Revert across all loaded tabs
      if (state is FeedLoaded) {
        emit(_mapPostsInState(state as FeedLoaded, (post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }));
      }
    }
  }

  Future<void> _onUnfollowUserRequested(
    UnfollowUserRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Save previous user models for reversion on failure
    final Map<String, UserModel> originalUsers = {};
    void captureOriginal(PostModel post) {
      if (post.user?.id == event.userId && post.user != null) {
        originalUsers[post.id] = post.user!;
      }
    }
    for (final post in currentState.allPosts) {
      captureOriginal(post);
    }
    for (final tab in currentState.tabFeeds.values) {
      for (final post in tab.posts) {
        captureOriginal(post);
      }
    }

    // Optimistic update: Unfollow across all loaded tabs
    emit(_mapPostsInState(currentState, (post) {
      PostModel next = post;
      if (next.user?.id == event.userId && next.user != null) {
        next = next.copyWith(
          user: next.user!.copyWith(
            isFollowing: false,
            followRequested: false,
          ),
        );
      }
      if (next.sharedPost?.user?.id == event.userId &&
          next.sharedPost?.user != null) {
        next = next.copyWith(
          sharedPost: next.sharedPost!.copyWith(
            user: next.sharedPost!.user!.copyWith(
              isFollowing: false,
              followRequested: false,
            ),
          ),
        );
      }
      return next;
    }));

    try {
      final followerRepo = getIt<FollowerRepository>();
      await followerRepo.unFollowRequest(event.userId);
      ProfileBloc.clearCache();
      _lastFetchedAt = null;
      if (state is FeedLoaded) {
        emit(_invalidateRelationshipTabs(state as FeedLoaded));
      }
    } catch (e) {
      print("❌ Error unfollowing user: $e");
      Fluttertoast.showToast(msg: "Failed to unfollow user");

      // Revert across all loaded tabs
      if (state is FeedLoaded) {
        emit(_mapPostsInState(state as FeedLoaded, (post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }));
      }
    }
  }
}
