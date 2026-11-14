class StoryHighlight {
  final String id;
  final String title;
  final List<HighlightStory> stories;
  final String? coverStoryId;

  StoryHighlight({
    required this.id,
    required this.title,
    required this.stories,
    this.coverStoryId,
  });

  factory StoryHighlight.fromJson(Map<String, dynamic> json) {
    return StoryHighlight(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      coverStoryId: json['cover_story_id']?.toString(),
      stories: (json['stories'] as List?)
              ?.map((i) => HighlightStory.fromJson(i))
              .toList() ??
          [],
    );
  }
}

class HighlightStory {
  final String id;
  final String media;
  final String type;
  final String thumbnail;
  final DateTime createdAt;

  HighlightStory({
    required this.id,
    required this.media,
    required this.type,
    required this.thumbnail,
    required this.createdAt,
  });

  factory HighlightStory.fromJson(Map<String, dynamic> json) {
    DateTime parsedCreatedAt;
    try {
      final rawDate = json['created_at'] ?? json['createdAt'];
      parsedCreatedAt = rawDate != null
          ? DateTime.parse(rawDate.toString()).toLocal()
          : DateTime.now().subtract(const Duration(hours: 1));
    } catch (_) {
      parsedCreatedAt = DateTime.now().subtract(const Duration(hours: 1));
    }
    return HighlightStory(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      media: json['media']?.toString() ?? '',
      type: json['type']?.toString() ?? 'image',
      thumbnail: json['thumbnail']?.toString() ?? '',
      createdAt: parsedCreatedAt,
    );
  }
}
