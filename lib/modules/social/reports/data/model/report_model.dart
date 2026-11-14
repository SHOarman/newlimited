class ReportResponse {
  final List<UserReport> reports;
  final int totalCount;

  ReportResponse({required this.reports, required this.totalCount});

  factory ReportResponse.fromJson(Map<String, dynamic> json) {
    return ReportResponse(
      reports: json['data'] == null 
        ? [] 
        : (json['data'] as List).map((i) => UserReport.fromJson(i)).toList(),
      totalCount: json['total_count'] ?? 0,
    );
  }
}

class UserReport {
  final String id;
  final String reason;
  final String description;
  final String status; // pending, resolved, etc.
  final DateTime createdAt;
  final ReportedUser? user; // The user who was reported

  UserReport({
    required this.id,
    required this.reason,
    required this.description,
    required this.status,
    required this.createdAt,
    this.user,
  });

  factory UserReport.fromJson(Map<String, dynamic> json) {
    return UserReport(
      id: json['id'] ?? '',
      reason: json['reason'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'pending',
      createdAt: DateTime.parse(json['created_at']),
      user: json['user'] != null ? ReportedUser.fromJson(json['user']) : null,
    );
  }
}

class ReportedUser {
  final String id;
  final String fullName;
  final String profilePicture;

  ReportedUser({required this.id, required this.fullName, required this.profilePicture});

  factory ReportedUser.fromJson(Map<String, dynamic> json) {
    return ReportedUser(
      id: json['id'] ?? '',
      fullName: json['full_name'] ?? 'Unknown User',
      profilePicture: json['profile_picture'] ?? '',
    );
  }
}