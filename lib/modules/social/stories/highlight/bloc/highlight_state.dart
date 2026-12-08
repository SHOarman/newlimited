// --- States ---
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';

abstract class HighlightState {}

class HighlightInitial extends HighlightState {}

class HighlightLoading extends HighlightState {}

class HighlightLoaded extends HighlightState {
  final StoryHighlight highlight;
  HighlightLoaded(this.highlight);
}

class HighlightCreatedSuccess extends HighlightState {}

class HighlightDeletedSuccess extends HighlightState {}

class HighlightError extends HighlightState {
  final String message;
  HighlightError(this.message);
}
