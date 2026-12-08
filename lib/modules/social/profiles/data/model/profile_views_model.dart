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

    final rawViewers = data['viewers'] as List<dynamic>? ?? const [];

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
  final String profilePicture;
  final bool isGuest;
  final bool manualAdded;
  final int viewCount;
  final String lastViewedAt;

  ProfileViewer({
    required this.viewerId,
    required this.fullName,
    this.profilePicture = '',
    required this.isGuest,
    required this.manualAdded,
    required this.viewCount,
    required this.lastViewedAt,
  });

  factory ProfileViewer.fromJson(Map<String, dynamic> json) {
    return ProfileViewer(
      viewerId: (json['viewer_id'] ?? '').toString(),
      fullName: (json['full_name'] ?? 'Unknown').toString(),
      profilePicture: (json['profile_picture'] ?? '').toString(),
      isGuest: json['is_guest'] == true,
      manualAdded: json['manual_added'] == true,
      viewCount: (json['view_count'] as num?)?.toInt() ?? 0,
      lastViewedAt: (json['last_viewed_at'] ?? '').toString(),
    );
  }
}
