import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

abstract class FeedEvent {}

class FeedRequested extends FeedEvent {
  final bool forceRefresh;
  FeedRequested({this.forceRefresh = false});
}

class ResetFeedRequested extends FeedEvent {}

class PostCreated extends FeedEvent {
  final PostModel post;
  PostCreated(this.post);
}

class LoadMoreFeedRequested extends FeedEvent {}

class FeedTabRequested extends FeedEvent {
  final String tab; // 'all' | 'following' | 'connections' | 'groups'
  final bool isReels;
  final bool forceRefresh;

  FeedTabRequested({
    required this.tab,
    this.isReels = false,
    this.forceRefresh = false,
  });
}

class LoadMoreTabFeedRequested extends FeedEvent {
  final String tab; // 'all' | 'following' | 'connections' | 'groups'
  final bool isReels;

  LoadMoreTabFeedRequested({
    required this.tab,
    this.isReels = false,
  });
}

class FeedSearchRequested extends FeedEvent {
  final String query;

  FeedSearchRequested(this.query);
}

class FilterChanged extends FeedEvent {
  final String filter;

  FilterChanged(this.filter);
}

class PollOptionSelected extends FeedEvent {
  final String postId;
  final String pollId;
  final String optionId;

  PollOptionSelected({
    required this.postId,
    required this.pollId,
    required this.optionId,
  });
}

class StoryRequested extends FeedEvent {}

class RefreshStoriesRequested extends FeedEvent {
  final String? viewedUserId;
  final int? remainingUnseenCount;

  RefreshStoriesRequested({
    this.viewedUserId,
    this.remainingUnseenCount,
  });
}

class PostReactionToggled extends FeedEvent {
  final String postId;
  final String reaction;
  final bool isRemoving;

  PostReactionToggled({
    required this.postId,
    required this.reaction,
    this.isRemoving = false,
  });
}

class UpdatePostCommentCount extends FeedEvent {
  final String postId;
  final int delta;
  UpdatePostCommentCount(this.postId, this.delta);
}

class SetPostCommentCount extends FeedEvent {
  final String postId;
  final int count;
  SetPostCommentCount(this.postId, this.count);
}

class LoadCommentsRequested extends FeedEvent {
  final String postId;
  LoadCommentsRequested(this.postId);
}

class CommentSubmitted extends FeedEvent {
  final String postId;
  final String message;
  CommentSubmitted({required this.postId, required this.message});
}

class FetchFriendsData extends FeedEvent {}

class SavePostById extends FeedEvent {
  final String postId;
  final bool? isCurrentlySaved;
  final void Function(bool isSaved, int saveCount)? onCompleted;

  SavePostById(
    this.postId, {
    this.isCurrentlySaved,
    this.onCompleted,
  });
}

class DeleteStoryRequested extends FeedEvent {
  final String storyId;
  DeleteStoryRequested(this.storyId);
}

class CommentCountIncremented extends FeedEvent {
  final String postId;
  CommentCountIncremented(this.postId);
}

class CommentCountDecremented extends FeedEvent {
  final String postId;
  CommentCountDecremented(this.postId);
}

class FollowUserRequested extends FeedEvent {
  final String userId;
  FollowUserRequested(this.userId);
}

class UnfollowUserRequested extends FeedEvent {
  final String userId;
  UnfollowUserRequested(this.userId);
}

class SharePostInternalEvent extends FeedEvent {
  final String postId;
  final String caption;
  final String visibility;
  SharePostInternalEvent(this.postId, this.caption, this.visibility);
}

class SyncGroupMembershipInFeed extends FeedEvent {
  final String groupId;
  final bool isMember;
  SyncGroupMembershipInFeed(this.groupId, {required this.isMember});
}

class SyncPostStatsInFeed extends FeedEvent {
  final String postId;
  final String? userReaction;
  final bool? isReacted;
  final bool? isSaved;
  final int? totalLikeCount;
  final Map<String, int>? reactions;
  final int? totalCommentCount;
  final int? totalShareCount;
  final int? totalSaveCount;

  SyncPostStatsInFeed(
    this.postId, {
    this.userReaction,
    this.isReacted,
    this.isSaved,
    this.totalLikeCount,
    this.reactions,
    this.totalCommentCount,
    this.totalShareCount,
    this.totalSaveCount,
  });
}

class RemoveGroupPostsFromFeed extends FeedEvent {
  final String groupId;
  RemoveGroupPostsFromFeed(this.groupId);
}

class SyncUserFollowInFeed extends FeedEvent {
  final String userId;
  final bool? isFollowing;
  final bool invalidateRelationshipTabs;

  SyncUserFollowInFeed(
    this.userId, {
    this.isFollowing,
    this.invalidateRelationshipTabs = true,
  });
}

class SyncUserBlockedInFeed extends FeedEvent {
  final String userId;
  SyncUserBlockedInFeed(this.userId);
}
