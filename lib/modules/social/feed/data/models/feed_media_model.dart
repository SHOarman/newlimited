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
    final urlStr = json['url']?.toString() ?? '';
    String derivedType = json['media_type']?.toString() ?? '';
    final lowerUrl = urlStr.toLowerCase();

    if (lowerUrl.contains('text_dummy_holder')) {
      derivedType = 'text';
    } else if (lowerUrl.endsWith('.mp4') || lowerUrl.endsWith('.mov') || lowerUrl.endsWith('.mkv') || lowerUrl.endsWith('.avi')) {
      derivedType = 'video';
    } else if (lowerUrl.endsWith('.jpg') || lowerUrl.endsWith('.jpeg') || lowerUrl.endsWith('.png') || lowerUrl.endsWith('.webp') || lowerUrl.endsWith('.gif')) {
      derivedType = 'image';
    }

    return MediaModel(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      mediaType: derivedType,
      url: urlStr,
      thumbnailUrl: json['thumbnail_url']?.toString(),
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
