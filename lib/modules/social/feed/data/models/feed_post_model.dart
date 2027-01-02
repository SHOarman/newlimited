import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';

class PostGroupInfo {
  final String id;
  final String name;
  final String coverUrl;
  final String privacyLevel;
  final int membersCount;
  final bool allowPostApproval;
  final bool isOwner;
  final bool isMember;
  final String myRole;
  final String myStatus;
  final bool canJoin;
  final bool canLeave;

  const PostGroupInfo({
    this.id = '',
    this.name = '',
    this.coverUrl = '',
    this.privacyLevel = 'PUBLIC',
    this.membersCount = 1,
    this.allowPostApproval = false,
    this.isOwner = false,
    this.isMember = false,
    this.myRole = '',
    this.myStatus = '',
    this.canJoin = false,
    this.canLeave = false,
  });

  bool get isModerator =>
      isOwner ||
      myRole.toLowerCase() == 'owner' ||
      myRole.toLowerCase() == 'admin' ||
      myRole.toLowerCase() == 'moderator';

  PostGroupInfo copyWith({
    String? id,
    String? name,
    String? coverUrl,
    String? privacyLevel,
    int? membersCount,
    bool? allowPostApproval,
    bool? isOwner,
    bool? isMember,
    String? myRole,
    String? myStatus,
    bool? canJoin,
    bool? canLeave,
  }) {
    return PostGroupInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      coverUrl: coverUrl ?? this.coverUrl,
      privacyLevel: privacyLevel ?? this.privacyLevel,
      membersCount: membersCount ?? this.membersCount,
      allowPostApproval: allowPostApproval ?? this.allowPostApproval,
      isOwner: isOwner ?? this.isOwner,
      isMember: isMember ?? this.isMember,
      myRole: myRole ?? this.myRole,
      myStatus: myStatus ?? this.myStatus,
      canJoin: canJoin ?? this.canJoin,
      canLeave: canLeave ?? this.canLeave,
    );
  }

  factory PostGroupInfo.fromJson(Map<String, dynamic> json) {
    final role = (json['my_role'] ?? '').toString();
    final owner = json['is_owner'] == true || role.toLowerCase() == 'owner';
    final member = json['is_member'] == true || owner;
    return PostGroupInfo(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      coverUrl: (json['cover_url'] ?? json['cover_photo'] ?? '').toString(),
      privacyLevel: (json['privacy_level'] ?? 'PUBLIC').toString(),
      membersCount: (json['members_count'] is num)
          ? (json['members_count'] as num).toInt()
          : ((json['total_member_count'] is num)
              ? (json['total_member_count'] as num).toInt()
              : 1),
      allowPostApproval: json['allow_post_approval'] == true,
      isOwner: owner,
      isMember: member,
      myRole: role,
      myStatus: (json['my_status'] ?? '').toString(),
      canJoin: !member && (json['can_join'] == true),
      canLeave: !owner && (json['can_leave'] == true),
    );
  }
}

class PostModel {
  final String id;
  final String userId;
  final String type; // video, text_post, image, etc.
  final String title;
  final String caption;
  final String audienceType;
  final String groupId;
  final PostGroupInfo? group;
  final bool isPinned;
  final String approvalStatus; // 'approved' | 'pending' | 'rejected'
  final String rejectionReason;
  final int totalLikeCount;
  final Map<String, int> reactions;
  final int totalCommentCount;
  final double totalViewCount;
  final int totalShareCount;
  final int totalSaveCount;
  final UserModel? user;
  final List<MediaModel> media;
  final List<HashtagModel> hashtags;
  final PollModel? poll;
  final DateTime? createdAt;
  final bool isSaved;
  final bool isSeen;
  final bool isReacted;
  final String userReaction;
  final PostModel? sharedPost;

  static int _parseIntCount(dynamic raw) {
    if (raw is num) {
      final v = raw.toInt();
      return v < 0 ? 0 : v;
    }
    if (raw is String) {
      final v = int.tryParse(raw.trim());
      if (v != null) return v < 0 ? 0 : v;
    }
    return 0;
  }

