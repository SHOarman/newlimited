import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

String _cleanString(dynamic value) {
  if (value == null) return '';
  final s = value.toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return '';
  return s;
}

String _cleanUuid(dynamic value) {
  final s = _cleanString(value);
  if (s == '00000000-0000-0000-0000-000000000000') return '';
  return s;
}

class SearchUserItem {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final bool isVerified;
  final String bio;
  final String city;
  final String country;
  final int mutualFriendsCount;
  final int followersCount;
  final bool isFollowing;
  final bool isFollowedBy;
  final String friendshipStatus; // 'none' | 'pending' | 'accepted'
  final String friendRequestDirection; // 'sent' | 'received' | ''
  final String friendRequestId;

  const SearchUserItem({
    this.id = '',
    this.fullName = '',
    this.username = '',
    this.profilePicture = '',
    this.isVerified = false,
    this.bio = '',
    this.city = '',
    this.country = '',
    this.mutualFriendsCount = 0,
    this.followersCount = 0,
    this.isFollowing = false,
    this.isFollowedBy = false,
    this.friendshipStatus = 'none',
    this.friendRequestDirection = '',
    this.friendRequestId = '',
  });

  String get displayName =>
      fullName.isNotEmpty ? fullName : (username.isNotEmpty ? username : 'User');

  String get normalizedFriendshipStatus => friendshipStatus.trim().toLowerCase();

  String get normalizedDirection => friendRequestDirection.trim().toLowerCase();

  String get locationLabel {
    if (city.isNotEmpty && country.isNotEmpty) return '$city, $country';
    if (city.isNotEmpty) return city;
    return country;
  }

  factory SearchUserItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = _cleanString(json['friendship_status']).toLowerCase();
    final status = rawStatus.isEmpty ? 'none' : rawStatus;
    final rawDirection = _cleanString(
      json['friend_request_direction'] ?? json['request_direction'],
    ).toLowerCase();

    return SearchUserItem(
      id: _cleanUuid(json['id'] ?? json['user_id']),
      fullName: _cleanString(json['full_name'] ?? json['name']),
      username: _cleanString(json['username'] ?? json['handle']),
      profilePicture: _cleanString(
        json['profile_picture'] ?? json['avatar_url'] ?? json['avatar'],
      ),
      isVerified: json['is_verified'] == true,
      bio: _cleanString(json['bio']),
      city: _cleanString(json['city']),
      country: _cleanString(json['country']),
      mutualFriendsCount: _parseInt(
        json['mutual_friends_count'] ?? json['mutual_connections_count'],
      ),
      followersCount: _parseInt(
        json['followers_count'] ?? json['follower_count'],
      ),
      isFollowing: json['is_following'] == true,
      isFollowedBy: json['is_followed_by'] == true,
      friendshipStatus: status,
      friendRequestDirection: rawDirection,
      friendRequestId: _cleanUuid(json['friend_request_id']),
    );
  }

  SearchUserItem copyWith({
    String? id,
    String? fullName,
    String? username,
    String? profilePicture,
    bool? isVerified,
    String? bio,
    String? city,
    String? country,
    int? mutualFriendsCount,
    int? followersCount,
    bool? isFollowing,
    bool? isFollowedBy,
    String? friendshipStatus,
    String? friendRequestDirection,
    String? friendRequestId,
  }) {
    return SearchUserItem(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      profilePicture: profilePicture ?? this.profilePicture,
      isVerified: isVerified ?? this.isVerified,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      country: country ?? this.country,
      mutualFriendsCount: mutualFriendsCount ?? this.mutualFriendsCount,
      followersCount: followersCount ?? this.followersCount,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      friendshipStatus: friendshipStatus ?? this.friendshipStatus,
      friendRequestDirection:
          friendRequestDirection ?? this.friendRequestDirection,
      friendRequestId: friendRequestId ?? this.friendRequestId,
    );
  }
}

class SearchHashtagItem {
  final String id;
  final String name;
  final int postCount;
  final int usageCount;

  const SearchHashtagItem({
    this.id = '',
    this.name = '',
    this.postCount = 0,
    this.usageCount = 0,
  });

  String get cleanName => name.trim().replaceFirst(RegExp(r'^#+'), '');

  String get displayTag => cleanName.isEmpty ? '' : '#$cleanName';

  int get effectiveCount => postCount > 0 ? postCount : usageCount;

