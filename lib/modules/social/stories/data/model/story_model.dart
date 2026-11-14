class StoryResponse {
  final List<UserStoryGroup> data;
  final String? nextCursor;

  StoryResponse({required this.data, this.nextCursor});

  factory StoryResponse.fromJson(Map<String, dynamic> json) {
    return StoryResponse(
      data: (json['data'] as List)
          .map((i) => UserStoryGroup.fromJson(i))
          .toList(),
      nextCursor: json['next_cursor'],
    );
  }
}

class UserStoryGroup {
  final Story latestStory;
  final StoryUser user;

  UserStoryGroup({required this.latestStory, required this.user});

  factory UserStoryGroup.fromJson(Map<String, dynamic> json) {
    return UserStoryGroup(
      latestStory: Story.fromJson(json['latest_story']),
      user: StoryUser.fromJson(json['user']),
    );
  }
}

class Story {
  final String id;
  final bool isViewed;
  final String thumbnailUrl;
  final String type;

  Story({
    required this.id,
    required this.isViewed,
    required this.thumbnailUrl,
    required this.type,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'],
      isViewed: json['is_viewed'] ?? false,
      thumbnailUrl: json['thumbnail_url'] ?? '',
      type: json['type'],
    );
  }
}

class StoryUser {
  final String id;
  final String username;
  final String fullName;
  final String avatarUrl;

  StoryUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
  });

  factory StoryUser.fromJson(Map<String, dynamic> json) {
    return StoryUser(
      id: json['id'],
      username: json['username'],
      fullName: json['full_name'],
      avatarUrl: json['avatar_url'] ?? '',
    );
  }
}

class StoryModel {
  final String id;
  final String type; // "image" or "text"
  final String mediaUrl;
  final String textMetadata;
  final String thumbnailUrl;
  final bool isViewed;
  final bool allowComments;
  final bool allowReactions;
  final bool hasReacted;
  final String? reactionType;
  final int totalComments;
  final int totalReactions;
  final int totalViews;
  final int videoDuration;
  final DateTime createdAt;
  final DateTime expiredAt;

  StoryModel({
    required this.id,
    required this.type,
    required this.mediaUrl,
    required this.textMetadata,
    required this.thumbnailUrl,
    required this.isViewed,
    required this.allowComments,
    required this.allowReactions,
    required this.hasReacted,
    this.reactionType,
    required this.totalComments,
    required this.totalReactions,
    required this.totalViews,
    required this.videoDuration,
    required this.createdAt,
    required this.expiredAt,
  });

  factory StoryModel.fromJson(Map<String, dynamic> json) {
    final bool hasReact = json["has_reacted"] == true ||
        json["has_reacted"] == 1 ||
        json["user_reaction"] != null ||
        json["reaction_type"] != null ||
        json["reaction"] != null;

    final String? rType = json["reaction_type"]?.toString() ??
        json["user_reaction"]?.toString() ??
        json["reaction"]?.toString();

    return StoryModel(
      id: json["id"] ?? "",
      type: json["type"] ?? "text",
      mediaUrl: json["media_url"] ?? "",
      textMetadata: json["text_metadata"] ?? "",
      thumbnailUrl: json["thumbnail_url"] ?? "",
      isViewed: json["is_viewed"] ?? false,
      allowComments: json["allow_comments"] ?? true,
      allowReactions: json["allow_reactions"] ?? true,
      hasReacted: hasReact,
      reactionType: rType,
      totalComments: json["total_comments"] ?? 0,
      totalReactions: json["total_reactions"] ?? 0,
      totalViews: json["total_views"] ?? 0,
      videoDuration: json["video_duration"] ?? 0,
      createdAt: json["created_at"] != null
          ? DateTime.parse(json["created_at"])
          : DateTime.now(),
      expiredAt: json["expired_at"] != null
          ? DateTime.parse(json["expired_at"])
          : DateTime.now(),
    );
  }

  StoryModel copyWith({
    String? id,
    String? type,
    String? mediaUrl,
    String? textMetadata,
    String? thumbnailUrl,
    bool? isViewed,
    bool? allowComments,
    bool? allowReactions,
    bool? hasReacted,
    String? reactionType,
    int? totalComments,
    int? totalReactions,
    int? totalViews,
    int? videoDuration,
    DateTime? createdAt,
    DateTime? expiredAt,
  }) {
    return StoryModel(
      id: id ?? this.id,
      type: type ?? this.type,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      textMetadata: textMetadata ?? this.textMetadata,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isViewed: isViewed ?? this.isViewed,
      allowComments: allowComments ?? this.allowComments,
      allowReactions: allowReactions ?? this.allowReactions,
      hasReacted: hasReacted ?? this.hasReacted,
      reactionType: reactionType ?? this.reactionType,
      totalComments: totalComments ?? this.totalComments,
      totalReactions: totalReactions ?? this.totalReactions,
      totalViews: totalViews ?? this.totalViews,
      videoDuration: videoDuration ?? this.videoDuration,
      createdAt: createdAt ?? this.createdAt,
      expiredAt: expiredAt ?? this.expiredAt,
    );
  }
}