  PostModel({
    this.id = '',
    this.userId = '',
    this.type = '',
    this.title = '',
    this.caption = '',
    this.audienceType = 'public',
    this.groupId = '',
    this.group,
    this.isPinned = false,
    this.approvalStatus = 'approved',
    this.rejectionReason = '',
    this.totalLikeCount = 0,
    this.reactions = const {
      'love': 0,
      'disagree': 0,
      'congratulations': 0,
      'learned': 0,
      'wow': 0,
      'appreciate': 0,
      'insightful': 0,
    },
    this.totalCommentCount = 0,
    this.totalViewCount = 0,
    this.totalShareCount = 0,
    this.totalSaveCount = 0,
    this.user,
    this.media = const [],
    this.hashtags = const [],
    this.poll,
    this.createdAt,
    this.isSaved = false,
    this.isSeen = false,
    this.isReacted = false,
    this.userReaction = '',
    this.sharedPost,
  });

  PostModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? caption,
    String? audienceType,
    String? groupId,
    PostGroupInfo? group,
    bool? isPinned,
    String? approvalStatus,
    String? rejectionReason,
    int? totalLikeCount,
    Map<String, int>? reactions,
    int? totalCommentCount,
    double? totalViewCount,
    int? totalShareCount,
    int? totalSaveCount,
    UserModel? user,
    List<MediaModel>? media,
    List<HashtagModel>? hashtags,
    PollModel? poll,
    DateTime? createdAt,
    bool? isSaved,
    bool? isSeen,
    bool? isReacted,
    String? userReaction,
    PostModel? sharedPost,
  }) {
    return PostModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      caption: caption ?? this.caption,
      audienceType: audienceType ?? this.audienceType,
      groupId: groupId ?? this.groupId,
      group: group ?? this.group,
      isPinned: isPinned ?? this.isPinned,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      totalLikeCount: totalLikeCount ?? this.totalLikeCount,
      reactions: reactions ?? this.reactions,
      totalCommentCount: totalCommentCount ?? this.totalCommentCount,
      totalViewCount: totalViewCount ?? this.totalViewCount,
      totalShareCount: totalShareCount ?? this.totalShareCount,
      totalSaveCount: totalSaveCount ?? this.totalSaveCount,
      user: user ?? this.user,
      media: media ?? this.media,
      hashtags: hashtags ?? this.hashtags,
      poll: poll ?? this.poll,
      createdAt: createdAt ?? this.createdAt,
      isSaved: isSaved ?? this.isSaved,
      isSeen: isSeen ?? this.isSeen,
      isReacted: isReacted ?? this.isReacted,
      userReaction: userReaction ?? this.userReaction,
      sharedPost: sharedPost ?? this.sharedPost,
    );
  }

  factory PostModel.fromJson(Map<String, dynamic> json) {
    PostModel? parsedSharedPost;
    if (json['shared_post'] != null && json['shared_post'] is Map<String, dynamic>) {
      parsedSharedPost = PostModel.fromJson(json['shared_post']);
    }

    String cleanText(dynamic value) {
      if (value == null) return '';
      final s = value.toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return '';
      return s;
    }

    // 1. Extract Top Level Values
    final String postId = json['id']?.toString() ?? '';
    final String postType = cleanText(json['type']).toLowerCase();
    final String mediaUrl = cleanText(json['media_url']);

    // 2. Handle Nested Objects
    final stats = json['stats'] ?? {};
    final reactions = stats['reactions'] ?? {};
    final interaction = json['user_interaction'] is Map<String, dynamic>
        ? json['user_interaction'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final String rawUserReaction = interaction['user_reaction']?.toString() ??
        interaction['reaction_type']?.toString() ??
        json['user_reaction']?.toString() ??
        json['reaction_type']?.toString() ??
        '';
    final bool? rawIsReacted = interaction['is_reacted'] is bool
        ? interaction['is_reacted'] as bool
        : (json['is_reacted'] is bool ? json['is_reacted'] as bool : null);
    final bool resolvedIsReacted =
        rawIsReacted ?? rawUserReaction.trim().isNotEmpty;
    final String resolvedUserReaction = resolvedIsReacted
        ? (rawUserReaction.trim().isNotEmpty ? rawUserReaction.trim() : 'love')
        : '';

    // Parse the 7 reaction keys from stats.reactions
    final Map<String, int> parsedReactions = {
      'love': (reactions is Map && reactions['love'] is num) ? (reactions['love'] as num).toInt() : 0,
      'disagree': (reactions is Map && reactions['disagree'] is num) ? (reactions['disagree'] as num).toInt() : 0,
      'congratulations': (reactions is Map && reactions['congratulations'] is num) ? (reactions['congratulations'] as num).toInt() : 0,
      'learned': (reactions is Map && reactions['learned'] is num) ? (reactions['learned'] as num).toInt() : 0,
      'wow': (reactions is Map && reactions['wow'] is num) ? (reactions['wow'] as num).toInt() : 0,
      'appreciate': (reactions is Map && reactions['appreciate'] is num) ? (reactions['appreciate'] as num).toInt() : 0,
      'insightful': (reactions is Map && reactions['insightful'] is num) ? (reactions['insightful'] as num).toInt() : 0,
    };

    // Calculate total reactions count from reactions map if present
    int totalReactions = 0;
    if (reactions is Map) {
      reactions.forEach((key, value) {
        if (value is num) {
          totalReactions += value.toInt();
        }
      });
    }

    // 3. Handle Media Logic
    // Prefer the full `media` array when present (multi-media / mixed posts also include `media_url` for media[0])
    List<MediaModel> mediaList = [];

    if (json['media'] != null && json['media'] is List && (json['media'] as List).isNotEmpty) {
      mediaList = (json['media'] as List)
          .whereType<Map<String, dynamic>>()
          .map((i) => MediaModel.fromJson(i))
          .toList();
    } else if (mediaUrl.isNotEmpty) {
      final lower = mediaUrl.toLowerCase();
      final isVideoExtension = lower.endsWith('.mp4') ||
          lower.endsWith('.mov') ||
          lower.endsWith('.webm') ||
          lower.endsWith('.mkv') ||
          lower.endsWith('.m4v') ||
          lower.endsWith('.3gp') ||
          lower.endsWith('.avi');

      // Determine if it's a video based on extension or API post type
      String derivedType = 'image';
      if (lower.contains('text_dummy_holder') || postType == 'text' || lower.endsWith('.txt')) {
        derivedType = 'text';
      } else if (isVideoExtension || postType == 'video') {
        derivedType = 'video';
      }

      mediaList = [
        MediaModel(
          url: mediaUrl,
          thumbnailUrl: json['thumbnail_url']?.toString() ?? '',
          id: '${postId}_media', // Unique ID for the media
          postId: postId, // Link back to the post
          mediaType: derivedType, // 'video' or 'image'
          provider: 'google_cloud',
          providerId: '',
        ),
      ];
    }

    // Text / poll posts created from the app carry a 1x1 dummy PNG (backend requires a file).
    // It is not real content, so never render it.
    final bool isTextOrPoll = postType == 'text' || postType == 'poll';
    if (isTextOrPoll) {
      mediaList = [];
    }

    // Parse caption and title cleanly (never treat "null" string as real text)
    final String title = cleanText(json['title']);
    final String rawCaption = cleanText(json['caption']);
    String caption = rawCaption.isNotEmpty ? rawCaption : title;

    // Hide placeholder / duplicate captions on poll posts
    final pollJson = json['poll'];
    if (pollJson is Map) {
      final question = cleanText(pollJson['question']);
      final trimmed = caption.trim();
      if (trimmed == 'Post' || (question.isNotEmpty && trimmed == question)) {
        caption = '';
      }
    }

    final lowerUrl = isTextOrPoll
        ? ''
        : (Uri.tryParse(mediaUrl)?.path ?? mediaUrl).toLowerCase();
    final bool isMultiOrMixed = postType == 'mixed' || mediaList.length > 1;
    final bool hasVideo = !isMultiOrMixed &&
        (postType == 'video' ||
            mediaList.any((m) => m.mediaType == 'video') ||
            lowerUrl.endsWith('.mp4') ||
            lowerUrl.endsWith('.mov') ||
            lowerUrl.endsWith('.webm') ||
            lowerUrl.endsWith('.mkv'));
    final bool hasImage = !isMultiOrMixed &&
        !hasVideo &&
        (postType == 'image' || mediaList.any((m) => m.mediaType == 'image'));

    final String resolvedType = isMultiOrMixed
        ? (postType.isNotEmpty ? postType : 'mixed')
        : (hasVideo
            ? 'video'
            : (hasImage
                ? 'image'
                : (postType.isNotEmpty ? postType : 'text')));

    String cleanId(dynamic value) {
      final s = cleanText(value);
      if (s == '00000000-0000-0000-0000-000000000000') return '';
      return s;
    }

    final Map<String, dynamic>? rawUserMap =
        json['user'] is Map<String, dynamic>
            ? json['user'] as Map<String, dynamic>
            : (json['author'] is Map<String, dynamic>
                ? json['author'] as Map<String, dynamic>
                : null);

    UserModel? parsedUser;
    if (rawUserMap != null) {
      parsedUser = UserModel.fromJson(rawUserMap);
    } else {
      final fallbackUserId = cleanId(json['user_id'] ?? json['author_id']);
      final fallbackUsername = cleanText(
        json['username'] ?? json['author_username'],
      );
      final fallbackFullName = cleanText(
        json['full_name'] ?? json['author_full_name'] ?? json['author_name'],
      );
      final fallbackAvatar = cleanText(
        json['profile_picture'] ??
            json['author_profile_picture'] ??
            json['author_avatar'] ??
            json['avatar_url'],
      );
      if (fallbackUserId.isNotEmpty ||
          fallbackUsername.isNotEmpty ||
          fallbackFullName.isNotEmpty) {
        parsedUser = UserModel(
          id: fallbackUserId,
          username: fallbackUsername,
          fullName:
              fallbackFullName.isNotEmpty ? fallbackFullName : fallbackUsername,
          profilePicture: fallbackAvatar,
          isVerified: json['is_verified'] == true ||
              json['author_is_verified'] == true,
        );
      }
    }

    final String resolvedUserId = cleanId(parsedUser?.id).isNotEmpty
        ? cleanId(parsedUser?.id)
        : cleanId(json['user_id'] ?? json['author_id']);
    if (parsedUser != null &&
        cleanId(parsedUser.id).isEmpty &&
        resolvedUserId.isNotEmpty) {
      parsedUser = parsedUser.copyWith(id: resolvedUserId);
    }

    final PostGroupInfo? parsedGroup = (json['group'] is Map<String, dynamic>)
        ? PostGroupInfo.fromJson(json['group'] as Map<String, dynamic>)
        : null;
    final String parsedGroupId =
        (json['group_id'] ?? parsedGroup?.id ?? '').toString();

    return PostModel(
      id: postId,
      userId: resolvedUserId,
      type: resolvedType,
      title: title,
      caption: caption,
      audienceType: parsedGroupId.isNotEmpty
          ? 'group'
          : (json['audience_type']?.toString() ?? 'public'),
      groupId: parsedGroupId,
      group: parsedGroup,
      isPinned: json['is_pinned'] == true,
      approvalStatus: (json['approval_status'] ?? 'approved').toString(),
      rejectionReason: (json['rejection_reason'] ?? '').toString(),

      // Stats from nested objects
      totalLikeCount: totalReactions > 0
          ? totalReactions
          : (reactions['love'] ??
              reactions['like'] ??
              stats['total_like_count'] ??
              stats['like_count'] ??
              json['total_like_count'] ??
              json['like_count'] ??
              stats['likes'] ??
              json['total_likes'] ??
              0),
      reactions: parsedReactions,
      totalCommentCount: stats['comment_count'] ??
          stats['total_comment_count'] ??
          json['total_comment_count'] ??
          json['comment_count'] ??
          stats['comments'] ??
          json['total_comments'] ??
          0,
      totalViewCount: (stats['view_count'] ?? json['view_count'] ?? 0).toDouble(),
      totalShareCount: stats['share_count'] ??
          stats['total_share_count'] ??
          json['share_count'] ??
          json['total_share_count'] ??
          stats['shares'] ??
          0,
      totalSaveCount: _parseIntCount(
        stats['save_count'] ??
            stats['total_save_count'] ??
            stats['saves'] ??
            json['save_count'] ??
            json['total_save_count'],
      ),

      user: parsedUser,
      media: mediaList,

      // Interaction from nested objects
      isSaved: interaction['is_saved'] == true || json['is_saved'] == true,
      isSeen: json['is_seen'] == true,
      isReacted: resolvedIsReacted,
      userReaction: resolvedUserReaction,

      hashtags: json['hashtags'] != null && json['hashtags'] is List
          ? (json['hashtags'] as List)
                .map((i) => HashtagModel.fromJson(i))
                .toList()
          : [],

      poll: json['poll'] != null ? PollModel.fromJson(json['poll']) : null,

      sharedPost: parsedSharedPost,

      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'caption': caption,
      'stats': {
        'like_count': totalLikeCount,
        'reactions': reactions,
        'comment_count': totalCommentCount,
        'view_count': totalViewCount,
        'share_count': totalShareCount,
      },
      'user_interaction': {
        'is_saved': isSaved,
        'user_reaction': userReaction,
        'is_reacted': isReacted,
      },
      'user': user?.toJson(),
      'media_url': media.isNotEmpty ? media.first.url : null,
      'created_at': createdAt?.toIso8601String(),
      'shared_post': sharedPost?.toJson(),
    };
  }
}