  factory SearchHashtagItem.fromJson(Map<String, dynamic> json) {
    final rawName = _cleanString(json['name'] ?? json['tag'] ?? json['hashtag']);
    return SearchHashtagItem(
      id: _cleanUuid(json['id']),
      name: rawName.replaceFirst(RegExp(r'^#+'), ''),
      postCount: _parseInt(json['post_count'] ?? json['posts_count']),
      usageCount: _parseInt(json['usage_count'] ?? json['count']),
    );
  }
}

class SearchCounts {
  final int users;
  final int posts;
  final int reels;
  final int photos;
  final int groups;
  final int hashtags;
  final int total;

  const SearchCounts({
    this.users = 0,
    this.posts = 0,
    this.reels = 0,
    this.photos = 0,
    this.groups = 0,
    this.hashtags = 0,
    this.total = 0,
  });

  factory SearchCounts.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SearchCounts();
    final users = _parseInt(json['users']);
    final posts = _parseInt(json['posts']);
    final reels = _parseInt(json['reels']);
    final photos = _parseInt(json['photos']);
    final groups = _parseInt(json['groups']);
    final hashtags = _parseInt(json['hashtags']);
    final total = _parseInt(
      json['total'],
      fallback: users + posts + groups + hashtags,
    );
    return SearchCounts(
      users: users,
      posts: posts,
      reels: reels,
      photos: photos,
      groups: groups,
      hashtags: hashtags,
      total: total,
    );
  }
}

class UnifiedSearchResponse {
  final String query;
  final String type;
  final List<SearchUserItem> users;
  final List<PostModel> posts;
  final List<GroupModel> groups;
  final List<SearchHashtagItem> hashtags;
  final SearchCounts counts;

  const UnifiedSearchResponse({
    this.query = '',
    this.type = 'all',
    this.users = const [],
    this.posts = const [],
    this.groups = const [],
    this.hashtags = const [],
    this.counts = const SearchCounts(),
  });

  bool get isEmpty =>
      users.isEmpty && posts.isEmpty && groups.isEmpty && hashtags.isEmpty;

  factory UnifiedSearchResponse.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawUsers = dataMap['users'] is List ? dataMap['users'] as List : const [];
    final rawPosts = dataMap['posts'] is List ? dataMap['posts'] as List : const [];
    final rawGroups = dataMap['groups'] is List ? dataMap['groups'] as List : const [];
    final rawHashtags =
        dataMap['hashtags'] is List ? dataMap['hashtags'] as List : const [];

    final users = rawUsers
        .whereType<Map<String, dynamic>>()
        .map(SearchUserItem.fromJson)
        .where((u) => u.id.isNotEmpty)
        .toList();
    final posts = rawPosts
        .whereType<Map<String, dynamic>>()
        .map(PostModel.fromJson)
        .where((p) => p.id.isNotEmpty)
        .toList();
    final groups = rawGroups
        .whereType<Map<String, dynamic>>()
        .map(GroupModel.fromJson)
        .where((g) => g.id.isNotEmpty)
        .toList();
    final hashtags = rawHashtags
        .whereType<Map<String, dynamic>>()
        .map(SearchHashtagItem.fromJson)
        .where((h) => h.cleanName.isNotEmpty)
        .toList();

    final rawCounts = json['counts'] is Map<String, dynamic>
        ? json['counts'] as Map<String, dynamic>
        : null;
    final counts = rawCounts != null
        ? SearchCounts.fromJson(rawCounts)
        : SearchCounts(
            users: users.length,
            posts: posts.length,
            groups: groups.length,
            hashtags: hashtags.length,
            total: users.length + posts.length + groups.length + hashtags.length,
          );

    return UnifiedSearchResponse(
      query: _cleanString(json['query']),
      type: _cleanString(json['type']).isNotEmpty
          ? _cleanString(json['type'])
          : 'all',
      users: users,
      posts: posts,
      groups: groups,
      hashtags: hashtags,
      counts: counts,
    );
  }
}

class PaginatedSearchResult<T> {
  final List<T> items;
  final int page;
  final int limit;
  final int total;
  final bool hasMore;
  final SearchCounts? counts;

  const PaginatedSearchResult({
    required this.items,
    this.page = 1,
    this.limit = 15,
    this.total = 0,
    this.hasMore = false,
    this.counts,
  });
}
