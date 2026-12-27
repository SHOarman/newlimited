import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class ProfilePostResponse {
  final List<PostModel> posts; // 👈 Change this from ProfilePost to PostModel

  ProfilePostResponse({required this.posts});

  factory ProfilePostResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] is List ? json['data'] as List : const [];
    return ProfilePostResponse(
      posts: rawList
          .whereType<Map<String, dynamic>>()
          .map((i) => PostModel.fromJson(i))
          .toList(),
    );
  }
}

class ProfilePost {
  final String id;
  final String type;
  final String caption;
  final List<PostMedia> media;
  final PostStats stats;
  // Note: You can add Poll and User models here if you need to display them in the grid

  ProfilePost({
    required this.id,
    required this.type,
    required this.caption,
    required this.media,
    required this.stats,
  });

  factory ProfilePost.fromJson(Map<String, dynamic> json) {
    return ProfilePost(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      caption: json['caption'] ?? '',
      media: (json['media'] as List).map((i) => PostMedia.fromJson(i)).toList(),
      stats: PostStats.fromJson(json['stats'] ?? {}),
    );
  }
}

class PostMedia {
  final String url;
  final String thumbnailUrl;
  final String mediaType;

  PostMedia({
    required this.url,
    required this.thumbnailUrl,
    required this.mediaType,
  });

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
      url: json['url'] ?? '',
      thumbnailUrl: json['thumbnail_url'] ?? '',
      mediaType: json['media_type'] ?? '',
    );
  }
}

class PostStats {
  final int likeCount;
  final int viewCount;

  PostStats({required this.likeCount, required this.viewCount});

  factory PostStats.fromJson(Map<String, dynamic> json) {
    return PostStats(
      likeCount: json['like_count'] ?? 0,
      viewCount: json['view_count'] ?? 0,
    );
  }
}
