// --- Events ---
abstract class HighlightEvent {}

class FetchHighlightDetails extends HighlightEvent {
  final String id;
  FetchHighlightDetails(this.id);
}

class CreateHighlightRequested extends HighlightEvent {
  final String title;
  final List<String> storyIds;
  final String? coverStoryId;
  final bool isPublic;
  CreateHighlightRequested(
    this.title,
    this.storyIds, {
    this.coverStoryId,
    this.isPublic = true,
  });
}

class UpdateHighlightRequested extends HighlightEvent {
  final String highlightId;
  final String title;
  final List<String> storyIds;
  UpdateHighlightRequested({
    required this.highlightId,
    required this.title,
    required this.storyIds,
  });
}

class DeleteHighlightRequested extends HighlightEvent {
  final String highlightId;
  DeleteHighlightRequested(this.highlightId);
}
