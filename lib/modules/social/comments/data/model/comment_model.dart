class CommentModel {
  final String id;
  final String userName;
  final String userAvatar;
  final String text;
  final DateTime createdAt;
  final int likeCount; // 🔹 Added: To show number of likes
  final bool isLiked;

  final String? parentId;
  final List<CommentModel> replies;
  final int replyCount;
  final bool isRepliesLoading;
  final bool isRepliesLoaded;
  final bool isSending;

  CommentModel({
    required this.id,
    required this.userName,
    required this.userAvatar,
    required this.text,
    required this.createdAt,
    this.parentId,
    this.replies = const [],
    this.likeCount = 0, // 🔹 Default to 0
    this.isLiked = false, // 🔹 Default to false
    this.replyCount = 0,
    this.isRepliesLoading = false,
    this.isRepliesLoaded = false,
    this.isSending = false,
  });

  CommentModel copyWith({
    String? id,
    String? userName,
    String? userAvatar,
    String? text,
    DateTime? createdAt,
    String? parentId,
    List<CommentModel>? replies,
    int? likeCount,
    bool? isLiked,
    int? replyCount,
    bool? isRepliesLoading,
    bool? isRepliesLoaded,
    bool? isSending,
  }) {
    return CommentModel(
      id: id ?? this.id,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      parentId: parentId ?? this.parentId,
      replies: replies ?? this.replies,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      replyCount: replyCount ?? this.replyCount,
      isRepliesLoading: isRepliesLoading ?? this.isRepliesLoading,
      isRepliesLoaded: isRepliesLoaded ?? this.isRepliesLoaded,
      isSending: isSending ?? this.isSending,
    );
  }

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id']?.toString() ?? '',
      userName: json['user']?['username']?.toString() ?? json['username']?.toString() ?? '',
      userAvatar: json['user']?['profile_picture']?.toString() ?? json['profile_picture']?.toString() ?? '',
      text: json['text']?.toString() ?? json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      parentId: json['parent_id']?.toString(),
      likeCount: json['like_count'] ?? json['likes'] ?? 0,
      isLiked: json['is_liked'] ?? false,
      replyCount: json['reply_count'] ?? json['replies_count'] ?? 0,
    );
  }
}
