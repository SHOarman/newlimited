class ReportResponse {
  final List<UserReport> reports;
  final int totalCount;

  ReportResponse({required this.reports, required this.totalCount});

  factory ReportResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return ReportResponse(
      reports: raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(UserReport.fromJson)
              .toList()
          : const [],
      totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class UserReport {
  final String id;
  final String reportedProfileId;
  final String reporterId;
  final String reason;
  final String description;
  final String status; // pending, resolved, rejected, etc.
  final List<dynamic> evidence;
  final DateTime createdAt;
  final ReportedUser? user; // The user who was reported

  UserReport({
    required this.id,
    this.reportedProfileId = '',
    this.reporterId = '',
    required this.reason,
    required this.description,
    required this.status,
    this.evidence = const [],
    required this.createdAt,
    this.user,
  });

  factory UserReport.fromJson(Map<String, dynamic> json) {
    return UserReport(
      id: (json['id'] ?? '').toString(),
      reportedProfileId: (json['reported_profile_id'] ?? '').toString(),
      reporterId: (json['reporter_id'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      evidence: json['evidence'] is List ? List<dynamic>.from(json['evidence']) : const [],
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
              DateTime.now(),
      user: json['user'] is Map<String, dynamic>
          ? ReportedUser.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ReportedUser {
  final String id;
  final String fullName;
  final String username;
  final String profilePicture;
  final String coverPhoto;
  final bool isVerified;

  ReportedUser({
    required this.id,
    required this.fullName,
    this.username = '',
    required this.profilePicture,
    this.coverPhoto = '',
    this.isVerified = false,
  });

  factory ReportedUser.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ?? '').toString().trim();
    final cleanId =
        rawId == '00000000-0000-0000-0000-000000000000' ? '' : rawId;
    return ReportedUser(
      id: cleanId,
      fullName: (json['full_name'] ?? '').toString().trim(),
      username: (json['username'] ?? '').toString().trim(),
      profilePicture: (json['profile_picture'] ?? '').toString().trim(),
      coverPhoto: (json['cover_photo'] ?? '').toString().trim(),
      isVerified: json['is_verified'] == true,
    );
  }
}