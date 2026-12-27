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

class HighlightUpdatedSuccess extends HighlightState {
  final String highlightId;
  final String title;
  HighlightUpdatedSuccess(this.highlightId, this.title);
}

class HighlightDeletedSuccess extends HighlightState {
  final String highlightId;
  HighlightDeletedSuccess([this.highlightId = '']);
}

class HighlightNotFound extends HighlightState {
  final String highlightId;
  final String message;
  HighlightNotFound(this.highlightId, [this.message = 'Highlight was already deleted']);
}

class HighlightError extends HighlightState {
  final String message;
  final int? statusCode;
  HighlightError(this.message, {this.statusCode});
}
