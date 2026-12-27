class MediaModel {
  final String id;
  final String postId;
  final String mediaType; // "video", "image", etc.
  final String url;
  final String? thumbnailUrl;
  final String provider;
  final String providerId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  MediaModel({
    required this.id,
    required this.postId,
    required this.mediaType,
    required this.url,
    this.thumbnailUrl,
    required this.provider,
    required this.providerId,
    this.createdAt,
    this.updatedAt,
  });

  factory MediaModel.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['url'] ?? json['full_url'];
    final urlStr = (rawUrl == null ||
            rawUrl.toString().trim().toLowerCase() == 'null')
        ? ''
        : rawUrl.toString().trim();

    final rawThumb = json['thumbnail_url'];
    final thumbStr = (rawThumb == null ||
            rawThumb.toString().trim().isEmpty ||
            rawThumb.toString().trim().toLowerCase() == 'null')
        ? null
        : rawThumb.toString().trim();

    final rawType = (json['type'] ?? json['media_type'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    String derivedType = rawType;
    final lowerUrl = urlStr.toLowerCase();
    final pathOnly = (Uri.tryParse(urlStr)?.path ?? urlStr).toLowerCase();

    final bool isVideoExt = pathOnly.endsWith('.mp4') ||
        pathOnly.endsWith('.mov') ||
        pathOnly.endsWith('.webm') ||
        pathOnly.endsWith('.mkv') ||
        pathOnly.endsWith('.m4v') ||
        pathOnly.endsWith('.3gp') ||
        pathOnly.endsWith('.avi');
    final bool isImageExt = pathOnly.endsWith('.jpg') ||
        pathOnly.endsWith('.jpeg') ||
        pathOnly.endsWith('.png') ||
        pathOnly.endsWith('.webp') ||
        pathOnly.endsWith('.gif') ||
        pathOnly.endsWith('.heic');

    if (lowerUrl.contains('text_dummy_holder')) {
      derivedType = 'text';
    } else if (derivedType == 'video') {
      derivedType = 'video';
    } else if (derivedType == 'image') {
      derivedType = isVideoExt ? 'video' : 'image';
    } else if (derivedType == 'text') {
      derivedType = 'text';
    } else if (isVideoExt) {
      derivedType = 'video';
    } else if (isImageExt || urlStr.isNotEmpty) {
      derivedType = 'image';
    }

    return MediaModel(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      mediaType: derivedType,
      url: urlStr,
      thumbnailUrl: thumbStr,
      provider: json['provider']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'media_type': mediaType,
      'url': url,
      'thumbnail_url': thumbnailUrl,
      'provider': provider,
      'provider_id': providerId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
