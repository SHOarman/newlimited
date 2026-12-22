class StoryCommentsResponse {
  final List<Comment> comments;
  final String storyId;

  StoryCommentsResponse({required this.comments, required this.storyId});

  factory StoryCommentsResponse.fromJson(Map<String, dynamic> json) {
    return StoryCommentsResponse(
      storyId: json['story_id'] ?? '',
      comments: json['comments'] == null
          ? []
          : List<Comment>.from(
              json['comments'].map((x) => Comment.fromJson(x)),
            ),
    );
  }
}

class Comment {
  final String id;
  final String userId;
  final String text;
  final DateTime createdAt;
  final CommentUser user;
  final int likeCount;
  final String? userReaction;

  Comment({
    required this.id,
    this.userId = '',
    required this.text,
    required this.createdAt,
    required this.user,
    required this.likeCount,
    this.userReaction,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    final parsedUser = CommentUser.fromJson(userMap);
    final rawUserId = parsedUser.id.isNotEmpty
        ? parsedUser.id
        : (json['user_id']?.toString() ?? '');
    return Comment(
      id: json['id']?.toString() ?? '',
      userId: rawUserId,
      text: json['text']?.toString() ?? json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      user: parsedUser,
      likeCount: (json['like_count'] is num) ? (json['like_count'] as num).toInt() : 0,
      userReaction: json['user_reaction']?.toString(),
    );
  }
}

class CommentUser {
  final String id;
  final String username;
  final String fullName;
  final bool isVerified;
  final String profilePicture;

  CommentUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.isVerified,
    required this.profilePicture,
  });

  factory CommentUser.fromJson(Map<String, dynamic> json) {
    return CommentUser(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      isVerified: json['is_verified'] == true,
      profilePicture: json['profile_picture']?.toString() ?? '',
    );
  }
}
