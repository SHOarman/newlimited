class AlbumUserModel {
  final String id;
  final String username;
  final String fullName;
  final String profilePicture;

  const AlbumUserModel({
    this.id = '',
    this.username = '',
    this.fullName = '',
    this.profilePicture = '',
  });

  factory AlbumUserModel.fromJson(Map<String, dynamic> json) {
    return AlbumUserModel(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      profilePicture: json['profile_picture']?.toString() ?? '',
    );
  }
}

class AlbumModel {
  final String id;
  final String userId;
  final AlbumUserModel? user;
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
    this.user,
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

  static bool _isValidUserId(String? value) {
    if (value == null) return false;
    final trimmed = value.trim();
    return trimmed.isNotEmpty &&
        trimmed != '00000000-0000-0000-0000-000000000000';
  }

  factory AlbumModel.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['album_media'] is List
        ? json['album_media'] as List
        : (json['media'] is List ? json['media'] as List : const []);
    final List<AlbumMediaModel> mediaList = rawMedia
        .whereType<Map>()
        .map((m) => AlbumMediaModel.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    final AlbumUserModel? parsedUser = json['user'] is Map
        ? AlbumUserModel.fromJson(
            Map<String, dynamic>.from(json['user'] as Map),
          )
        : null;

    final String resolvedUserId = _isValidUserId(parsedUser?.id)
        ? parsedUser!.id
        : (_isValidUserId(json['user_id']?.toString())
            ? json['user_id'].toString().trim()
            : '');

    final String? resolvedUsername =
        (parsedUser != null && parsedUser.username.trim().isNotEmpty)
            ? parsedUser.username.trim()
            : null;

    final Map<String, dynamic> stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};

    String? cover = json['cover_url']?.toString().trim();
    if (cover != null && cover.isEmpty) {
      cover = null;
    }
    if (cover == null && mediaList.isNotEmpty) {
      final first = mediaList.first;
      final candidate =
          first.thumbnailUrl.isNotEmpty ? first.thumbnailUrl : first.mediaUrl;
      if (candidate.isNotEmpty) cover = candidate;
    }

    return AlbumModel(
      id: json['id']?.toString() ?? '',
      userId: resolvedUserId,
      user: parsedUser,
      title: json['title']?.toString() ?? 'Untitled Album',
      description: json['description']?.toString() ?? '',
      coverMediaId: json['cover_media_id']?.toString(),
      coverUrl: cover,
      visibility: json['visibility']?.toString() ?? 'public',
      totalMediaCount: int.tryParse(
            (json['total_media_count'] ?? stats['total_media_count'])
                    ?.toString() ??
                '',
          ) ??
          mediaList.length,
      totalLikeCount: int.tryParse(
            (json['total_like_count'] ?? stats['total_like_count'])
                    ?.toString() ??
                '',
          ) ??
          0,
      totalCommentCount: int.tryParse(
            (json['total_comment_count'] ?? stats['total_comment_count'])
                    ?.toString() ??
                '',
          ) ??
          0,
      totalViewCount: int.tryParse(
            (json['total_view_count'] ?? stats['total_view_count'])
                    ?.toString() ??
                '',
          ) ??
          0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      media: mediaList,
      username: resolvedUsername,
    );
  }
}

class AlbumMediaModel {
  final String id;
  final String mediaId;
  final String postId;
  final String mediaUrl;
  final String thumbnailUrl;
  final String mediaType;
  final int sortOrder;
  final DateTime? createdAt;

  AlbumMediaModel({
    required this.id,
    this.mediaId = '',
    this.postId = '',
    required this.mediaUrl,
    this.thumbnailUrl = '',
    this.mediaType = 'image',
    this.sortOrder = 0,
    this.createdAt,
  });

  bool get isVideo {
    final lowerType = mediaType.toLowerCase();
    final lowerUrl = mediaUrl.toLowerCase();
    return lowerType == 'video' ||
        lowerUrl.endsWith('.mp4') ||
        lowerUrl.endsWith('.mov') ||
        lowerUrl.endsWith('.mkv') ||
        lowerUrl.endsWith('.webm');
  }

  factory AlbumMediaModel.fromJson(Map<String, dynamic> json) {
    return AlbumMediaModel(
      id: json['id']?.toString() ?? '',
      mediaId: json['media_id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      mediaUrl: json['url']?.toString() ?? json['media_url']?.toString() ?? '',
      thumbnailUrl: json['thumbnail_url']?.toString() ?? '',
      mediaType: json['type']?.toString() ?? json['media_type']?.toString() ?? 'image',
      sortOrder: int.tryParse(json['sort_order']?.toString() ?? '') ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
