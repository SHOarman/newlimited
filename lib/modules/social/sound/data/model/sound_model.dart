class SoundResponseModel {
  final int status;
  final String message;
  final List<SoundModel> data;
  final int totalCount;
  final int limit;
  final int? nextPage;
  final int totalPages;
  final int currentPage;

  SoundResponseModel({
    required this.status,
    required this.message,
    required this.data,
    required this.totalCount,
    required this.limit,
    required this.nextPage,
    required this.totalPages,
    required this.currentPage,
  });

  factory SoundResponseModel.fromJson(Map<String, dynamic> json) {
    return SoundResponseModel(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      data:
          (json['data'] as List<dynamic>?)
              ?.map((e) => SoundModel.fromJson(e))
              .toList() ??
          [],
      totalCount: json['total_count'] ?? 0,
      limit: json['limit'] ?? 0,
      nextPage: json['next_page'],
      totalPages: json['total_pages'] ?? 0,
      currentPage: json['current_page'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'data': data.map((e) => e.toJson()).toList(),
      'total_count': totalCount,
      'limit': limit,
      'next_page': nextPage,
      'total_pages': totalPages,
      'current_page': currentPage,
    };
  }
}

class SoundModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String soundUrl;
  final String duration;
  final String singer;
  final String language;
  final int playCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SoundModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.soundUrl,
    required this.duration,
    required this.singer,
    required this.language,
    required this.playCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SoundModel.fromJson(Map<String, dynamic> json) {
    return SoundModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      soundUrl: json['sound_url'] ?? '',
      duration: json['duration'] ?? '',
      singer: json['singer'] ?? '',
      language: json['language'] ?? '',
      playCount: json['play_count'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'sound_url': soundUrl,
      'duration': duration,
      'singer': singer,
      'language': language,
      'play_count': playCount,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
