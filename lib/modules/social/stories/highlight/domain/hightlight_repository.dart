import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';

abstract class HighlightRepository {
  Future<StoryHighlight> fetchHighlightDetails(String id);
  Future<void> createHighlight(
    String title,
    List<String> storyIds, {
    String? coverStoryId,
    bool isPublic = true,
  });
  Future<void> updateHighlight(String highlightId, String title, List<String> storyIds);
  Future<bool> deleteHighlight(String highlightId);
}
