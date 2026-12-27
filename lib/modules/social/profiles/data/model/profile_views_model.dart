class ProfileViewsResponse {
  final String profileId;
  final int totalViewCount;
  final int uniqueViewers;
  final List<ProfileViewer> viewers;

  ProfileViewsResponse({
    required this.profileId,
    required this.totalViewCount,
    required this.uniqueViewers,
    required this.viewers,
  });

  factory ProfileViewsResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final rawViewers = data['viewers'] is List ? data['viewers'] as List : const [];

    return ProfileViewsResponse(
      profileId: (data['profile_id'] ?? '').toString(),
      totalViewCount: (data['total_view_count'] as num?)?.toInt() ?? 0,
      uniqueViewers: (data['unique_viewers'] as num?)?.toInt() ?? 0,
      viewers: rawViewers
          .whereType<Map<String, dynamic>>()
          .map(ProfileViewer.fromJson)
          .toList(),
    );
  }
}

class ProfileViewer {
  final String viewerId;
  final String fullName;
  final String username;
  final String profilePicture;
  final bool isVerified;
  final bool isGuest;
  final bool manualAdded;
  final int viewCount;
  final String lastViewedAt;

  ProfileViewer({
    required this.viewerId,
    required this.fullName,
    this.username = '',
    this.profilePicture = '',
    this.isVerified = false,
    required this.isGuest,
    required this.manualAdded,
    required this.viewCount,
    required this.lastViewedAt,
  });

  bool get canOpenProfile =>
      viewerId.isNotEmpty && !isGuest && !manualAdded;

  factory ProfileViewer.fromJson(Map<String, dynamic> json) {
    String clean(dynamic value) {
      if (value == null) return '';
      final s = value.toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return '';
      return s;
    }

    final rawViewerId = clean(json['viewer_id']);
    final viewerId = rawViewerId == '00000000-0000-0000-0000-000000000000'
        ? ''
        : rawViewerId;
    final isGuest = json['is_guest'] == true;
    final manualAdded = json['manual_added'] == true;
    final username = clean(json['username']);
    final rawFullName = clean(json['full_name']);
    final fullName = rawFullName.isNotEmpty
        ? rawFullName
        : (username.isNotEmpty
            ? username
            : (isGuest ? 'Guest Viewer' : 'Unknown'));
    final profilePicture = clean(json['profile_picture']);

    return ProfileViewer(
      viewerId: viewerId,
      fullName: fullName,
      username: username,
      profilePicture: profilePicture,
      isVerified: json['is_verified'] == true,
      isGuest: isGuest,
      manualAdded: manualAdded,
      viewCount: (json['view_count'] as num?)?.toInt() ?? 0,
      lastViewedAt: clean(json['last_viewed_at']),
    );
  }
}

class ProfileViewStats {
  final String profileId;
  final int totalViews;
  final int uniqueUsers;
  final int guestViews;
  final int manualViews;
  final DateTime? mostRecentViewAt;

  const ProfileViewStats({
    required this.profileId,
    required this.totalViews,
    required this.uniqueUsers,
    required this.guestViews,
    required this.manualViews,
    this.mostRecentViewAt,
  });

  factory ProfileViewStats.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    DateTime? parsedRecent;
    final rawRecent = data['most_recent_view_at'];
    if (rawRecent != null) {
      final str = rawRecent.toString().trim();
      if (str.isNotEmpty &&
          str.toLowerCase() != 'null' &&
          !str.startsWith('0001-01-01')) {
        parsedRecent = DateTime.tryParse(str.replaceFirst(' ', 'T'))?.toLocal();
      }
    }

    return ProfileViewStats(
      profileId: (data['profile_id'] ?? '').toString(),
      totalViews: (data['total_views'] as num?)?.toInt() ?? 0,
      uniqueUsers: (data['unique_users'] as num?)?.toInt() ?? 0,
      guestViews: (data['guest_views'] as num?)?.toInt() ?? 0,
      manualViews: (data['manual_views'] as num?)?.toInt() ?? 0,
      mostRecentViewAt: parsedRecent,
    );
  }
}
