class AlbumModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String? coverMediaId;
  final String? coverUrl;
  final String visibility;
  final int totalMediaCount;
  final int totalLikeCount;
  final int totalCommentCount;
  final int totalViewCount;
  final DateTime? createdAt;
  final List<AlbumMediaModel> media;
  final String? username;

  AlbumModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.coverMediaId,
    this.coverUrl,
    this.visibility = 'public',
    this.totalMediaCount = 0,
    this.totalLikeCount = 0,
    this.totalCommentCount = 0,
    this.totalViewCount = 0,
    this.createdAt,
    this.media = const [],
    this.username,
  });

  factory AlbumModel.fromJson(Map<String, dynamic> json) {
    List<AlbumMediaModel> mediaList = [];
    if (json['album_media'] != null && json['album_media'] is List) {
      mediaList = (json['album_media'] as List)
          .map((m) => AlbumMediaModel.fromJson(m is Map<String, dynamic> ? m : {}))
          .toList();
    } else if (json['media'] != null && json['media'] is List) {
      mediaList = (json['media'] as List)
          .map((m) => AlbumMediaModel.fromJson(m is Map<String, dynamic> ? m : {}))
          .toList();
    }

    String? cover = json['cover_url']?.toString();
    if ((cover == null || cover.isEmpty) && mediaList.isNotEmpty) {
      cover = mediaList.first.mediaUrl;
    }

    return AlbumModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled Album',
      description: json['description']?.toString() ?? '',
      coverMediaId: json['cover_media_id']?.toString(),
      coverUrl: cover,
      visibility: json['visibility']?.toString() ?? 'public',
      totalMediaCount: int.tryParse(json['total_media_count']?.toString() ?? '') ?? mediaList.length,
      totalLikeCount: int.tryParse(json['total_like_count']?.toString() ?? '') ?? 0,
      totalCommentCount: int.tryParse(json['total_comment_count']?.toString() ?? '') ?? 0,
      totalViewCount: int.tryParse(json['total_view_count']?.toString() ?? '') ?? 0,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      media: mediaList,
      username: json['user'] is Map ? json['user']['username']?.toString() : null,
    );
  }
}

class AlbumMediaModel {
  final String id;
  final String mediaUrl;
  final String thumbnailUrl;
  final String mediaType;

  AlbumMediaModel({
    required this.id,
    required this.mediaUrl,
    this.thumbnailUrl = '',
    this.mediaType = 'image',
  });

  factory AlbumMediaModel.fromJson(Map<String, dynamic> json) {
    return AlbumMediaModel(
      id: json['id']?.toString() ?? '',
      mediaUrl: json['media_url']?.toString() ?? json['url']?.toString() ?? '',
      thumbnailUrl: json['thumbnail_url']?.toString() ?? '',
      mediaType: json['media_type']?.toString() ?? json['type']?.toString() ?? 'image',
    );
  }
}
