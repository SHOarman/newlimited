import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class ProfilePhotoItem {
  final String id;
  final String url;
  final String thumbnailUrl;
  final String postId;
  final String albumId;
  final String source; // 'post', 'album', 'profile_picture', 'cover_photo'
  final String caption;
  final DateTime? createdAt;
  final int likeCount;
  final int commentCount;
  final int viewCount;
  final int shareCount;
  final bool isReacted;
  final String userReaction;
  final bool isSaved;
  final PostModel? parentPost;

  const ProfilePhotoItem({
    required this.id,
    required this.url,
    this.thumbnailUrl = '',
    this.postId = '',
    this.albumId = '',
    this.source = 'post',
    this.caption = '',
    this.createdAt,
    this.likeCount = 0,
    this.commentCount = 0,
    this.viewCount = 0,
    this.shareCount = 0,
    this.isReacted = false,
    this.userReaction = '',
    this.isSaved = false,
    this.parentPost,
  });

  String get displayThumbUrl =>
      thumbnailUrl.isNotEmpty ? thumbnailUrl : url;

  bool get hasParentPost =>
      postId.isNotEmpty && postId != '00000000-0000-0000-0000-000000000000';

  bool get hasAlbum =>
      albumId.isNotEmpty && albumId != '00000000-0000-0000-0000-000000000000';

  ProfilePhotoItem copyWith({
    String? id,
    String? url,
    String? thumbnailUrl,
    String? postId,
    String? albumId,
    String? source,
    String? caption,
    DateTime? createdAt,
    int? likeCount,
    int? commentCount,
    int? viewCount,
    int? shareCount,
    bool? isReacted,
    String? userReaction,
    bool? isSaved,
    PostModel? parentPost,
  }) {
    return ProfilePhotoItem(
      id: id ?? this.id,
      url: url ?? this.url,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      postId: postId ?? this.postId,
      albumId: albumId ?? this.albumId,
      source: source ?? this.source,
      caption: caption ?? this.caption,
      createdAt: createdAt ?? this.createdAt,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      viewCount: viewCount ?? this.viewCount,
      shareCount: shareCount ?? this.shareCount,
      isReacted: isReacted ?? this.isReacted,
      userReaction: userReaction ?? this.userReaction,
      isSaved: isSaved ?? this.isSaved,
      parentPost: parentPost ?? this.parentPost,
    );
  }

  static String _clean(dynamic value) {
    if (value == null) return '';
    final s = value.toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '';
    return s;
  }

  static String _cleanId(dynamic value) {
    final s = _clean(value);
    if (s == '00000000-0000-0000-0000-000000000000') return '';
    return s;
  }

  static bool isImageMedia(MediaModel media) {
    final url = media.url.trim();
    if (url.isEmpty) return false;
    final lower = url.toLowerCase();
    if (lower.contains('text_dummy_holder')) return false;
    final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    final isVideoExt = path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.webm') ||
        path.endsWith('.mkv') ||
        path.endsWith('.m4v') ||
        path.endsWith('.3gp') ||
        path.endsWith('.avi');
    if (isVideoExt) return false;

    final type = media.mediaType.trim().toLowerCase();
    if (type == 'video' || type == 'text') return false;
    if (type == 'image') return true;
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif') ||
        path.endsWith('.heic');
  }

  static bool isVideoMedia(MediaModel media) {
    final url = media.url.trim();
    if (url.isEmpty) return false;
    final lower = url.toLowerCase();
    if (lower.contains('text_dummy_holder')) return false;
    final type = media.mediaType.trim().toLowerCase();
    if (type == 'video') return true;
    final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    return path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.webm') ||
        path.endsWith('.mkv') ||
        path.endsWith('.m4v') ||
        path.endsWith('.3gp') ||
        path.endsWith('.avi');
  }

  factory ProfilePhotoItem.fromJson(Map<String, dynamic> json) {
    final url = _clean(json['url'] ?? json['media_url'] ?? json['full_url']);
    final thumb = _clean(json['thumbnail_url']);
    final stats = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final reactions = stats['reactions'] is Map ? stats['reactions'] as Map : const {};
    int totalReactions = 0;
    reactions.forEach((_, v) {
      if (v is num) totalReactions += v.toInt();
    });

    final interaction = json['user_interaction'] is Map<String, dynamic>
        ? json['user_interaction'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawReaction = _clean(
      interaction['user_reaction'] ??
          interaction['reaction_type'] ??
          json['user_reaction'],
    );
    final bool isReacted = interaction['is_reacted'] is bool
        ? interaction['is_reacted'] as bool
        : (json['is_reacted'] is bool
            ? json['is_reacted'] as bool
            : rawReaction.isNotEmpty);

    final likeCount = totalReactions > 0
        ? totalReactions
        : ((stats['total_like_count'] ??
                    stats['like_count'] ??
                    json['like_count'] ??
                    json['total_like_count'] ??
                    0) as num)
            .toInt();
    final commentCount = ((stats['comment_count'] ??
                stats['total_comment_count'] ??
                json['comment_count'] ??
                json['total_comment_count'] ??
                0) as num)
        .toInt();
    final viewCount = ((stats['view_count'] ??
                stats['total_view_count'] ??
                json['view_count'] ??
                0) as num)
        .toInt();
    final shareCount = ((stats['share_count'] ??
                stats['total_share_count'] ??
                json['share_count'] ??
                json['total_share_count'] ??
                0) as num)
        .toInt();

    final createdStr = _clean(json['created_at']);
    final createdAt = createdStr.isNotEmpty
        ? DateTime.tryParse(createdStr.replaceFirst(' ', 'T'))
        : null;

    return ProfilePhotoItem(
      id: _cleanId(json['id'] ?? json['media_id']),
      url: url,
      thumbnailUrl: thumb,
      postId: _cleanId(json['post_id']),
      albumId: _cleanId(json['album_id']),
      source: _clean(json['source']).isNotEmpty ? _clean(json['source']) : 'post',
      caption: _clean(json['caption']),
      createdAt: createdAt,
      likeCount: likeCount,
      commentCount: commentCount,
      viewCount: viewCount,
      shareCount: shareCount,
      isReacted: isReacted,
      userReaction: isReacted
          ? (rawReaction.isNotEmpty ? rawReaction : 'love')
          : '',
      isSaved: interaction['is_saved'] == true || json['is_saved'] == true,
    );
  }

  /// Flattens every individual image across all given posts so multi-photo
  /// posts render each photo as its own grid tile (Facebook Photos style).
  static List<ProfilePhotoItem> flattenFromPosts(List<PostModel> posts) {
    final List<ProfilePhotoItem> items = [];
    final Set<String> seenKeys = {};

    for (final post in posts) {
      if (post.media.isEmpty) continue;
      for (int i = 0; i < post.media.length; i++) {
        final media = post.media[i];
        if (!isImageMedia(media)) continue;

        final key = media.id.isNotEmpty ? media.id : '${post.id}_${media.url}';
        if (!seenKeys.add(key)) continue;

        items.add(
          ProfilePhotoItem(
            id: media.id.isNotEmpty ? media.id : '${post.id}_$i',
            url: media.url,
            thumbnailUrl: media.thumbnailUrl ?? '',
            postId: post.id,
            source: 'post',
            caption: post.caption,
            createdAt: media.createdAt ?? post.createdAt,
            likeCount: post.totalLikeCount,
            commentCount: post.totalCommentCount,
            shareCount: post.totalShareCount,
            isReacted: post.isReacted,
            userReaction: post.userReaction,
            isSaved: post.isSaved,
            parentPost: post,
          ),
        );
      }
    }
    return items;
  }
}

class ProfilePhotosResponse {
  final List<ProfilePhotoItem> photos;
  final int currentPage;
  final int totalPages;
  final int totalCount;

  const ProfilePhotosResponse({
    required this.photos,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalCount = 0,
  });

  bool get hasMore => currentPage < totalPages;

  factory ProfilePhotosResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] is List ? json['data'] as List : const [];
    final photos = rawList
        .whereType<Map<String, dynamic>>()
        .map(ProfilePhotoItem.fromJson)
        .where((p) => p.url.isNotEmpty)
        .toList();

    return ProfilePhotosResponse(
      photos: photos,
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
      totalCount: (json['total_count'] as num?)?.toInt() ?? photos.length,
    );
  }
}
