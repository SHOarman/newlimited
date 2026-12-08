// --- Events ---
abstract class HighlightEvent {}

class FetchHighlightDetails extends HighlightEvent {
  final String id;
  FetchHighlightDetails(this.id);
}

class CreateHighlightRequested extends HighlightEvent {
  final String title;
  final List<String> storyIds;
  CreateHighlightRequested(this.title, this.storyIds);
}

class DeleteHighlightRequested extends HighlightEvent {
  final String highlightId;
  DeleteHighlightRequested(this.highlightId);
}
