import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';

abstract class FriendsState {}

class FriendsInitial extends FriendsState {}

class FriendsLoading extends FriendsState {}

class FriendsLoaded extends FriendsState {
  final List<FriendSuggestion> suggestions;
  final List<FriendRequest> friendRequests;
  final List<FriendRequest> sentRequests;
  final List<Friend> friends;

  FriendsLoaded({
    required this.suggestions,
    required this.friendRequests,
    this.sentRequests = const [],
    required this.friends,
  });

  // Make copyWith const constructor friendly + add const where possible
  FriendsLoaded copyWith({
    List<FriendSuggestion>? suggestions,
    List<FriendRequest>? friendRequests,
    List<FriendRequest>? sentRequests,
    List<Friend>? friends,
  }) {
    return FriendsLoaded(
      suggestions: suggestions ?? this.suggestions,
      friendRequests: friendRequests ?? this.friendRequests,
      sentRequests: sentRequests ?? this.sentRequests,
      friends: friends ?? this.friends,
    );
  }

  FriendsLoaded removeSentRequest(String idOrFriendId) {
    final filtered = sentRequests
        .where((r) => r.id != idOrFriendId && r.friendId != idOrFriendId)
        .toList();
    return copyWith(sentRequests: filtered);
  }

  // Optional: helper to find & update one suggestion immutably
  FriendsLoaded updateSuggestion(
    String userId,
    FriendSuggestion Function(FriendSuggestion) updater,
  ) {
    final updatedSuggestions = suggestions.map((s) {
      return s.id == userId ? updater(s) : s;
    }).toList();

    return copyWith(suggestions: updatedSuggestions);
  }

  FriendsLoaded updateRequest(
    String requestId,
    FriendRequest Function(FriendRequest) updater,
  ) {
    final updatedRequests = friendRequests.map((r) {
      return r.id == requestId ? updater(r) : r;
    }).toList();

    return copyWith(friendRequests: updatedRequests);
  }

  FriendsLoaded updateOrRemoveRequest(
    String requestId, {
    FriendRequest? updated,
  }) {
    if (updated == null) {
      final filtered = friendRequests.where((r) => r.id != requestId).toList();
      return copyWith(friendRequests: filtered);
    }

    final updatedList = friendRequests.map((r) {
      return r.id == requestId ? updated : r;
    }).toList();

    return copyWith(friendRequests: updatedList);
  }
}

class FriendSuccess extends FriendsState {
  final List<FriendRequest> friendRequests;
  final List<FriendSuggestion> friendSuggestions;
  final List<Friend> friends;
  FriendSuccess(this.friendRequests, this.friendSuggestions, this.friends);
}

class FriendRequestActionSuccess extends FriendsState {
  final String message;
  FriendRequestActionSuccess(this.message);
}

class FriendsError extends FriendsState {
  final String message;
  FriendsError(this.message);
}