class UserModel {
  final String id;
  final String username;
  final String
  fullName; // API doesn't provide this in the snippet, we'll use username as fallback
  final String profilePicture;
  final bool isVerified;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool followRequested;
  final int followerCount;
  final int followingCount;

  UserModel({
    this.id = '',
    this.username = '',
    this.fullName = '',
    this.profilePicture = '',
    this.isVerified = false,
    this.isFollowing = false,
    this.isFollowedBy = false,
    this.followRequested = false,
    this.followerCount = 0,
    this.followingCount = 0,
  });

  UserModel copyWith({
    String? id,
    String? username,
    String? fullName,
    String? profilePicture,
    bool? isVerified,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? followRequested,
    int? followerCount,
    int? followingCount,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      profilePicture: profilePicture ?? this.profilePicture,
      isVerified: isVerified ?? this.isVerified,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      followRequested: followRequested ?? this.followRequested,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    String clean(dynamic value) {
      if (value == null) return '';
      final s = value.toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return '';
      return s;
    }

    final rawId = clean(json['id'] ?? json['user_id']);
    final id = rawId == '00000000-0000-0000-0000-000000000000' ? '' : rawId;
    final username = clean(json['username'] ?? json['handle']);
    final fullName = clean(json['full_name'] ?? json['name']);
    final profilePicture = clean(
      json['profile_picture'] ?? json['avatar_url'] ?? json['avatar'],
    );

    return UserModel(
      id: id,
      username: username,
      fullName: fullName.isNotEmpty ? fullName : username,
      profilePicture: profilePicture,
      isVerified: json['is_verified'] == true,
      isFollowing: json['is_following'] ?? false,
      isFollowedBy: json['is_followed_by'] ?? false,
      followRequested: json['follow_requested'] ?? false,
      followerCount: json['follower_count'] ?? 0,
      followingCount: json['following_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'profile_picture': profilePicture,
      'is_verified': isVerified,
      'is_following': isFollowing,
      'is_followed_by': isFollowedBy,
      'follow_requested': followRequested,
    };
  }
}

class HashtagModel {
  final String id;
  final String name;

  HashtagModel({this.id = '', this.name = ''});

  factory HashtagModel.fromJson(Map<String, dynamic> json) {
    return HashtagModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class PollModel {
  final String id;
  final String question;
  final bool allowMultiple;
  final List<PollOptionModel> options;
  final DateTime? expiresAt;
  final int totalVotes;
  final bool hasVoted;
  final String? userVotedOptionId;

  PollModel({
    this.id = '',
    this.question = '',
    this.allowMultiple = false,
    this.options = const [],
    this.expiresAt,
    this.totalVotes = 0,
    this.hasVoted = false,
    this.userVotedOptionId,
  });

  factory PollModel.fromJson(Map<String, dynamic> json) {
    final parsedOptions = json['options'] != null && json['options'] is List
        ? (json['options'] as List)
            .whereType<Map<String, dynamic>>()
            .map((i) => PollOptionModel.fromJson(i))
            .toList()
        : <PollOptionModel>[];

    final rawVoted = json['user_vote'] ??
        json['user_voted_option_id'] ??
        json['voted_option_id'] ??
        json['selected_option_id'];
    String? votedId = rawVoted?.toString();
    if (votedId == null || votedId.isEmpty) {
      for (final opt in parsedOptions) {
        if (opt.isVoted) {
          votedId = opt.id;
          break;
        }
      }
    }

    final int sumVotes = parsedOptions.fold(0, (sum, o) => sum + o.voteCount);
    final int parsedTotal = (json['total_votes'] as num?)?.toInt() ?? sumVotes;

    return PollModel(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      allowMultiple: json['allow_multiple'] ?? false,
      options: parsedOptions,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      totalVotes: parsedTotal > 0 ? parsedTotal : sumVotes,
      hasVoted: json['has_voted'] == true || (votedId != null && votedId.isNotEmpty),
      userVotedOptionId: votedId,
    );
  }

  PollModel copyWith({
    String? id,
    String? question,
    bool? allowMultiple,
    List<PollOptionModel>? options,
    DateTime? expiresAt,
    int? totalVotes,
    bool? hasVoted,
    String? userVotedOptionId,
  }) {
    return PollModel(
      id: id ?? this.id,
      question: question ?? this.question,
      allowMultiple: allowMultiple ?? this.allowMultiple,
      options: options ?? this.options,
      expiresAt: expiresAt ?? this.expiresAt,
      totalVotes: totalVotes ?? this.totalVotes,
      hasVoted: hasVoted ?? this.hasVoted,
      userVotedOptionId: userVotedOptionId ?? this.userVotedOptionId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'total_votes': totalVotes,
      'has_voted': hasVoted,
      'user_vote': userVotedOptionId,
      'options': options.map((i) => i.toJson()).toList(),
    };
  }
}

class PollOptionModel {
  final String id;
  final String optionText;
  final int position;
  final int voteCount;
  final bool isVoted;

  PollOptionModel({
    this.id = '',
    this.optionText = '',
    this.position = 0,
    this.voteCount = 0,
    this.isVoted = false,
  });

  PollOptionModel copyWith({
    String? id,
    String? optionText,
    int? position,
    int? voteCount,
    bool? isVoted,
  }) {
    return PollOptionModel(
      id: id ?? this.id,
      optionText: optionText ?? this.optionText,
      position: position ?? this.position,
      voteCount: voteCount ?? this.voteCount,
      isVoted: isVoted ?? this.isVoted,
    );
  }

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      id: json['id']?.toString() ?? '',
      optionText: json['option_text']?.toString() ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
      voteCount: (json['vote_count'] as num?)?.toInt() ?? 0,
      isVoted: json['is_voted'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'option_text': optionText,
      'vote_count': voteCount,
      'is_voted': isVoted,
    };
  }
}

/// Parsed response from `POST /api/posts/{postId}/save` or
/// `DELETE /api/posts/{postId}/save`.
class PostSaveResult {
  final bool? isSaved;
  final int? saveCount;

  const PostSaveResult({this.isSaved, this.saveCount});

  factory PostSaveResult.fromResponse(dynamic response) {
    if (response is! Map) return const PostSaveResult();
    final data = response['data'] is Map ? response['data'] as Map : null;

    bool? isSaved;
    if (data != null && data['is_saved'] is bool) {
      isSaved = data['is_saved'] as bool;
    } else if (data != null) {
      final action = data['action']?.toString().toLowerCase();
      if (action == 'saved') isSaved = true;
      if (action == 'unsaved') isSaved = false;
    }
    if (isSaved == null && response['is_saved'] is bool) {
      isSaved = response['is_saved'] as bool;
    } else if (isSaved == null) {
      final action = response['action']?.toString().toLowerCase();
      if (action == 'saved') isSaved = true;
      if (action == 'unsaved') isSaved = false;
    }

    int? parseCount(dynamic raw) {
      if (raw is num) {
        final v = raw.toInt();
        return v < 0 ? 0 : v;
      }
      if (raw is String) {
        final v = int.tryParse(raw.trim());
        if (v != null) return v < 0 ? 0 : v;
      }
      return null;
    }

    final int? saveCount = parseCount(
      data?['save_count'] ??
          data?['total_save_count'] ??
          response['save_count'] ??
          response['total_save_count'],
    );

    return PostSaveResult(isSaved: isSaved, saveCount: saveCount);
  }
}
