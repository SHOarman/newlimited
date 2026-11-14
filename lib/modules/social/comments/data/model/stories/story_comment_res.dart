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
  final String text;
  final DateTime createdAt;
  final CommentUser user;
  final int likeCount;
  final String? userReaction;

  Comment({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.user,
    required this.likeCount,
    this.userReaction,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] ?? '',
      text: json['text'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      user: CommentUser.fromJson(json['user'] ?? {}),
      likeCount: json['like_count'] ?? 0,
      userReaction: json['user_reaction'],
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
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
      isVerified: json['is_verified'] ?? false,
      profilePicture: json['profile_picture'] ?? '',
    );
  }
}
