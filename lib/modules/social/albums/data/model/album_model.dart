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

    String? cover = json['cover_url']?.toString();
    if ((cover == null || cover.isEmpty) && mediaList.isNotEmpty) {
      cover = mediaList.first.mediaUrl;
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
      totalMediaCount:
          int.tryParse(json['total_media_count']?.toString() ?? '') ??
              mediaList.length,
      totalLikeCount:
          int.tryParse(json['total_like_count']?.toString() ?? '') ?? 0,
      totalCommentCount:
          int.tryParse(json['total_comment_count']?.toString() ?? '') ?? 0,
      totalViewCount:
          int.tryParse(json['total_view_count']?.toString() ?? '') ?? 0,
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
