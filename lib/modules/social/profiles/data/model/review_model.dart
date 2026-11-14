class ReviewModel {
  final String id;
  final ReviewAuthor author;
  final ReviewEntity entity;
  final double rating;
  final String reviewText;
  final int likes;
  final String createdAt;
  final bool hasLiked;

  ReviewModel({
    required this.id,
    required this.author,
    required this.entity,
    required this.rating,
    required this.reviewText,
    required this.likes,
    required this.createdAt,
    this.hasLiked = false,
  });

  ReviewModel copyWith({
    String? id,
    ReviewAuthor? author,
    ReviewEntity? entity,
    double? rating,
    String? reviewText,
    int? likes,
    String? createdAt,
    bool? hasLiked,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      author: author ?? this.author,
      entity: entity ?? this.entity,
      rating: rating ?? this.rating,
      reviewText: reviewText ?? this.reviewText,
      likes: likes ?? this.likes,
      createdAt: createdAt ?? this.createdAt,
      hasLiked: hasLiked ?? this.hasLiked,
    );
  }

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id'] as String? ?? '',
      author: ReviewAuthor.fromJson(json['author'] ?? {}),
      entity: ReviewEntity.fromJson(json['entity'] ?? {}),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewText: json['review_text'] as String? ?? '',
      likes: json['likes'] as int? ?? 0,
      createdAt: json['created_at'] as String? ?? '',
      hasLiked: json['has_liked'] as bool? ?? json['hasLiked'] as bool? ?? json['is_liked'] as bool? ?? json['isLiked'] as bool? ?? false,
    );
  }
}

class ReviewAuthor {
  final String id;
  final String fullName;
  final String profilePicture;

  ReviewAuthor({
    required this.id,
    required this.fullName,
    required this.profilePicture,
  });

  factory ReviewAuthor.fromJson(Map<String, dynamic> json) {
    return ReviewAuthor(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      profilePicture: json['profile_picture'] as String? ?? '',
    );
  }
}

class ReviewEntity {
  final String id;
  final String fullName;
  final String profilePicture;

  ReviewEntity({
    required this.id,
    required this.fullName,
    required this.profilePicture,
  });

  factory ReviewEntity.fromJson(Map<String, dynamic> json) {
    return ReviewEntity(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      profilePicture: json['profile_picture'] as String? ?? '',
    );
  }
}

class ReviewResponse {
  final List<ReviewModel> data;
  final int totalCount;
  final int limit;
  final int nextPage;
  final int totalPages;
  final int currentPage;

  ReviewResponse({
    required this.data,
    required this.totalCount,
    required this.limit,
    required this.nextPage,
    required this.totalPages,
    required this.currentPage,
  });

  factory ReviewResponse.fromJson(Map<String, dynamic> json) {
    return ReviewResponse(
      data: (json['data'] as List?)?.map((e) => ReviewModel.fromJson(e as Map<String, dynamic>)).toList() ?? [],
      totalCount: json['totalCount'] ?? json['total_count'] ?? 0,
      limit: json['limit'] ?? 10,
      nextPage: json['next_page'] ?? json['nextPage'] ?? 0,
      totalPages: json['total_pages'] ?? json['totalPages'] ?? 1,
      currentPage: json['current_page'] ?? json['currentPage'] ?? 1,
    );
  }
}
