import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/video_preloader.dart';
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

class FeedBloc extends Bloc<FeedEvent, FeedState> {
  final FeedRepository repository;
  DateTime? _lastFetchedAt;
  bool _isFetching = false;
  static const Duration _cacheTtl = Duration(minutes: 2);

  FeedBloc(this.repository) : super(FeedInitial()) {
    on<FeedRequested>(_onFeedRequested);
    on<ResetFeedRequested>((event, emit) {
      _lastFetchedAt = null;
      _isFetching = false;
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
      emit(currentState.copyWith(
        allPosts: updatedAll,
        visiblePosts: updatedVisible,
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

          // Update original post's share_count immediately
          List<PostModel> updatedAll = currentState.allPosts.map((p) {
            if (p.id == event.postId) {
              return p.copyWith(
                totalShareCount: serverShareCount ?? (p.totalShareCount + 1),
              );
            }
            return p;
          }).toList();

          List<PostModel> updatedVisible = currentState.visiblePosts.map((p) {
            if (p.id == event.postId) {
              return p.copyWith(
                totalShareCount: serverShareCount ?? (p.totalShareCount + 1),
              );
            }
            return p;
          }).toList();

          // Prepend newly created share post to feed unless visibility is private
          if (event.visibility.toLowerCase() != 'private' &&
              dataMap != null &&
              (dataMap['id']?.toString().isNotEmpty ?? false)) {
            try {
              final sharedPostModel = PostModel.fromJson(dataMap);
              if (sharedPostModel.id.isNotEmpty) {
                updatedAll = [
                  sharedPostModel,
                  ...updatedAll.where((p) => p.id != sharedPostModel.id),
                ];
                updatedVisible = [
                  sharedPostModel,
                  ...updatedVisible.where((p) => p.id != sharedPostModel.id),
                ];
              }
            } catch (_) {}
          }

          emit(currentState.copyWith(
            allPosts: updatedAll,
            visiblePosts: updatedVisible,
          ));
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

    _isFetching = true;
    if (state is! FeedLoaded) {
      emit(FeedLoading());
    }
    try {
      List<PostModel>? posts = await repository.getFeed(page: 1, limit: 15);
      posts ??= [];
      posts.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      _lastFetchedAt = DateTime.now();

      List<UserStoryGroup>? stories = await repository.getStories();
      // Clear local viewed cache once server returns authoritative per-user seen state
      localViewedStoryIds.clear();
      print(
        'Fetched ${posts.length} posts and ${stories?.length ?? 0} stories from repository',
      );
      String userName = await repository.getUserName();
      String userId = await repository.getUserId();

      List<StoryModel?>? userStories = await repository.getUserStories(userId);
      UserDetails details = await repository.getAuthUserDetails();
      final savedPollSelections = await _loadPollSelections(userId, posts);
      print('Fetched ${posts.length} posts from repository');

      emit(
        FeedLoaded(
          userDetails: details,
          allPosts: posts.isEmpty ? [] : posts,
          visiblePosts: posts,
          appliedFilter: null,
          selectedPollOptions: savedPollSelections,
          userName: userName,
          userId: userId,
          stories: stories,
          userStories: userStories.whereType<StoryModel>().toList(),
          currentPage: 1,
          hasReachedMax: posts.isEmpty,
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

      emit(
        FeedLoaded(
          userDetails: details,
          allPosts: posts.isEmpty ? [] : posts,
          visiblePosts: posts,
          appliedFilter: null,
          selectedPollOptions: state is FeedLoaded
              ? (state as FeedLoaded).selectedPollOptions
              : savedPollSelections,
          userName: userName,
          userId: userId,
          stories: stories,
          userStories: userStories.whereType<StoryModel>().toList(),
          currentPage: 1,
          hasReachedMax: posts.isEmpty,
          isLoadingMore: false,
          groupCount: groupCount,
          connectionsCount: connectionsCount,
          friends: friendsList,
        ),
      );
    } catch (e) {
      emit(FeedFailure(e.toString()));
      return;
    } finally {
      _isFetching = false;
    }
  }

  void _onLoadMoreFeedRequested(
    LoadMoreFeedRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    if (currentState.hasReachedMax || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    try {
      final nextPage = currentState.currentPage + 1;
      List<PostModel>? newPosts = await repository.getFeed(page: nextPage, limit: 15);

      if (newPosts != null && newPosts.isNotEmpty) {
        // Filter out duplicates by post.id so identical posts from repeated pages don't loop
        final existingIds = currentState.allPosts.map((p) => p.id).toSet();
        final uniqueNewPosts = newPosts.where((p) => p.id.isNotEmpty && !existingIds.contains(p.id)).toList();

        // If backend returned only duplicates (page parameter ignored), stop pagination gracefully
        if (uniqueNewPosts.isEmpty) {
          print("⚠️ Feed pagination: All fetched posts are duplicates. Backend repeated page. Halting pagination.");
          emit(currentState.copyWith(
            hasReachedMax: true,
            isLoadingMore: false,
          ));
          return;
        }

        final videoPosts = uniqueNewPosts.where((post) =>
            post.type == 'video' ||
            (post.media.isNotEmpty && post.media[0].mediaType == 'video'))
        .toList();
        for (var i = 0; i < videoPosts.length && i < 3; i++) {
          if (videoPosts[i].media.isNotEmpty) {
            VideoPreloader.preload(videoPosts[i].media[0].url);
          }
        }

        final updatedPosts = List<PostModel>.from(currentState.allPosts)..addAll(uniqueNewPosts);
        emit(currentState.copyWith(
          allPosts: updatedPosts,
          visiblePosts: updatedPosts,
          currentPage: nextPage,
          hasReachedMax: uniqueNewPosts.length < 5,
          isLoadingMore: false,
        ));
      } else {
        emit(currentState.copyWith(
          hasReachedMax: true,
          isLoadingMore: false,
        ));
      }
    } catch (e) {
      emit(currentState.copyWith(isLoadingMore: false));
    }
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

    List<PostModel> _updatePollCounts(List<PostModel> posts, String? prevId, String? nextId) {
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

    // Optimistic update: Mark the option as selected & update vote counts
    newSelections[event.pollId] = event.optionId;
    final updatedAll = _updatePollCounts(currentState.allPosts, oldSelection, event.optionId);
    final updatedVisible = _updatePollCounts(currentState.visiblePosts, oldSelection, event.optionId);

    emit(currentState.copyWith(
      selectedPollOptions: newSelections,
      allPosts: updatedAll,
      visiblePosts: updatedVisible,
    ));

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
      emit(latestState.copyWith(
        selectedPollOptions: reverted,
        allPosts: _updatePollCounts(latestState.allPosts, event.optionId, oldSelection),
        visiblePosts: _updatePollCounts(latestState.visiblePosts, event.optionId, oldSelection),
      ));

      Fluttertoast.showToast(msg: "Vote failed. Please try again.");
    }
  }

  Future<void> _onPostReactionToggled(
    PostReactionToggled event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Find the post
    final postIndex = currentState.allPosts.indexWhere((p) => p.id == event.postId);
    if (postIndex == -1) return;

    final oldPost = currentState.allPosts[postIndex];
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

    // Update the post optimistically
    final updatedPost = oldPost.copyWith(
      userReaction: newReaction,
      totalLikeCount: newLikeCount,
      reactions: newReactions,
    );

    // Update both lists
    final updatedAllPosts = List<PostModel>.from(currentState.allPosts);
    updatedAllPosts[postIndex] = updatedPost;

    final updatedVisiblePosts = currentState.visiblePosts.map((p) {
      return p.id == event.postId ? updatedPost : p;
    }).toList();

    // Emit updated state immediately for a fast, lag-free UI update
    emit(currentState.copyWith(
      allPosts: updatedAllPosts,
      visiblePosts: updatedVisiblePosts,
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
        totalLikeCount: oldLikeCount,
        reactions: oldReactions,
      );

      if (state is FeedLoaded) {
        final stateNow = state as FeedLoaded;
        final idx = stateNow.allPosts.indexWhere((p) => p.id == event.postId);
        if (idx != -1) {
          final revertedAll = List<PostModel>.from(stateNow.allPosts);
          revertedAll[idx] = revertedPost;
          final revertedVisible = stateNow.visiblePosts.map((p) {
            return p.id == event.postId ? revertedPost : p;
          }).toList();
          emit(stateNow.copyWith(
            allPosts: revertedAll,
            visiblePosts: revertedVisible,
          ));
        }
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

    final updatedAllPosts = currentState.allPosts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(totalCommentCount: post.totalCommentCount + event.delta);
      }
      return post;
    }).toList();

    final updatedVisiblePosts = currentState.visiblePosts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(totalCommentCount: post.totalCommentCount + event.delta);
      }
      return post;
    }).toList();

    emit(currentState.copyWith(
      allPosts: updatedAllPosts,
      visiblePosts: updatedVisiblePosts,
    ));
  }

  void _onSetPostCommentCount(
    SetPostCommentCount event,
    Emitter<FeedState> emit,
  ) {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    final updatedAllPosts = currentState.allPosts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(totalCommentCount: event.count);
      }
      return post;
    }).toList();

    final updatedVisiblePosts = currentState.visiblePosts.map((post) {
      if (post.id == event.postId) {
        return post.copyWith(totalCommentCount: event.count);
      }
      return post;
    }).toList();

    emit(currentState.copyWith(
      allPosts: updatedAllPosts,
      visiblePosts: updatedVisiblePosts,
    ));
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

  void _onSavePosById(SavePostById event, Emitter<FeedState> emit) async {
    if (state is! FeedLoaded) return;

    try {
      final response = await repository.savePostById(event.postId);
      // Optionally show a success message or update UI
      if (response != null) {
        // emit(SavePostSuccess("The data is saved")); // Trigger a UI update if needed
      } else {
        // emit(SavePostError('Failed to save post'));
      }
    } catch (e) {
      emit(FeedFailure(e.toString()));
    }
  }

  Future<void> _onFollowUserRequested(
    FollowUserRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Save previous user models for regression/reversion on failure
    final Map<String, UserModel> originalUsers = {};
    for (var post in currentState.allPosts) {
      if (post.user?.id == event.userId && post.user != null) {
        originalUsers[post.id] = post.user!;
      }
    }

    // Optimistic update: Follow
    final updatedAllPosts = currentState.allPosts.map((post) {
      if (post.user?.id == event.userId) {
        final updatedUser = post.user!.copyWith(
          isFollowing: post.user!.isFollowedBy ? true : false,
          followRequested: post.user!.isFollowedBy ? false : true,
        );
        return post.copyWith(user: updatedUser);
      }
      return post;
    }).toList();

    final updatedVisiblePosts = currentState.visiblePosts.map((post) {
      if (post.user?.id == event.userId) {
        final updatedUser = post.user!.copyWith(
          isFollowing: post.user!.isFollowedBy ? true : false,
          followRequested: post.user!.isFollowedBy ? false : true,
        );
        return post.copyWith(user: updatedUser);
      }
      return post;
    }).toList();

    emit(currentState.copyWith(
      allPosts: updatedAllPosts,
      visiblePosts: updatedVisiblePosts,
    ));

    try {
      final followerRepo = getIt<FollowerRepository>();
      await followerRepo.followRequestSend(event.userId);
    } catch (e) {
      print("❌ Error following user: $e");
      Fluttertoast.showToast(msg: "Failed to follow user");

      // Revert to original state
      if (state is FeedLoaded) {
        final stateNow = state as FeedLoaded;
        final revertedAll = stateNow.allPosts.map((post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }).toList();

        final revertedVisible = stateNow.visiblePosts.map((post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }).toList();

        emit(stateNow.copyWith(
          allPosts: revertedAll,
          visiblePosts: revertedVisible,
        ));
      }
    }
  }

  Future<void> _onUnfollowUserRequested(
    UnfollowUserRequested event,
    Emitter<FeedState> emit,
  ) async {
    if (state is! FeedLoaded) return;
    final currentState = state as FeedLoaded;

    // Save previous user models for regression/reversion on failure
    final Map<String, UserModel> originalUsers = {};
    for (var post in currentState.allPosts) {
      if (post.user?.id == event.userId && post.user != null) {
        originalUsers[post.id] = post.user!;
      }
    }

    // Optimistic update: Unfollow
    final updatedAllPosts = currentState.allPosts.map((post) {
      if (post.user?.id == event.userId) {
        final updatedUser = post.user!.copyWith(
          isFollowing: false,
          followRequested: false,
        );
        return post.copyWith(user: updatedUser);
      }
      return post;
    }).toList();

    final updatedVisiblePosts = currentState.visiblePosts.map((post) {
      if (post.user?.id == event.userId) {
        final updatedUser = post.user!.copyWith(
          isFollowing: false,
          followRequested: false,
        );
        return post.copyWith(user: updatedUser);
      }
      return post;
    }).toList();

    emit(currentState.copyWith(
      allPosts: updatedAllPosts,
      visiblePosts: updatedVisiblePosts,
    ));

    try {
      final followerRepo = getIt<FollowerRepository>();
      await followerRepo.unFollowRequest(event.userId);
    } catch (e) {
      print("❌ Error unfollowing user: $e");
      Fluttertoast.showToast(msg: "Failed to unfollow user");

      // Revert to original state
      if (state is FeedLoaded) {
        final stateNow = state as FeedLoaded;
        final revertedAll = stateNow.allPosts.map((post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }).toList();

        final revertedVisible = stateNow.visiblePosts.map((post) {
          if (post.user?.id == event.userId && originalUsers.containsKey(post.id)) {
            return post.copyWith(user: originalUsers[post.id]);
          }
          return post;
        }).toList();

        emit(stateNow.copyWith(
          allPosts: revertedAll,
          visiblePosts: revertedVisible,
        ));
      }
    }
  }
}
