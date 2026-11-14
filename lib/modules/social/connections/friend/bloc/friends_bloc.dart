import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/connections/friend/domain/friend_repository.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_event.dart';
import 'package:limlit_new/modules/social/connections/friend/bloc/friends_state.dart';

class FriendsBloc extends Bloc<FriendsEvent, FriendsState> {
  final FriendRepository friendRepository;
  FriendsBloc(this.friendRepository) : super(FriendsInitial()) {
    // 1. Initial Data Fetch
    on<FetchFriendsData>((event, emit) async {
      emit(FriendsLoading());
      try {
        List<FriendRequest>? requests = await friendRepository
            .getFriendsReqRe();
        print('Fetched Friend Requests: $requests'); // Debug print
        List<FriendSuggestion>? suggestions = await friendRepository
            .getFriendSuggestion();
        // print('Fetched Friend Suggestions: ${suggestions}'); // Debug print
        List<Friend>? friends = await friendRepository.getFriends();
        print('Fetched Friends: $friends'); // Debug print
        emit(
          FriendsLoaded(
            suggestions: suggestions!,
            friendRequests: requests!,
            friends: friends!,
          ),
        );
      } catch (e) {
        print('Error fetching friends data: $e'); // Debug print
        emit(FriendsError(e.toString()));
      }
    });

    // 2. Accept Request
    on<AcceptFriendRequest>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      // 1. Optimistic update: show "Friends" immediately
      emit(
        currentState.updateRequest(
          event.id,
          (r) => r.copyWith(friendshipStatus: "ACCEPTED"),
        ),
      );
      try {
        // 2. Call real API
        final success = await friendRepository.sendFriendRequestAccept(
          event.id,
          event.friendId,
          "FRIENDS",
        );
        print(
          "Friend request accepted successfully: $success",
        ); // Debug print
        if (success) {
          emit(
            currentState.updateRequest(
              event.id,
              (r) => r.copyWith(friendshipStatus: "ACCEPTED"),
            ),
          );
        }
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (removes "Friends")
        emit(FriendsError("Failed to accept friend request: $e"));
        // or add debug print / Crashlytics reporting here
      }
    });

    // 3. Reject Request
    on<RejectFriendRequest>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      // 1. Optimistic update: show "Rejected" immediately
      emit(currentState.updateOrRemoveRequest(event.id));
      try {
        // 2. Call real API
        final success = await friendRepository.sendFriendRequestReject(
          event.id,
        );
        print(
          "Friend request rejected successfully: $success",
        ); // Debug print
        if (success) {
          // On success, we keep it removed from the UI lists.
        }
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (removes "Rejected")
        emit(FriendsError("Failed to reject friend request: $e"));
        // or add debug print / Crashlytics reporting here
      }
    });

    // 4. Add Friend
    on<AddFriend>((event, emit) async {
      // await apiController.sendFriendRequest(null, event.userId);
      final currentState = state;
      if (currentState is! FriendsLoaded) return;

      // 1. Optimistic update: show "Cancel Request" immediately
      emit(
        currentState.updateSuggestion(
          event.friendId,
          (s) => s.copyWith(
            friendshipStatus: "PENDING",
            isFollowing: true,
          ),
        ),
      );
      try {
        // 2. Call real API
        final response = await friendRepository.sendFriendRequest(
          event.friendId,
        );
        try {
          await friendRepository.followUser(event.friendId);
        } catch (e) {
          print("Error auto-following user in AddFriend event: $e");
        }
        print("Friend request sent successfully to $response"); // Debug print
        if (response['status'] == 200 || response['status'] == 201) {
          final resStatus = response['data']['status']?.toString().toUpperCase();
          if (resStatus == "PENDING") {
            emit(
              currentState.updateSuggestion(
                event.friendId,
                (s) => s.copyWith(
                  friendshipStatus: "PENDING",
                  isFollowing: true,
                ),
              ),
            );
          }
        }

        // Optional: show success toast via BlocListener in UI
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (removes "PENDING")
        emit(FriendsError("Failed to send friend request: $e"));
        // or add debug print / Crashlytics reporting here
      }
      // Optional: Remove from suggestions list or update state
    });

    // 5. Follow User
    on<FollowUser>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      // 1. Optimistic update: show "Unfollow" immediately
      emit(
        currentState.updateSuggestion(
          event.userId,
          (s) => s.copyWith(isFollowing: true), // if your model has this field
        ),
      );
      try {
        // 2. Call real API
        final response = await friendRepository.followUser(event.userId);
        print("Followed user successfully: $response"); // Debug print
        if (response['status'] == 200 || response['status'] == 201) {
          emit(
            currentState.updateSuggestion(
              event.userId,
              (s) =>
                  s.copyWith(isFollowing: true), // if your model has this field
            ),
          );
        }
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (restores "Unfollow")
        emit(FriendsError("Failed to follow user: $e"));
        // or add debug print / Crashlytics reporting here
      }
    });

    // 6. Cancel Friend Request
    on<CancelFriend>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;

      // 1. Optimistic update: show "Add Friend" immediately
      emit(
        currentState.updateSuggestion(
          event.friendId,
          (s) => s.copyWith(
            friendshipStatus: "NONE",
            isFollowing: false,
          ),
        ),
      );
      try {
        // 2. Call real API
        final response = await friendRepository.cancleFriendRequestOrDelete(
          event.friendId,
        );
        try {
          await friendRepository.unfollowUser(event.friendId);
        } catch (e) {
          print("Error auto-unfollowing user in CancelFriend event: $e");
        }
        print(
          "Friend request cancelled successfully: $response",
        ); // Debug print
        if (response['status'] == 200 || response['status'] == 204) {
          emit(
            currentState.updateSuggestion(
              event.friendId,
              (s) => s.copyWith(
                friendshipStatus: "NONE",
                isFollowing: false,
              ),
            ),
          );
        }
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (restores "PENDING")
        emit(FriendsError("Failed to cancel friend request: $e"));
        // or add debug print / Crashlytics reporting here
      }
    });

    // 7. Unfollow User
    on<UnfollowUser>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      // 1. Optimistic update: show "Follow" immediately
      emit(
        currentState.updateSuggestion(
          event.userId,
          (s) => s.copyWith(isFollowing: false), // if your model has this field
        ),
      );
      try {
        // 2. Call real API
        final response = await friendRepository.unfollowUser(event.userId);
        print("Unfollowed user successfully: $response"); // Debug print
        if (response['status'] == 200 || response['status'] == 204) {
          emit(
            currentState.updateSuggestion(
              event.userId,
              (s) => s.copyWith(
                isFollowing: false,
              ), // if your model has this field
            ),
          );
        }
      } catch (e) {
        // 4. On error → revert optimistic update + show error
        emit(currentState); // revert to previous state (restores "Following")
        emit(FriendsError("Failed to unfollow user: $e"));
        // or add debug print / Crashlytics reporting here
      }
    });

    // 8. follow user
  }
}
