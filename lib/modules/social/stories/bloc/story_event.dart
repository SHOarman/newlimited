// Events
import 'package:limlit_new/modules/social/stories/bloc/story_state.dart';

abstract class StoryEvent {}

class LoadStories extends StoryEvent {}

class LoadStoryDetails extends StoryEvent {
  final String storyId;
  LoadStoryDetails(this.storyId);
}

class StartStoryTimer extends StoryEvent {}

class TimerTicked extends StoryEvent {
  final double progress;
  TimerTicked(this.progress);
}

class StoryViewChanged extends StoryEvent {
  final StoryViewType viewType;
  StoryViewChanged(this.viewType);
}

class StoryFilterChanged extends StoryEvent {
  final GalleryFilter filter;
  StoryFilterChanged(this.filter);
}

class StoryPickImageRequested extends StoryEvent {}

class StoryCaptureImageRequested extends StoryEvent {}

class StoryGradientCycled extends StoryEvent {}

class StoryPostSubmitted extends StoryEvent {
  final String filePath;
  final String text;
  StoryPostSubmitted(this.filePath, this.text);
}

class StoryReactionSent extends StoryEvent {
  final String storyId;
  final String reaction;
  StoryReactionSent(this.storyId, this.reaction);
}

class StoryReactionDeleted extends StoryEvent {
  final String storyId;
  StoryReactionDeleted(this.storyId);
}

class StoryDeleted extends StoryEvent {
  final String storyId;
  StoryDeleted(this.storyId);
}

class FollowRequestSent extends StoryEvent {
  final String userId;
  FollowRequestSent(this.userId);
}

class FollowRequestError extends StoryEvent {
  final String userId;
  final String error;
  FollowRequestError(this.userId, this.error);
}

class UnfollowRequestSent extends StoryEvent {
  final String userId;
  UnfollowRequestSent(this.userId);
}

class UnfollowRequestError extends StoryEvent {
  final String userId;
  final String error;
  UnfollowRequestError(this.userId, this.error);
}

class StoryShared extends StoryEvent {
  final String storyId;
  StoryShared(this.storyId);
}

class FetchFriendsData extends StoryEvent {}

class MarkStoryViewed extends StoryEvent {
  final String storyId;
  final String viewerId;
  MarkStoryViewed(this.storyId, this.viewerId);
}

class FetchStoryViewers extends StoryEvent {
  final String storyId;
  FetchStoryViewers(this.storyId);
}

class FetchStoryReactions extends StoryEvent {
  final String storyId;
  FetchStoryReactions(this.storyId);
}
