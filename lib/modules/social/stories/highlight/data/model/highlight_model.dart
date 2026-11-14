class HighlightResponse {
  final int status;
  final String message;
  final List<HighlightData> data;

  HighlightResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory HighlightResponse.fromJson(Map<String, dynamic> json) {
    return HighlightResponse(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      data:
          (json['data'] as List<dynamic>?)
              ?.map((e) => HighlightData.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'data': data.map((e) => e.toJson()).toList(),
    };
  }
}

class HighlightData {
  final String? coverMedia;
  final String id;
  final int storyCount;
  final String title;

  HighlightData({
    required this.coverMedia,
    required this.id,
    required this.storyCount,
    required this.title,
  });

  factory HighlightData.fromJson(Map<String, dynamic> json) {
    // Try multiple possible cover URL fields from the API
    String? coverUrl = json['cover_media'] as String?;

    // Fallback 1: cover_story object with media field
    if ((coverUrl == null || coverUrl.isEmpty) && json['cover_story'] != null) {
      final cs = json['cover_story'];
      coverUrl = (cs is Map) ? (cs['media'] ?? cs['thumbnail'] ?? cs['media_url'])?.toString() : null;
    }

    // Fallback 2: first item in stories array
    if ((coverUrl == null || coverUrl.isEmpty) && json['stories'] != null) {
      final stories = json['stories'];
      if (stories is List && stories.isNotEmpty) {
        final first = stories.first;
        if (first is Map) {
          coverUrl = (first['media'] ?? first['thumbnail'] ?? first['media_url'] ?? first['thumbnailUrl'])?.toString();
        }
      }
    }

    // Fallback 3: cover_thumbnail field
    if ((coverUrl == null || coverUrl.isEmpty) && json['cover_thumbnail'] != null) {
      coverUrl = json['cover_thumbnail']?.toString();
    }

    return HighlightData(
      coverMedia: (coverUrl != null && coverUrl.isNotEmpty) ? coverUrl : null,
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      storyCount: json['story_count'] ?? 0,
      title: json['title'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cover_media': coverMedia,
      'id': id,
      'story_count': storyCount,
      'title': title,
    };
  }
}
