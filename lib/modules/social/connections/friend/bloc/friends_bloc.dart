import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

class FriendsBloc extends Bloc<FriendsEvent, FriendsState> {
  final FriendRepository friendRepository;
  FriendsBloc(this.friendRepository) : super(FriendsInitial()) {
    on<ResetFriendsRequested>((event, emit) => emit(FriendsInitial()));

    // 1. Initial Data Fetch
    on<FetchFriendsData>((event, emit) async {
      final isFirstLoad = state is! FriendsLoaded;
      if (isFirstLoad) emit(FriendsLoading());
      try {
        final results = await Future.wait([
          friendRepository.getFriendsReqRe().catchError((_) => <FriendRequest>[]),
          friendRepository.getFriendsReqSent().catchError((_) => <FriendRequest>[]),
          friendRepository.getFriendSuggestion().catchError((_) => <FriendSuggestion>[]),
          friendRepository.getFriends().catchError((_) => <Friend>[]),
        ]);
        final requests = results[0] as List<FriendRequest>?;
        final sentRequests = results[1] as List<FriendRequest>;
        final suggestions = results[2] as List<FriendSuggestion>?;
        final friends = results[3] as List<Friend>?;

        emit(
          FriendsLoaded(
            suggestions: suggestions ?? const [],
            friendRequests: requests ?? const [],
            sentRequests: sentRequests,
            friends: friends ?? const [],
          ),
        );
      } catch (e) {
        print('Error fetching friends data: $e');
        emit(FriendsError(e.toString()));
      }
    });

    // 2. Accept Request
    on<AcceptFriendRequest>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;

      final optimistic = currentState
          .updateRequest(
            event.id,
            (r) => r.copyWith(friendshipStatus: "accepted"),
          )
          .updateSuggestion(
            event.friendId,
            (s) => s.copyWith(friendshipStatus: "accepted", isFollowing: true),
          );
      emit(optimistic);
      try {
        final targetId = event.id.trim().isNotEmpty ? event.id : event.friendId;
        final response = await friendRepository.sendFriendRequestAccept(
          targetId,
          event.friendId,
          "FRIENDS",
        );
        final bool isSuccess = response is bool
            ? response
            : (response is Map
                ? (response['status'] == null ||
                    response['status'] == 200 ||
                    response['status'] == 201)
                : response != null);
        if (isSuccess) {
          ProfileBloc.clearCache();
          FeedBloc.syncUserFollow(
            event.friendId,
            isFollowing: true,
            invalidateRelationshipTabs: true,
          );
          Fluttertoast.showToast(msg: "Friend request accepted");
        } else {
          Fluttertoast.showToast(msg: "Failed to accept friend request");
          emit(currentState);
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to accept friend request");
        emit(currentState);
      }
    });

    // 3. Reject Request
    on<RejectFriendRequest>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      emit(currentState.updateOrRemoveRequest(event.id));
      try {
        final success = await friendRepository.sendFriendRequestReject(
          event.id,
        );
        if (success) {
          ProfileBloc.clearCache();
          Fluttertoast.showToast(msg: "Request declined");
        } else {
          Fluttertoast.showToast(msg: "Failed to decline request");
          emit(currentState);
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to decline request");
        emit(currentState);
      }
    });

    // 4. Add Friend (backend auto-follows on Connect)
    on<AddFriend>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;

      emit(
        currentState.updateSuggestion(
          event.friendId,
          (s) => s.copyWith(
            friendshipStatus: "pending",
            friendRequestDirection: "sent",
            isFollowing: true,
          ),
        ),
      );
      try {
        final response = await friendRepository.sendFriendRequest(
          event.friendId,
        );
        ProfileBloc.clearCache();
        FeedBloc.syncUserFollow(
          event.friendId,
          isFollowing: true,
          invalidateRelationshipTabs: true,
        );
        String newReqId = '';
        if (response is Map && response['data'] is Map) {
          newReqId = (response['data'] as Map)['id']?.toString() ?? '';
        }
        if (state is FriendsLoaded) {
          emit(
            (state as FriendsLoaded).updateSuggestion(
              event.friendId,
              (s) => s.copyWith(
                friendshipStatus: "pending",
                friendRequestDirection: "sent",
                friendRequestId: newReqId.isNotEmpty ? newReqId : s.friendRequestId,
                isFollowing: true,
              ),
            ),
          );
        }
        Fluttertoast.showToast(msg: "Connection request sent");
      } on ApiException catch (e) {
        if (e.statusCode == 409) {
          Fluttertoast.showToast(
            msg: e.message.trim().isNotEmpty
                ? e.message.trim()
                : "Request already sent",
          );
          ProfileBloc.clearCache();
          add(FetchFriendsData());
          return;
        }
        Fluttertoast.showToast(msg: e.message);
        emit(currentState);
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to send connection request");
        emit(currentState);
      }
    });

    // 5. Follow User
    on<FollowUser>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      emit(
        currentState.updateSuggestion(
          event.userId,
          (s) => s.copyWith(isFollowing: true),
        ),
      );
      try {
        await friendRepository.followUser(event.userId);
        ProfileBloc.clearCache();
        FeedBloc.syncUserFollow(
          event.userId,
          isFollowing: true,
          invalidateRelationshipTabs: true,
        );
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to follow user");
        emit(currentState);
      }
    });

    // 6. Cancel Friend Request
    on<CancelFriend>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;

      FriendSuggestion? matched;
      for (final s in currentState.suggestions) {
        if (s.id == event.friendId) {
          matched = s;
          break;
        }
      }
      final targetDeleteId = (event.requestId != null &&
              event.requestId!.trim().isNotEmpty)
          ? event.requestId!.trim()
          : (matched != null && matched.friendRequestId.trim().isNotEmpty
              ? matched.friendRequestId.trim()
              : event.friendId);

      emit(
        currentState
            .updateSuggestion(
              event.friendId,
              (s) => s.copyWith(
                friendshipStatus: "none",
                friendRequestDirection: "",
                friendRequestId: "",
              ),
            )
            .removeSentRequest(
              event.requestId?.isNotEmpty == true
                  ? event.requestId!
                  : event.friendId,
            ),
      );
      try {
        await friendRepository.cancleFriendRequestOrDelete(targetDeleteId);
        ProfileBloc.clearCache();
        FeedBloc.syncUserFollow(
          event.friendId,
          invalidateRelationshipTabs: true,
        );
        Fluttertoast.showToast(msg: "Request cancelled");
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to cancel request");
        emit(currentState);
      }
    });

    // 7. Unfollow User
    on<UnfollowUser>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      emit(
        currentState.updateSuggestion(
          event.userId,
          (s) => s.copyWith(isFollowing: false),
        ),
      );
      try {
        await friendRepository.unfollowUser(event.userId);
        ProfileBloc.clearCache();
        FeedBloc.syncUserFollow(
          event.userId,
          isFollowing: false,
          invalidateRelationshipTabs: true,
        );
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to unfollow user");
        emit(currentState);
      }
    });
  }
}
