class ReviewModel {
  final String id;
  final ReviewAuthor author;
  final ReviewEntity entity;
  final double rating;
  final String reviewText;
  final int likes;
  final String createdAt;
  final String updatedAt;
  final bool hasLiked;

  ReviewModel({
    required this.id,
    required this.author,
    required this.entity,
    required this.rating,
    required this.reviewText,
    required this.likes,
    required this.createdAt,
    this.updatedAt = '',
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
    String? updatedAt,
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
      updatedAt: updatedAt ?? this.updatedAt,
      hasLiked: hasLiked ?? this.hasLiked,
    );
  }

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id']?.toString() ?? '',
      author: ReviewAuthor.fromJson(json['author'] is Map<String, dynamic> ? json['author'] : {}),
      entity: ReviewEntity.fromJson(json['entity'] is Map<String, dynamic> ? json['entity'] : {}),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewText: json['review_text']?.toString() ?? '',
      likes: (json['likes'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      hasLiked: json['has_liked'] == true ||
          json['hasLiked'] == true ||
          json['is_liked'] == true ||
          json['isLiked'] == true,
    );
  }
}

class ReviewAuthor {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final String coverPhoto;
  final bool isVerified;

  ReviewAuthor({
    required this.id,
    required this.fullName,
    this.username = '',
    required this.profilePicture,
    this.coverPhoto = '',
    this.isVerified = false,
  });

  factory ReviewAuthor.fromJson(Map<String, dynamic> json) {
    return ReviewAuthor(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      profilePicture: json['profile_picture']?.toString() ?? '',
      coverPhoto: json['cover_photo']?.toString() ?? '',
      isVerified: json['is_verified'] == true,
    );
  }
}

class ReviewEntity {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final String coverPhoto;
  final bool isVerified;

  ReviewEntity({
    required this.id,
    required this.fullName,
    this.username = '',
    required this.profilePicture,
    this.coverPhoto = '',
    this.isVerified = false,
  });

  factory ReviewEntity.fromJson(Map<String, dynamic> json) {
    return ReviewEntity(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      profilePicture: json['profile_picture']?.toString() ?? '',
      coverPhoto: json['cover_photo']?.toString() ?? '',
      isVerified: json['is_verified'] == true,
    );
  }
}

class ReviewResponse {
  final List<ReviewModel> data;
  final int totalCount;
  final int totalReviewCount;
  final double overallRating;
  final bool? hasReviewed;
  final bool? canReview;
  final String canReviewReason;
  final int limit;
  final int nextPage;
  final int totalPages;
  final int currentPage;

  ReviewResponse({
    required this.data,
    required this.totalCount,
    required this.totalReviewCount,
    required this.overallRating,
    this.hasReviewed,
    this.canReview,
    this.canReviewReason = '',
    required this.limit,
    required this.nextPage,
    required this.totalPages,
    required this.currentPage,
  });

  factory ReviewResponse.fromJson(Map<String, dynamic> json) {
    final parsedTotal =
        (json['total_review_count'] ?? json['totalCount'] ?? json['total_count'] ?? 0) as num;
    final parsedRating =
        (json['overall_rating'] ?? json['average_rating'] ?? 0.0) as num;
    final dynamic rawHasReviewed = json['has_reviewed'] ?? json['hasReviewed'];
    final dynamic rawCanReview = json['can_review'] ?? json['canReview'];
    final String parsedCanReviewReason =
        (json['can_review_reason'] ?? json['canReviewReason'] ?? '')
            .toString()
            .trim();

    return ReviewResponse(
      data: (json['data'] as List?)
              ?.map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      totalCount: parsedTotal.toInt(),
      totalReviewCount: parsedTotal.toInt(),
      overallRating: parsedRating.toDouble(),
      hasReviewed: rawHasReviewed is bool ? rawHasReviewed : null,
      canReview: rawCanReview is bool ? rawCanReview : null,
      canReviewReason: parsedCanReviewReason,
      limit: (json['limit'] as num?)?.toInt() ?? 10,
      nextPage: ((json['next_page'] ?? json['nextPage']) as num?)?.toInt() ?? 0,
      totalPages: ((json['total_pages'] ?? json['totalPages']) as num?)?.toInt() ?? 1,
      currentPage: ((json['current_page'] ?? json['currentPage']) as num?)?.toInt() ?? 1,
    );
  }
}
