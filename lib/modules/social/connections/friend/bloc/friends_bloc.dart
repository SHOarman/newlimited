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
            suggestions: suggestions ?? const [],
            friendRequests: requests ?? const [],
            friends: friends ?? const [],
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
        final response = await friendRepository.sendFriendRequestAccept(
          event.id,
          event.friendId,
          "FRIENDS",
        );
        print(
          "Friend request accepted successfully: $response",
        ); // Debug print
        final bool isSuccess = response is bool
            ? response
            : (response is Map
                ? (response['status'] == null ||
                    response['status'] == 200 ||
                    response['status'] == 201)
                : response != null);
        if (isSuccess) {
          emit(
            currentState.updateRequest(
              event.id,
              (r) => r.copyWith(friendshipStatus: "ACCEPTED"),
            ),
          );
        } else {
          emit(FriendsError("Failed to accept friend request"));
          emit(currentState);
        }
      } catch (e) {
        // 4. On error → show error toast/snackbar and revert optimistic update
        emit(FriendsError("Failed to accept friend request: $e"));
        emit(currentState);
      }
    });

    // 3. Reject Request
    on<RejectFriendRequest>((event, emit) async {
      final currentState = state;
      if (currentState is! FriendsLoaded) return;
      // 1. Optimistic update: remove request immediately
      emit(currentState.updateOrRemoveRequest(event.id));
      try {
        // 2. Call real API
        final success = await friendRepository.sendFriendRequestReject(
          event.id,
        );
        print(
          "Friend request rejected successfully: $success",
        ); // Debug print
        if (!success) {
          emit(FriendsError("Failed to reject friend request"));
          emit(currentState);
        }
      } catch (e) {
        // 4. On error → show error and revert optimistic update
        emit(FriendsError("Failed to reject friend request: $e"));
        emit(currentState);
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
        if (response is Map &&
            (response['status'] == null ||
                response['status'] == 200 ||
                response['status'] == 201)) {
          final data = response['data'];
          final resStatus =
              data is Map ? data['status']?.toString().toUpperCase() : null;
          if (resStatus == null || resStatus == "PENDING") {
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
        // 4. On error → show error and revert optimistic update
        emit(FriendsError("Failed to send friend request: $e"));
        emit(currentState);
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
        if (response is Map &&
            (response['status'] == null ||
                response['status'] == 200 ||
                response['status'] == 201)) {
          emit(
            currentState.updateSuggestion(
              event.userId,
              (s) =>
                  s.copyWith(isFollowing: true), // if your model has this field
            ),
          );
        }
      } catch (e) {
        // 4. On error → show error and revert optimistic update
        emit(FriendsError("Failed to follow user: $e"));
        emit(currentState);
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
        if (response is Map &&
            (response['status'] == null ||
                response['status'] == 200 ||
                response['status'] == 204)) {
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
        // 4. On error → show error and revert optimistic update
        emit(FriendsError("Failed to cancel friend request: $e"));
        emit(currentState);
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
        if (response is Map &&
            (response['status'] == null ||
                response['status'] == 200 ||
                response['status'] == 204)) {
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
        // 4. On error → show error and revert optimistic update
        emit(FriendsError("Failed to unfollow user: $e"));
        emit(currentState);
      }
    });

    // 8. follow user
  }
}
