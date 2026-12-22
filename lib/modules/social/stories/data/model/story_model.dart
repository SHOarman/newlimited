class StoryResponse {
  final List<UserStoryGroup> data;
  final String? nextCursor;

  StoryResponse({required this.data, this.nextCursor});

  factory StoryResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'];
    return StoryResponse(
      data: rawList is List
          ? rawList
              .whereType<Map<String, dynamic>>()
              .map((i) => UserStoryGroup.fromJson(i))
              .toList()
          : [],
      nextCursor: json['next_cursor']?.toString(),
    );
  }
}

class UserStoryGroup {
  final Story latestStory;
  final StoryUser user;
  final bool hasUnseen;
  final bool isSeen;
  final int unseenCount;
  final int seenCount;
  final int totalStories;

  UserStoryGroup({
    required this.latestStory,
    required this.user,
    this.hasUnseen = true,
    this.isSeen = false,
    this.unseenCount = 1,
    this.seenCount = 0,
    this.totalStories = 1,
  });

  factory UserStoryGroup.fromJson(Map<String, dynamic> json) {
    final latest = Story.fromJson(
      json['latest_story'] is Map<String, dynamic>
          ? json['latest_story'] as Map<String, dynamic>
          : <String, dynamic>{},
    );
    final bool hasUnseenVal = json['has_unseen'] != null
        ? json['has_unseen'] == true
        : !latest.isViewed;
    final bool isSeenVal = json['is_seen'] != null
        ? json['is_seen'] == true
        : !hasUnseenVal;

    return UserStoryGroup(
      latestStory: latest,
      user: StoryUser.fromJson(
        json['user'] is Map<String, dynamic>
            ? json['user'] as Map<String, dynamic>
            : <String, dynamic>{},
      ),
      hasUnseen: hasUnseenVal,
      isSeen: isSeenVal,
      unseenCount: (json['unseen_count'] is num)
          ? (json['unseen_count'] as num).toInt()
          : (hasUnseenVal ? 1 : 0),
      seenCount: (json['seen_count'] is num)
          ? (json['seen_count'] as num).toInt()
          : (isSeenVal ? 1 : 0),
      totalStories: (json['total_stories'] is num)
          ? (json['total_stories'] as num).toInt()
          : 1,
    );
  }

  UserStoryGroup copyWith({
    Story? latestStory,
    StoryUser? user,
    bool? hasUnseen,
    bool? isSeen,
    int? unseenCount,
    int? seenCount,
    int? totalStories,
  }) {
    return UserStoryGroup(
      latestStory: latestStory ?? this.latestStory,
      user: user ?? this.user,
      hasUnseen: hasUnseen ?? this.hasUnseen,
      isSeen: isSeen ?? this.isSeen,
      unseenCount: unseenCount ?? this.unseenCount,
      seenCount: seenCount ?? this.seenCount,
      totalStories: totalStories ?? this.totalStories,
    );
  }
}

class Story {
  final String id;
  final bool isViewed;
  final String mediaUrl;
  final String thumbnailUrl;
  final String textMetadata;
  final String type;
  final DateTime? createdAt;

  Story({
    required this.id,
    required this.isViewed,
    this.mediaUrl = '',
    required this.thumbnailUrl,
    this.textMetadata = '',
    required this.type,
    this.createdAt,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id']?.toString() ?? '',
      isViewed: json['is_viewed'] == true,
      mediaUrl: json['media_url']?.toString() ?? '',
      thumbnailUrl: json['thumbnail_url']?.toString() ?? '',
      textMetadata: json['text_metadata']?.toString() ?? '',
      type: json['type']?.toString() ?? 'text',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class StoryUser {
  final String id;
  final String username;
  final String fullName;
  final String avatarUrl;
  final bool isVerified;

  StoryUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.avatarUrl,
    this.isVerified = false,
  });

  factory StoryUser.fromJson(Map<String, dynamic> json) {
    return StoryUser(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? json['handle']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? json['profile_picture']?.toString() ?? '',
      isVerified: json['is_verified'] == true,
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
