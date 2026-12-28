import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

typedef _AdminUserItem = ({
  String id,
  String fullName,
  String username,
  String email,
  String role,
  String profilePicture,
  int? followerCount,
  bool isVerified,
  bool isActive,
  bool isSuspended,
  bool isSystemUser,
  String suspendedReason,
  String suspendedUntilFormatted,
});

class SuperAdminState {
  static final ValueNotifier<String> activeSection = ValueNotifier<String>('Review Reports');
}

class SupperAdminPage extends StatefulWidget {
  const SupperAdminPage({super.key});

  @override
  State<SupperAdminPage> createState() => _SupperAdminPageState();
}

class _SupperAdminPageState extends State<SupperAdminPage> {
  final Color primaryColor = const Color(0xfff50083);
  final Color purpleColor = const Color(0xff7C3AED);

  String get _activeSection => SuperAdminState.activeSection.value;

  // Selected report for side panel
  Map<String, dynamic>? _selectedReviewReport;
  bool _isLoadingReportDetails = false;

  // Search & filter
  String _searchQuery = "";
  String _selectedStatusFilter = "All Status";
  String _verificationFilter = 'pending'; // pending | approved | rejected | all
  String? _processingVerificationId;

  // Data lists - REAL DATA ONLY
  bool _isLoading = false;
  String? _errorMessage;
  int? _errorStatusCode;
  List<dynamic> _reviewReports = [];
  List<dynamic> _userReports = [];
  String _userReportFilter = 'all'; // all | pending | reviewed | action_taken | rejected
  List<dynamic> _verificationRequests = [];
  final Map<String, ProfileModel> _verificationProfiles = {};
  final Map<String, ProfileModel> _userReportProfiles = {};
  List<dynamic> _adminUsers = [];
  final Map<String, int> _userFollowerCountOverrides = {};
  String _userStatusFilter = 'all'; // all | active | suspended | verified
  String _userSearchQuery = '';
  final TextEditingController _userSearchCtrl = TextEditingController();
  List<dynamic> _products = [];
  String? _adminAccessToken;

  @override
  void initState() {
    super.initState();
    SuperAdminState.activeSection.addListener(_onSectionChanged);
    _adminAccessToken = getIt<AuthLocalDataSource>().cachedToken;
    if (_adminAccessToken != null && _adminAccessToken!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSectionData());
    }
  }

  @override
  void dispose() {
    SuperAdminState.activeSection.removeListener(_onSectionChanged);
    _userSearchCtrl.dispose();
    super.dispose();
  }

  void _onSectionChanged() {
    if (mounted && _adminAccessToken != null) {
      setState(() {
        _selectedReviewReport = null;
        _errorMessage = null;
        _errorStatusCode = null;
      });
      _loadSectionData();
    }
  }

  Future<String?> _getToken() async {
    return _adminAccessToken;
  }

  Future<void> _loadSectionData() async {
    final token = await _getToken();
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _errorStatusCode = null;
    });

    try {
      final section = _activeSection;
      final api = getIt<ApiClient>();

      if (token == null || token.isEmpty) {
        _errorMessage = "No auth token found. Please sign in.";
        _clearData();
        return;
      }

      if (section == 'Review Reports') {
        final res = await api.adminGetAllReviewReports(token);
        _reviewReports = _extractList(res);
        await _loadReviewReportProfiles(token, _reviewReports);
      } else if (section == 'User Reports') {
        final res = await api.adminGetReports(token);
        _userReports = _extractList(res);
        await _loadUserReportProfiles(token, _userReports);
      } else if (section == 'Profile Verification') {
        final res = await api.adminGetAllProfileVerificationRequests(token);
        _verificationRequests = _extractList(res);
        await _loadVerificationProfiles(token, _verificationRequests);
      } else if (section == 'User Management') {
        final res = await api.adminGetUsers(accessToken: token, limit: 100);
        _adminUsers = _extractList(res);
      } else if (section == 'Products') {
        final res = await api.adminGetProductsByStatus(accessToken: token, status: 'rejected');
        _products = _extractList(res);
      } else if (section == 'Overview') {
        // Load summary from APIs
        try {
          final r1 = await api.adminGetAllReviewReports(token);
          _reviewReports = _extractList(r1);
        } catch (_) {}
        try {
          final r2 = await api.adminGetReports(token);
          _userReports = _extractList(r2);
        } catch (_) {}
        try {
          final r3 = await api.adminGetAllProfileVerificationRequests(token);
          _verificationRequests = _extractList(r3);
          await _loadVerificationProfiles(token, _verificationRequests);
        } catch (_) {}
        try {
          final r4 = await api.adminGetProductsByStatus(accessToken: token, status: 'rejected');
          _products = _extractList(r4);
        } catch (_) {}
        try {
          final r5 = await api.adminGetUsers(accessToken: token, limit: 100);
          _adminUsers = _extractList(r5);
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString();
        if (e is ApiException) {
          _errorStatusCode = e.statusCode;
          try {
            final decoded = jsonDecode(e.message);
            if (decoded is Map && decoded['message'] != null) {
              msg = decoded['message'].toString();
            } else if (decoded is Map && decoded['error'] != null) {
              msg = decoded['error'].toString();
            }
          } catch (_) {
            msg = e.message;
          }
        }
        _errorMessage = msg;
        _clearData();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearData() {
    _reviewReports = [];
    _userReports = [];
    _verificationRequests = [];
    _adminUsers = [];
    _products = [];
    _verificationProfiles.clear();
    _userReportProfiles.clear();
  }

  Future<void> _loadUserReportProfiles(
    String token,
    List<dynamic> reports,
  ) async {
    final api = getIt<ApiClient>();
    final idsToFetch = <String>{};
    for (final raw in reports) {
      if (raw is! Map) continue;
      final embeddedTarget =
          raw['user'] ?? raw['ReportedProfile'] ?? raw['reported_profile'];
      final embeddedReporter = raw['reporter'] ?? raw['Reporter'];
      final hasEmbeddedTarget = embeddedTarget is Map &&
          (embeddedTarget['full_name'] ?? embeddedTarget['username'] ?? '')
              .toString()
              .trim()
              .isNotEmpty;
      final hasEmbeddedReporter = embeddedReporter is Map &&
          (embeddedReporter['full_name'] ?? embeddedReporter['username'] ?? '')
              .toString()
              .trim()
              .isNotEmpty;

      final reportedId = (raw['ReportedProfileID'] ??
              raw['reported_profile_id'] ??
              raw['reported_user'] ??
              '')
          .toString()
          .trim();
      final reporterId =
          (raw['ReporterID'] ?? raw['reporter_id'] ?? raw['user_id'] ?? '')
              .toString()
              .trim();
      if (!hasEmbeddedTarget &&
          reportedId.isNotEmpty &&
          reportedId != '00000000-0000-0000-0000-000000000000' &&
          !_userReportProfiles.containsKey(reportedId)) {
        idsToFetch.add(reportedId);
      }
      if (!hasEmbeddedReporter &&
          reporterId.isNotEmpty &&
          reporterId != '00000000-0000-0000-0000-000000000000' &&
          !_userReportProfiles.containsKey(reporterId)) {
        idsToFetch.add(reporterId);
      }
    }

    if (idsToFetch.isEmpty) return;

    await Future.wait(
      idsToFetch.map((uid) async {
        try {
          final profile = await api.getProfileDataById(token, uid);
          if (profile != null) {
            _userReportProfiles[uid] = profile;
          }
        } catch (_) {}
      }),
    );
  }

  List<String> _extractEvidenceUrls(Map<String, dynamic> report) {
    final raw = report['Evidence'] ?? report['evidence'];
    if (raw is! List) return const [];
    final urls = <String>[];
    for (final item in raw) {
      String url = '';
      if (item is Map) {
        url = (item['FileURL'] ??
                item['file_url'] ??
                item['url'] ??
                item['URL'] ??
                '')
            .toString()
            .trim();
      } else if (item != null) {
        url = item.toString().trim();
      }
      if (url.isNotEmpty && url.toLowerCase() != 'null') {
        urls.add(url);
      }
    }
    return urls;
  }

  ({
    String id,
    String fullName,
    String username,
    String avatarUrl,
    bool isVerified,
  }) _resolveAdminReportUser(
    Map<String, dynamic> report, {
    required bool isReporter,
  }) {
    final rawMap = isReporter
        ? (report['Reporter'] ?? report['reporter'])
        : (report['user'] ??
            report['ReportedProfile'] ??
            report['reported_profile']);
    final userMap =
        rawMap is Map ? Map<String, dynamic>.from(rawMap) : null;

    final rawId = (userMap?['id'] ??
            userMap?['ID'] ??
            (isReporter
                ? (report['ReporterID'] ??
                    report['reporter_id'] ??
                    report['user_id'])
                : (report['ReportedProfileID'] ??
                    report['reported_profile_id'] ??
                    report['reported_user'])) ??
            '')
        .toString()
        .trim();
    final cleanId =
        rawId == '00000000-0000-0000-0000-000000000000' ? '' : rawId;

    final cachedProfile =
        cleanId.isNotEmpty ? _userReportProfiles[cleanId] : null;

    final name = (userMap?['full_name'] ??
            userMap?['FullName'] ??
            cachedProfile?.fullName ??
            '')
        .toString()
        .trim();
    final username = (userMap?['username'] ??
            userMap?['Username'] ??
            cachedProfile?.username ??
            '')
        .toString()
        .trim();
    final avatar = (userMap?['profile_picture'] ??
            userMap?['ProfilePicture'] ??
            cachedProfile?.profilePicture ??
            '')
        .toString()
        .trim();
    final isVerified = userMap?['is_verified'] == true ||
        userMap?['IsVerified'] == true ||
        (cachedProfile?.isVerified == true);

    return (
      id: cleanId,
      fullName: name,
      username: username,
      avatarUrl: avatar,
      isVerified: isVerified,
    );
  }

  void _showFullScreenEvidenceImage(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(24),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900, maxHeight: 700),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 320,
                    height: 240,
                    child: Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadVerificationProfiles(String token, List<dynamic> requests) async {
    _verificationProfiles.clear();
    final profileIds = <String>{};
    for (final request in requests.whereType<Map>()) {
      final profileId = _verificationUserId(request);
      if (profileId.isNotEmpty) profileIds.add(profileId);
    }
    await Future.wait(profileIds.map((profileId) async {
      try {
        final profile = await getIt<ApiClient>().getProfileDataById(token, profileId);
        if (profile != null) _verificationProfiles[profileId] = profile;
      } catch (_) {
        // Use user details embedded in the verification request if lookup fails.
      }
    }));
  }

  List<dynamic> _extractList(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      if (res['data'] is List) return res['data'];
      if (res['users'] is List) return res['users'];
      if (res['data'] is Map && res['data']['users'] is List) {
        return res['data']['users'];
      }
      if (res['reports'] is List) return res['reports'];
      if (res['requests'] is List) return res['requests'];
      if (res['products'] is List) return res['products'];
    }
    return [];
  }

  String _verificationUserId(Map request) {
    final nestedUser = request['user'] is Map ? request['user'] as Map : null;
    final nestedProfile = request['profile'] is Map ? request['profile'] as Map : null;
    return (request['user_id'] ?? request['userId'] ?? request['profile_id'] ??
        request['profileId'] ?? request['requested_user_id'] ?? nestedUser?['id'] ??
        nestedProfile?['id'] ?? request['id'] ?? '').toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_adminAccessToken == null || _adminAccessToken!.isEmpty) {
      return _buildAdminAccessRequired();
    }
    return ValueListenableBuilder<String>(
      valueListenable: SuperAdminState.activeSection,
      builder: (context, section, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF9FAFB),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Breadcrumb
                _buildBreadcrumb(section),
                const SizedBox(height: 10),

                // 2. Title & Subtitle
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getSectionSubtitle(section),
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.grey),
                      tooltip: "Reload from server",
                      onPressed: _loadSectionData,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Error Card if API returned error (e.g. 403)
                if (_errorMessage != null) ...[
                  _buildErrorBanner(),
                  const SizedBox(height: 18),
                ],

                // Section Specific Main Content
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 50.0),
                    child: Center(child: CircularProgressIndicator(color: Color(0xfff50083))),
                  )
                else
                  _buildSectionBody(section),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdminAccessRequired() {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Icon(Icons.admin_panel_settings_outlined, size: 48, color: Color(0xff2563EB)),
                const SizedBox(height: 12),
                const Text('Admin access required', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Sign in with an account that has an admin role to view this dashboard.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    final is403 = _errorStatusCode == 403;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Backend API Response (${_errorStatusCode ?? 'Error'}): ${_errorMessage ?? 'Unknown error'}",
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  is403
                      ? "The server rejected this request because your JWT role is 'USER'. To view and edit live admin data, update your role in the database to 'admin'."
                      : "Could not fetch live records from the server endpoint.",
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _loadSectionData,
            child: const Text("Retry", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb(String section) {
    return Row(
      children: [
        InkWell(
          onTap: () => SuperAdminState.activeSection.value = 'Overview',
          child: Text(
            "Super Admin",
            style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w500),
          ),
        ),
        Text("  /  ", style: TextStyle(fontSize: 13, color: Colors.grey[400])),
        Text(
          section,
          style: const TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  String _getSectionSubtitle(String section) {
    switch (section) {
      case 'Overview':
        return "Live system metrics and administrative overview";
      case 'Review Reports':
        return "Review and manage reports submitted on reviews";
      case 'Profile Verification':
        return "Review pending profile verification requests";
      case 'User Reports':
        return "Review and manage user complaints";
      case 'User Management':
        return "Manage live user suspensions, credentials, followers and profile views";
      case 'Products':
        return "Review products that need administrative attention";
      case 'Roles':
        return "Create and manage system permission roles";
      default:
        return "Manage administrative operations";
    }
  }

  Widget _buildSectionBody(String section) {
    switch (section) {
      case 'Review Reports':
        return _buildReviewReportsSection();
      case 'Profile Verification':
        return _buildProfileVerificationSection();
      case 'User Reports':
        return _buildUserReportsSection();
      case 'User Management':
        return _buildUserManagementSection();
      case 'Products':
        return _buildProductsSection();
      case 'Roles':
        return _buildRolesSection();
      case 'Overview':
      default:
        return _buildOverviewSection();
    }
  }

  // =========================================================================
  // 1. REVIEW REPORTS SECTION (NO OVERFLOW, REAL DATA ONLY)
  // =========================================================================
  String _extractReportUserName(dynamic rawUser, {String fallback = 'User'}) {
    if (rawUser is Map) {
      final fullName = (rawUser['full_name'] ?? rawUser['name'] ?? '').toString().trim();
      final username = (rawUser['username'] ?? '').toString().trim();
      if (fullName.isNotEmpty && username.isNotEmpty) {
        return '$fullName (@$username)';
      }
      if (fullName.isNotEmpty) return fullName;
      if (username.isNotEmpty) return '@$username';
    } else if (rawUser != null) {
      final s = rawUser.toString().trim();
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return fallback;
  }

  String _formatActionTakenLabel(dynamic rawAction) {
    final s = (rawAction ?? '').toString().trim().toUpperCase();
    switch (s) {
      case 'REMOVE_REVIEW':
        return 'Review Removed';
      case 'REJECT_REPORT':
        return 'Report Rejected';
      case 'WARN_AUTHOR':
        return 'Author Warned';
      case 'NO_ACTION':
        return 'No Action Needed';
      default:
        return s;
    }
  }

  String _formatShortTimestamp(dynamic raw) {
    if (raw == null) return '';
    final str = raw.toString().trim();
    if (str.isEmpty ||
        str.toLowerCase() == 'null' ||
        str.startsWith('0001-01-01')) {
      return '';
    }
    final parsed = DateTime.tryParse(str.replaceFirst(' ', 'T'))?.toLocal();
    if (parsed == null) return str;
    final y = parsed.year.toString().padLeft(4, '0');
    final m = parsed.month.toString().padLeft(2, '0');
    final d = parsed.day.toString().padLeft(2, '0');
    final hh = parsed.hour.toString().padLeft(2, '0');
    final mm = parsed.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _cleanAdminUuid(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty ||
        s == '00000000-0000-0000-0000-000000000000' ||
        s.toLowerCase() == 'null') {
      return '';
    }
    return s;
  }

  ({
    String id,
    String fullName,
    String username,
    String avatarUrl,
    bool isVerified,
  }) _resolveReviewParty(dynamic rawUser, {dynamic fallbackId}) {
    final userMap =
        rawUser is Map ? Map<String, dynamic>.from(rawUser) : null;
    final id = _cleanAdminUuid(
      userMap?['id'] ??
          userMap?['ID'] ??
          userMap?['user_id'] ??
          fallbackId ??
          (rawUser is String ? rawUser : null),
    );
    final cached = id.isNotEmpty ? _userReportProfiles[id] : null;

    String pick(List<dynamic> candidates) {
      for (final c in candidates) {
        final v = (c ?? '').toString().trim();
        if (v.isNotEmpty && v.toLowerCase() != 'null') return v;
      }
      return '';
    }

    final fullName = pick([
      userMap?['full_name'],
      userMap?['FullName'],
      userMap?['name'],
      cached?.fullName,
    ]);
    final username = pick([
      userMap?['username'],
      userMap?['Username'],
      userMap?['handle'],
      cached?.username,
    ]);
    final avatarUrl = pick([
      userMap?['profile_picture'],
      userMap?['ProfilePicture'],
      userMap?['avatar_url'],
      userMap?['avatar'],
      cached?.profilePicture,
    ]);
    final isVerified = userMap?['is_verified'] == true ||
        userMap?['IsVerified'] == true ||
        (cached?.isVerified == true);

    return (
      id: id,
      fullName: fullName.isNotEmpty
          ? fullName
          : (username.isNotEmpty ? username : ''),
      username: username,
      avatarUrl: avatarUrl,
      isVerified: isVerified,
    );
  }

  Future<void> _loadReviewReportProfiles(
    String token,
    List<dynamic> reports,
  ) async {
    final api = getIt<ApiClient>();

    // 1. Enrich items missing embedded review/author/entity details via details API
    final enrichFutures = <Future<void>>[];
    for (int i = 0; i < reports.length && i < 25; i++) {
      final raw = reports[i];
      if (raw is! Map) continue;
      final item = Map<String, dynamic>.from(raw);
      final reportId =
          _cleanAdminUuid(item['id'] ?? item['ID'] ?? item['_id']);
      final reviewMap = item['review'] is Map ? item['review'] as Map : null;
      final hasReviewDetails = reviewMap != null &&
          ((reviewMap['comment'] ??
                      reviewMap['review_text'] ??
                      reviewMap['text'] ??
                      '')
                  .toString()
                  .trim()
                  .isNotEmpty ||
              reviewMap['author'] is Map ||
              reviewMap['user'] is Map);
      if (reportId.isNotEmpty && !hasReviewDetails) {
        final idx = i;
        enrichFutures.add(() async {
          try {
            final res = await api.adminGetReviewReportDetails(
              accessToken: token,
              reportId: reportId,
            );
            final detailMap = (res is Map && res['data'] is Map)
                ? Map<String, dynamic>.from(res['data'] as Map)
                : (res is Map ? Map<String, dynamic>.from(res) : null);
            if (detailMap != null && detailMap.isNotEmpty) {
              reports[idx] = {...item, ...detailMap};
            }
          } catch (_) {}
        }());
      }
    }
    if (enrichFutures.isNotEmpty) {
      await Future.wait(enrichFutures);
    }

    // 2. Collect all user IDs needing real profile_picture / full_name / is_verified
    final idsToFetch = <String>{};
    void queueIfNeeded(dynamic rawUser, {dynamic fallbackId}) {
      final userMap = rawUser is Map ? rawUser : null;
      final uid = _cleanAdminUuid(
        userMap?['id'] ?? userMap?['ID'] ?? userMap?['user_id'] ?? fallbackId,
      );
      if (uid.isEmpty || _userReportProfiles.containsKey(uid)) return;
      final hasAvatar = (userMap?['profile_picture'] ??
              userMap?['ProfilePicture'] ??
              userMap?['avatar_url'] ??
              userMap?['avatar'] ??
              '')
          .toString()
          .trim()
          .isNotEmpty;
      final hasName = (userMap?['full_name'] ??
              userMap?['FullName'] ??
              userMap?['username'] ??
              '')
          .toString()
          .trim()
          .isNotEmpty;
      if (!hasAvatar || !hasName) {
        idsToFetch.add(uid);
      }
    }

    for (final raw in reports) {
      if (raw is! Map) continue;
      queueIfNeeded(
        raw['reported_by'],
        fallbackId: raw['reported_by_id'] ?? raw['reporter_id'],
      );
      queueIfNeeded(
        raw['resolved_by'],
        fallbackId: raw['resolved_by_id'],
      );
      final reviewMap = raw['review'] is Map
          ? raw['review'] as Map
          : (raw['Review'] is Map ? raw['Review'] as Map : null);
      if (reviewMap != null) {
        queueIfNeeded(
          reviewMap['author'] ?? reviewMap['user'] ?? reviewMap['Author'],
          fallbackId: reviewMap['author_id'] ??
              reviewMap['user_id'] ??
              reviewMap['AuthorID'],
        );
        queueIfNeeded(
          reviewMap['entity'] ?? reviewMap['Entity'] ?? reviewMap['profile'],
          fallbackId: reviewMap['entity_id'] ??
              reviewMap['EntityID'] ??
              reviewMap['profile_id'],
        );
      }
    }

    if (idsToFetch.isEmpty) return;

    await Future.wait(
      idsToFetch.map((uid) async {
        try {
          final profile = await api.getProfileDataById(token, uid);
          if (profile != null) {
            _userReportProfiles[uid] = profile;
          }
        } catch (_) {}
      }),
    );
  }

  Future<void> _selectReviewReport(Map<String, dynamic> item) async {
    final id = (item['id'] ?? item['ID'] ?? item['_id'] ?? '').toString();
    setState(() {
      _selectedReviewReport = Map<String, dynamic>.from(item);
      _isLoadingReportDetails = id.isNotEmpty;
    });
    if (id.isEmpty) return;

    final token = await _getToken();
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _isLoadingReportDetails = false);
      return;
    }
    try {
      final res = await getIt<ApiClient>().adminGetReviewReportDetails(
        accessToken: token,
        reportId: id,
      );
      if (!mounted) return;
      final detailMap = (res is Map && res['data'] is Map)
          ? Map<String, dynamic>.from(res['data'] as Map)
          : (res is Map ? Map<String, dynamic>.from(res) : null);
      if (detailMap != null && detailMap.isNotEmpty) {
        final merged = <String, dynamic>{...item, ...detailMap};
        await _loadReviewReportProfiles(token, [merged]);
        if (!mounted) return;
        setState(() {
          _selectedReviewReport = merged;
          _isLoadingReportDetails = false;
        });
      } else {
        setState(() => _isLoadingReportDetails = false);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingReportDetails = false);
      if (e.statusCode == 404) {
        Fluttertoast.showToast(msg: 'Review report not found');
        setState(() => _selectedReviewReport = null);
        _loadSectionData();
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingReportDetails = false);
    }
  }

  Widget _buildReviewPartyChip({
    required String roleLabel,
    required Color roleBg,
    required Color roleColor,
    required ({
      String id,
      String fullName,
      String username,
      String avatarUrl,
      bool isVerified,
    }) party,
    bool compact = false,
  }) {
    final displayName = party.fullName.isNotEmpty
        ? party.fullName
        : (party.id.isNotEmpty ? 'User (${_shortReportId(party.id)})' : 'Unknown');

    return Material(
      color: const Color(0xFFF9FAFB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: party.id.isEmpty
            ? null
            : () => context.push(AppRoutes.profilePath(party.id)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 7 : 9,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: compact ? 15 : 18,
                backgroundColor: roleBg,
                backgroundImage: party.avatarUrl.isNotEmpty
                    ? NetworkImage(party.avatarUrl)
                    : null,
                child: party.avatarUrl.isEmpty
                    ? Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: compact ? 11 : 13,
                          fontWeight: FontWeight.w800,
                          color: roleColor,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      roleLabel,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: roleColor,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 12.5 : 13.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (party.isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 14),
                        ],
                      ],
                    ),
                    if (party.username.isNotEmpty)
                      Text(
                        '@${party.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewReportsSection() {
    final allItems = _reviewReports
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final pendingCount = allItems
        .where((i) => (i['status'] ?? i['Status'] ?? 'PENDING').toString().toUpperCase() == 'PENDING')
        .length;
    final resolvedCount = allItems
        .where((i) => (i['status'] ?? i['Status'] ?? '').toString().toUpperCase() == 'RESOLVED')
        .length;
    final rejectedCount = allItems
        .where((i) => (i['status'] ?? i['Status'] ?? '').toString().toUpperCase() == 'REJECTED')
        .length;

    final filtered = allItems.where((item) {
      final id = (item['id'] ?? item['ID'] ?? item['_id'] ?? '').toString();
      final reporterParty = _resolveReviewParty(
        item['reported_by'] ?? item['reported_profile'] ?? item['reported_user'],
        fallbackId: item['reported_by_id'] ?? item['reporter_id'],
      );
      final reviewMap = item['review'] is Map
          ? Map<String, dynamic>.from(item['review'] as Map)
          : null;
      final authorParty = reviewMap != null
          ? _resolveReviewParty(
              reviewMap['author'] ?? reviewMap['user'] ?? reviewMap['Author'],
              fallbackId: reviewMap['author_id'] ?? reviewMap['user_id'],
            )
          : null;
      final entityParty = reviewMap != null
          ? _resolveReviewParty(
              reviewMap['entity'] ?? reviewMap['Entity'] ?? reviewMap['profile'],
              fallbackId: reviewMap['entity_id'] ?? reviewMap['profile_id'],
            )
          : null;
      final reason = (item['reason'] ?? item['Reason'] ?? item['description'] ?? '').toString();
      final reviewText = (reviewMap?['comment'] ?? reviewMap?['review_text'] ?? reviewMap?['text'] ?? '').toString();
      final actionTaken = (item['action_taken'] ?? '').toString();
      final notes = (item['notes'] ?? '').toString();
      final text =
          "$id ${reporterParty.fullName} ${reporterParty.username} ${authorParty?.fullName ?? ''} ${entityParty?.fullName ?? ''} $reason $reviewText $actionTaken $notes"
              .toLowerCase();
      final matchQuery = _searchQuery.isEmpty || text.contains(_searchQuery.toLowerCase());
      final status = (item['status'] ?? item['Status'] ?? 'PENDING').toString();
      final matchStatus = _selectedStatusFilter == "All Status" ||
          status.toLowerCase() == _selectedStatusFilter.toLowerCase();
      return matchQuery && matchStatus;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool showSidePanel =
            _selectedReviewReport != null && constraints.maxWidth >= 960;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Reports List (Responsive Cards — Zero Overflow!)
            Expanded(
              flex: showSidePanel ? 7 : 12,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header + Count
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Review Moderation Queue",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          Text(
                            "${filtered.length} of ${allItems.length} reports",
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Search + Filter Chips (Wraps cleanly on any width)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 280,
                            child: TextField(
                              onChanged: (val) =>
                                  setState(() => _searchQuery = val),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                                hintText: "Search reporter, author, reason...",
                                hintStyle: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor: const Color(0xFFF9FAFB),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE5E7EB),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE5E7EB),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ChoiceChip(
                            label: Text("All (${allItems.length})"),
                            selected: _selectedStatusFilter == "All Status",
                            selectedColor: const Color(0xFFFFF0F6),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selectedStatusFilter == "All Status"
                                  ? primaryColor
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _selectedStatusFilter = "All Status",
                            ),
                          ),
                          ChoiceChip(
                            label: Text("Pending ($pendingCount)"),
                            selected: _selectedStatusFilter == "Pending",
                            selectedColor: const Color(0xFFFEF3C7),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selectedStatusFilter == "Pending"
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _selectedStatusFilter = "Pending",
                            ),
                          ),
                          ChoiceChip(
                            label: Text("Resolved ($resolvedCount)"),
                            selected: _selectedStatusFilter == "Resolved",
                            selectedColor: const Color(0xFFDCFCE7),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selectedStatusFilter == "Resolved"
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _selectedStatusFilter = "Resolved",
                            ),
                          ),
                          ChoiceChip(
                            label: Text("Rejected ($rejectedCount)"),
                            selected: _selectedStatusFilter == "Rejected",
                            selectedColor: const Color(0xFFFEE2E2),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selectedStatusFilter == "Rejected"
                                  ? const Color(0xFFB91C1C)
                                  : const Color(0xFF374151),
                            ),
                            onSelected: (_) => setState(
                              () => _selectedStatusFilter = "Rejected",
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1, color: Color(0xFFE5E7EB)),

                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.rate_review_outlined,
                                  size: 38,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _errorMessage != null
                                      ? "No live data available (API returned ${_errorStatusCode ?? 'error'})."
                                      : "No review reports to display.",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(top: 14),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final id = (item['id'] ??
                                    item['ID'] ??
                                    item['_id'] ??
                                    'RPT-$index')
                                .toString();
                            final shortId =
                                id.length > 8 ? '#${id.substring(0, 8)}' : id;
                            final reason = (item['reason'] ??
                                    item['Reason'] ??
                                    item['description'] ??
                                    'N/A')
                                .toString()
                                .trim();
                            final submitted = _formatShortTimestamp(
                              item['created_at'] ??
                                  item['CreatedAt'] ??
                                  item['submitted'],
                            );
                            final status =
                                (item['status'] ?? item['Status'] ?? 'PENDING')
                                    .toString();
                            final isClosed =
                                status.toUpperCase() == 'RESOLVED' ||
                                    status.toUpperCase() == 'REJECTED';
                            final isSelected = (_selectedReviewReport?['id'] ??
                                        _selectedReviewReport?['ID'])
                                    ?.toString() ==
                                id;

                            final reporterParty = _resolveReviewParty(
                              item['reported_by'] ??
                                  item['reported_profile'] ??
                                  item['reported_user'],
                              fallbackId: item['reported_by_id'] ??
                                  item['reporter_id'],
                            );

                            final reviewMap = item['review'] is Map
                                ? Map<String, dynamic>.from(
                                    item['review'] as Map,
                                  )
                                : (item['Review'] is Map
                                    ? Map<String, dynamic>.from(
                                        item['Review'] as Map,
                                      )
                                    : null);
                            final authorParty = reviewMap != null
                                ? _resolveReviewParty(
                                    reviewMap['author'] ??
                                        reviewMap['user'] ??
                                        reviewMap['Author'],
                                    fallbackId: reviewMap['author_id'] ??
                                        reviewMap['user_id'] ??
                                        reviewMap['AuthorID'],
                                  )
                                : null;
                            final entityParty = reviewMap != null
                                ? _resolveReviewParty(
                                    reviewMap['entity'] ??
                                        reviewMap['Entity'] ??
                                        reviewMap['profile'],
                                    fallbackId: reviewMap['entity_id'] ??
                                        reviewMap['EntityID'] ??
                                        reviewMap['profile_id'],
                                  )
                                : null;
                            final reviewText = (reviewMap?['comment'] ??
                                    reviewMap?['review_text'] ??
                                    reviewMap?['text'] ??
                                    reviewMap?['ReviewText'] ??
                                    '')
                                .toString()
                                .trim();
                            final reviewRating = reviewMap?['rating'] ??
                                reviewMap?['Rating'];

                            return Material(
                              color: isSelected
                                  ? const Color(0xFFFFF7FB)
                                  : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: isSelected
                                      ? primaryColor.withValues(alpha: 0.45)
                                      : const Color(0xFFE5E7EB),
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => _selectReviewReport(item),
                                hoverColor: const Color(0xFFFAFAFC),
                                child: Padding(
                                  padding: const EdgeInsets.all(15),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Row 1: ID + Reason badge + Timestamp + Status
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  shortId,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 13,
                                                    color: Color(0xFF111827),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFFFF0F6),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      20,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    reason,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: primaryColor,
                                                    ),
                                                  ),
                                                ),
                                                if (submitted.isNotEmpty)
                                                  Text(
                                                    submitted,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: Color(0xFF6B7280),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          _buildStatusPill(status),
                                        ],
                                      ),
                                      const SizedBox(height: 12),

                                      // Row 2: Clear Who Reported Whose Review & On Which Profile
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 8,
                                        children: [
                                          _buildReviewPartyChip(
                                            roleLabel: 'REPORTED BY',
                                            roleBg: const Color(0xFFF3E8FF),
                                            roleColor: purpleColor,
                                            party: reporterParty,
                                            compact: true,
                                          ),
                                          if (authorParty != null &&
                                              (authorParty.fullName.isNotEmpty ||
                                                  authorParty.id.isNotEmpty))
                                            _buildReviewPartyChip(
                                              roleLabel: 'REVIEW AUTHOR',
                                              roleBg: const Color(0xFFFEE2E2),
                                              roleColor:
                                                  const Color(0xFFDC2626),
                                              party: authorParty,
                                              compact: true,
                                            ),
                                          if (entityParty != null &&
                                              (entityParty.fullName.isNotEmpty ||
                                                  entityParty.id.isNotEmpty))
                                            _buildReviewPartyChip(
                                              roleLabel: 'ON PROFILE',
                                              roleBg: const Color(0xFFEFF6FF),
                                              roleColor:
                                                  const Color(0xFF2563EB),
                                              party: entityParty,
                                              compact: true,
                                            ),
                                        ],
                                      ),

                                      // Row 3: Reported Review Content Preview
                                      if (reviewText.isNotEmpty ||
                                          reviewRating != null) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF9FAFB),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFE5E7EB),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (reviewRating != null) ...[
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFFFFBEB),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      6,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.star_rounded,
                                                        size: 13,
                                                        color: Colors.amber,
                                                      ),
                                                      const SizedBox(width: 2),
                                                      Text(
                                                        '$reviewRating',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              Color(0xFFB45309),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  reviewText.isNotEmpty
                                                      ? '"$reviewText"'
                                                      : 'Rating-only review',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: Color(0xFF374151),
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],

                                      const SizedBox(height: 12),

                                      // Row 4: Action Buttons
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _selectReviewReport(item),
                                            icon: const Icon(
                                              Icons.visibility_outlined,
                                              size: 15,
                                            ),
                                            label: const Text(
                                              "View Details",
                                              style: TextStyle(fontSize: 12),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  const Color(0xFF374151),
                                              side: const BorderSide(
                                                color: Color(0xFFD1D5DB),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 8,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                          ElevatedButton.icon(
                                            onPressed: () =>
                                                _showConfirmActionDialog(item),
                                            icon: const Icon(
                                              Icons.gavel_rounded,
                                              size: 15,
                                            ),
                                            label: Text(
                                              isClosed
                                                  ? "Update Action"
                                                  : "Take Action",
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primaryColor,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 8,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // If narrow screen and report is selected, show details card below
                      if (_selectedReviewReport != null && !showSidePanel) ...[
                        const SizedBox(height: 16),
                        _buildReportDetailsCard(),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Right Detail Side Panel (When wide)
            if (showSidePanel) ...[
              const SizedBox(width: 20),
              Expanded(
                flex: 5,
                child: _buildReportDetailsCard(),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStatusPill(String status) {
    Color bg = const Color(0xFFFEF3C7);
    Color dot = const Color(0xFFD97706);
    final lower = status.toLowerCase();
    if (lower.contains('resolved') || lower.contains('done') || lower.contains('approved')) {
      bg = const Color(0xFFD1FAE5);
      dot = const Color(0xFF059669);
    } else if (lower.contains('review') || lower.contains('progress')) {
      bg = const Color(0xFFEDE9FE);
      dot = purpleColor;
    } else if (lower.contains('reject')) {
      bg = const Color(0xFFFEE2E2);
      dot = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(
            status.toUpperCase(),
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: dot),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildReportDetailsCard() {
    final report = _selectedReviewReport;
    if (report == null) return const SizedBox.shrink();

    final id = (report['id'] ?? report['ID'] ?? report['_id'] ?? '').toString();
    final shortId = id.length > 10 ? '#${id.substring(0, 10)}' : id;
    final status = (report['status'] ?? report['Status'] ?? 'PENDING').toString();
    final isClosed = status.toUpperCase() == 'RESOLVED' || status.toUpperCase() == 'REJECTED';
    final reporterParty = _resolveReviewParty(
      report['reported_by'] ?? report['reported_profile'] ?? report['reported_user'],
      fallbackId: report['reported_by_id'] ?? report['reporter_id'],
    );
    final reason = (report['reason'] ?? report['Reason'] ?? 'N/A').toString();
    final actionTaken = (report['action_taken'] ?? '').toString().trim();
    final notes = (report['notes'] ?? report['Notes'] ?? '').toString().trim();
    final resolvedBy = report['resolved_by'] != null
        ? _extractReportUserName(report['resolved_by'], fallback: '')
        : '';
    final resolvedAt = _formatShortTimestamp(report['resolved_at']);
    final reviewMap = report['review'] is Map
        ? Map<String, dynamic>.from(report['review'] as Map)
        : (report['Review'] is Map
            ? Map<String, dynamic>.from(report['Review'] as Map)
            : null);
    final reviewText = (reviewMap?['comment'] ??
            reviewMap?['review_text'] ??
            reviewMap?['text'] ??
            reviewMap?['ReviewText'] ??
            '')
        .toString()
        .trim();
    final reviewRating = reviewMap?['rating'] ?? reviewMap?['Rating'];
    final authorParty = reviewMap != null
        ? _resolveReviewParty(
            reviewMap['author'] ?? reviewMap['user'] ?? reviewMap['Author'],
            fallbackId: reviewMap['author_id'] ??
                reviewMap['user_id'] ??
                reviewMap['AuthorID'],
          )
        : null;
    final entityParty = reviewMap != null
        ? _resolveReviewParty(
            reviewMap['entity'] ?? reviewMap['Entity'] ?? reviewMap['profile'],
            fallbackId: reviewMap['entity_id'] ??
                reviewMap['EntityID'] ??
                reviewMap['profile_id'],
          )
        : null;

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    "Report Details",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF111827)),
                  ),
                  if (_isLoadingReportDetails) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: primaryColor),
                    ),
                  ],
                ],
              ),
              _buildStatusPill(status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Report ID: $shortId',
            style: TextStyle(fontSize: 11.5, color: Colors.grey[500], fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),

          // Who Reported / Who Wrote Review / On Whose Profile
          SizedBox(
            width: double.infinity,
            child: _buildReviewPartyChip(
              roleLabel: 'REPORTED BY (REPORTER)',
              roleBg: const Color(0xFFF3E8FF),
              roleColor: purpleColor,
              party: reporterParty,
            ),
          ),
          if (authorParty != null &&
              (authorParty.fullName.isNotEmpty || authorParty.id.isNotEmpty)) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _buildReviewPartyChip(
                roleLabel: 'REVIEW AUTHOR (ACCUSED)',
                roleBg: const Color(0xFFFEE2E2),
                roleColor: const Color(0xFFDC2626),
                party: authorParty,
              ),
            ),
          ],
          if (entityParty != null &&
              (entityParty.fullName.isNotEmpty || entityParty.id.isNotEmpty)) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _buildReviewPartyChip(
                roleLabel: 'TARGET PROFILE (REVIEWED USER)',
                roleBg: const Color(0xFFEFF6FF),
                roleColor: const Color(0xFF2563EB),
                party: entityParty,
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Reason
          _buildDetailInfoRow(
            icon: Icons.warning_amber_rounded,
            iconColor: Colors.redAccent,
            label: "Report Reason",
            value: reason,
          ),

          if (reviewText.isNotEmpty || reviewRating != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        authorParty != null && authorParty.fullName.isNotEmpty
                            ? 'Review by ${authorParty.fullName}'
                            : 'Reported Review',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey[700]),
                      ),
                      if (reviewRating != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                            const SizedBox(width: 2),
                            Text('$reviewRating', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          ],
                        ),
                    ],
                  ),
                  if (reviewText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(reviewText, style: TextStyle(fontSize: 12.5, color: Colors.grey[800], height: 1.4)),
                  ],
                ],
              ),
            ),
          ],

          if (isClosed || actionTaken.isNotEmpty || notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: status.toUpperCase() == 'REJECTED'
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (status.toUpperCase() == 'REJECTED'
                          ? Colors.red
                          : const Color(0xFF16A34A))
                      .withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resolution Details',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
                  ),
                  if (actionTaken.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Action: ${_formatActionTakenLabel(actionTaken)} ($actionTaken)',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Notes: $notes',
                      style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                    ),
                  ],
                  if (resolvedBy.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Resolved by: $resolvedBy',
                      style: TextStyle(fontSize: 11.5, color: Colors.grey[700]),
                    ),
                  ],
                  if (resolvedAt.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Resolved at: $resolvedAt',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _showConfirmActionDialog(report),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purpleColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(
                    isClosed ? "Update Action" : "Take Action",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => setState(() => _selectedReviewReport = null),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Close", style: TextStyle(color: Colors.black87, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailInfoRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
            ],
          ),
        ),
      ],
    );
  }

  void _showConfirmActionDialog(Map<String, dynamic> report) {
    final id = (report['id'] ?? report['ID'] ?? report['_id'] ?? '').toString();
    final notesController = TextEditingController(
      text: (report['notes'] ?? '').toString().trim(),
    );
    String selectedAction = 'REMOVE_REVIEW';
    final existingAction = (report['action_taken'] ?? '').toString().trim().toUpperCase();
    const actionOptions = <({String value, String title, String subtitle, IconData icon, Color color})>[
      (
        value: 'REMOVE_REVIEW',
        title: 'Remove Review',
        subtitle: 'Deletes the reported review and marks report Resolved',
        icon: Icons.delete_outline_rounded,
        color: Color(0xFFDC2626),
      ),
      (
        value: 'WARN_AUTHOR',
        title: 'Warn Author',
        subtitle: 'Keeps review, logs warning and marks report Resolved',
        icon: Icons.warning_amber_rounded,
        color: Color(0xFFD97706),
      ),
      (
        value: 'NO_ACTION',
        title: 'No Action',
        subtitle: 'Closes report with no penalty (status: Resolved)',
        icon: Icons.check_circle_outline_rounded,
        color: Color(0xFF2563EB),
      ),
      (
        value: 'REJECT_REPORT',
        title: 'Reject Report',
        subtitle: 'Dismisses invalid report (status: Rejected)',
        icon: Icons.cancel_outlined,
        color: Color(0xFF7C3AED),
      ),
    ];
    if (actionOptions.any((a) => a.value == existingAction)) {
      selectedAction = existingAction;
    }
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Take Action on Review Report",
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Choose an action and provide admin notes (required).",
                        style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 14),
                      ...actionOptions.map((opt) {
                        final isSelected = selectedAction == opt.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: isSelected
                                ? opt.color.withValues(alpha: 0.08)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: isSubmitting
                                  ? null
                                  : () => setDialogState(() => selectedAction = opt.value),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected ? opt.color : const Color(0xFFE5E7EB),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(opt.icon, size: 20, color: opt.color),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opt.title,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: isSelected ? opt.color : const Color(0xFF111827),
                                            ),
                                          ),
                                          Text(
                                            opt.subtitle,
                                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      size: 18,
                                      color: isSelected ? opt.color : Colors.grey[400],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      const Text(
                        'Admin Notes *',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: notesController,
                        enabled: !isSubmitting,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Explain why this action was taken...',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: purpleColor, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            child: const Text("Cancel", style: TextStyle(color: Colors.black87)),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    final trimmedNotes = notesController.text.trim();
                                    if (trimmedNotes.isEmpty) {
                                      Fluttertoast.showToast(msg: 'Admin notes are required');
                                      return;
                                    }
                                    final token = await _getToken();
                                    if (token == null) return;
                                    setDialogState(() => isSubmitting = true);
                                    try {
                                      final res = await getIt<ApiClient>()
                                          .adminTakeActionOnReviewReport(
                                            accessToken: token,
                                            reportId: id,
                                            data: {
                                              'action_taken': selectedAction,
                                              'notes': trimmedNotes,
                                            },
                                          );
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      Fluttertoast.showToast(
                                        msg: 'Action saved (${_formatActionTakenLabel(selectedAction)})',
                                      );
                                      final updatedMap = (res is Map && res['data'] is Map)
                                          ? Map<String, dynamic>.from(res['data'] as Map)
                                          : null;
                                      if (mounted && updatedMap != null) {
                                        setState(() {
                                          _selectedReviewReport = {
                                            ...report,
                                            ...updatedMap,
                                          };
                                        });
                                      }
                                      await _loadSectionData();
                                    } on ApiException catch (e) {
                                      if (ctx.mounted) {
                                        setDialogState(() => isSubmitting = false);
                                      }
                                      if (e.statusCode == 404) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        Fluttertoast.showToast(msg: 'Review report not found');
                                        if (mounted) {
                                          setState(() => _selectedReviewReport = null);
                                        }
                                        _loadSectionData();
                                      } else {
                                        Fluttertoast.showToast(msg: e.message);
                                      }
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        setDialogState(() => isSubmitting = false);
                                      }
                                      Fluttertoast.showToast(msg: 'Failed: $e');
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: purpleColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text("Submit Action"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) => notesController.dispose());
  }

  // =========================================================================
  // 2. PROFILE VERIFICATION SECTION (REAL DATA)
  // =========================================================================
  String _normalizeVerificationStatus(dynamic raw) {
    final s = (raw ?? 'pending').toString().trim().toLowerCase();
    if (s == 'approved' || s == 'verified') return 'approved';
    if (s == 'rejected') return 'rejected';
    return 'pending';
  }

  String _formatDocTypeLabel(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase();
    switch (s) {
      case 'driver_license':
        return 'Driver License';
      case 'passport':
        return 'Passport';
      case 'photo_id':
        return 'Photo ID';
      case 'national_id':
        return 'National ID';
      default:
        return s.isEmpty
            ? ''
            : s
                .split('_')
                .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
                .join(' ');
    }
  }

  Widget _buildProfileVerificationSection() {
    final allItems = _verificationRequests
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final pendingCount = allItems
        .where((r) => _normalizeVerificationStatus(r['status']) == 'pending')
        .length;
    final approvedCount = allItems
        .where((r) => _normalizeVerificationStatus(r['status']) == 'approved')
        .length;
    final rejectedCount = allItems
        .where((r) => _normalizeVerificationStatus(r['status']) == 'rejected')
        .length;

    final filteredItems = _verificationFilter == 'all'
        ? allItems
        : allItems
            .where(
              (r) =>
                  _normalizeVerificationStatus(r['status']) ==
                  _verificationFilter,
            )
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Filter Tabs Bar
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildVerificationFilterChip(
                      keyValue: 'pending',
                      label: 'Pending',
                      count: pendingCount,
                      activeColor: const Color(0xFFD97706),
                      activeBg: const Color(0xFFFFFBEB),
                    ),
                    _buildVerificationFilterChip(
                      keyValue: 'approved',
                      label: 'Approved',
                      count: approvedCount,
                      activeColor: const Color(0xFF16A34A),
                      activeBg: const Color(0xFFF0FDF4),
                    ),
                    _buildVerificationFilterChip(
                      keyValue: 'rejected',
                      label: 'Rejected',
                      count: rejectedCount,
                      activeColor: const Color(0xFFDC2626),
                      activeBg: const Color(0xFFFEF2F2),
                    ),
                    _buildVerificationFilterChip(
                      keyValue: 'all',
                      label: 'All',
                      count: allItems.length,
                      activeColor: primaryColor,
                      activeBg: const Color(0xFFFFF0F6),
                    ),
                  ],
                ),
                Text(
                  '${filteredItems.length} ${filteredItems.length == 1 ? 'request' : 'requests'}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Empty State or Verification Cards
        if (filteredItems.isEmpty)
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: _verificationFilter == 'pending'
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _verificationFilter == 'pending'
                          ? Icons.check_circle_outline_rounded
                          : Icons.verified_user_outlined,
                      size: 30,
                      color: _verificationFilter == 'pending'
                          ? const Color(0xFF16A34A)
                          : Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage != null
                        ? 'Could not load verification requests'
                        : _verificationFilter == 'pending'
                            ? 'All caught up!'
                            : 'No $_verificationFilter verification requests',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _errorMessage != null
                        ? _errorMessage!
                        : _verificationFilter == 'pending'
                            ? 'There are no pending profile verification requests right now.'
                            : 'Switch tabs above to browse other verification records.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  if (_verificationFilter == 'pending' &&
                      approvedCount > 0) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () =>
                          setState(() => _verificationFilter = 'approved'),
                      icon: const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: Color(0xFF16A34A),
                      ),
                      label: Text(
                        'View $approvedCount Approved',
                        style: const TextStyle(
                          color: Color(0xFF16A34A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: const Color(0xFF16A34A).withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredItems.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) =>
                _buildVerificationRequestCard(filteredItems[index], index),
          ),
      ],
    );
  }

  Widget _buildVerificationFilterChip({
    required String keyValue,
    required String label,
    required int count,
    required Color activeColor,
    required Color activeBg,
  }) {
    final isSelected = _verificationFilter == keyValue;
    return Material(
      color: isSelected ? activeBg : const Color(0xFFF8F9FB),
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _verificationFilter = keyValue),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.45)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? activeColor : const Color(0xFF4B5563),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? activeColor
                      : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF374151),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationRequestCard(Map<String, dynamic> req, int index) {
    final id = (req['id'] ?? req['ID'] ?? req['_id'] ?? index.toString())
        .toString();
    final shortId = id.length > 8 ? id.substring(0, 8) : id;
    final status = _normalizeVerificationStatus(req['status']);
    final isPending = status == 'pending';
    final isApproved = status == 'approved';
    final isRejected = status == 'rejected';
    final isBusy = _processingVerificationId == id;

    final profileId = _verificationUserId(req);
    final profile = _verificationProfiles[profileId];
    final applicant = req['User'] is Map
        ? Map<String, dynamic>.from(req['User'] as Map)
        : (req['user'] is Map
            ? Map<String, dynamic>.from(req['user'] as Map)
            : <String, dynamic>{});
    final name = (applicant['full_name'] ??
            req['full_name'] ??
            req['fullName'] ??
            req['name'] ??
            profile?.fullName ??
            '')
        .toString()
        .trim();
    final username = (applicant['username'] ??
            req['username'] ??
            profile?.username ??
            '')
        .toString()
        .trim();
    final displayName = name.isNotEmpty
        ? name
        : (username.isNotEmpty ? '@$username' : 'Unknown Applicant');
    final avatarUrl = (applicant['profile_picture'] ??
            req['profile_picture'] ??
            req['avatar_url'] ??
            profile?.profilePicture ??
            '')
        .toString()
        .trim();
    final docTypeLabel = _formatDocTypeLabel(req['document_type']);
    final rejectionReason = (req['rejection_reason'] ?? '').toString().trim();

    final frontUrl = _normalizeVerificationUrl(req['document_front']);
    final backUrl = _normalizeVerificationUrl(req['document_back']);
    final selfieUrl = _normalizeVerificationUrl(req['selfie_url']);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card Header: Avatar + Identity + Status/Actions
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isApproved
                                ? const Color(0xFF16A34A)
                                : isRejected
                                    ? const Color(0xFFDC2626)
                                    : primaryColor.withValues(alpha: 0.45),
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFFFFF0F6),
                          backgroundImage: avatarUrl.isNotEmpty
                              ? NetworkImage(avatarUrl)
                              : null,
                          child: avatarUrl.isEmpty
                              ? Icon(
                                  Icons.person_rounded,
                                  color: primaryColor,
                                  size: 22,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                if (isApproved) ...[
                                  const SizedBox(width: 5),
                                  const VerifiedBadge(size: 17),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (username.isNotEmpty)
                                  Text(
                                    '@$username',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                if (docTypeLabel.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF3F4F6),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      docTypeLabel,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF374151),
                                      ),
                                    ),
                                  ),
                                Text(
                                  '#$shortId',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Action buttons (ONLY when pending) OR Status Badge (when approved/rejected)
                  if (isPending)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton.icon(
                          icon: isBusy
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 16),
                          label: const Text(
                            'Approve',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: isBusy
                              ? null
                              : () async {
                                  final token = await _getToken();
                                  if (token == null) return;
                                  setState(
                                    () => _processingVerificationId = id,
                                  );
                                  try {
                                    await getIt<ApiClient>()
                                        .adminApproveProfileVerification(
                                          accessToken: token,
                                          id: id,
                                        );
                                    Fluttertoast.showToast(
                                      msg: 'Verification approved!',
                                    );
                                    await _loadSectionData();
                                  } catch (e) {
                                    Fluttertoast.showToast(
                                      msg: 'Approve failed: $e',
                                    );
                                  } finally {
                                    if (mounted) {
                                      setState(
                                        () => _processingVerificationId = null,
                                      );
                                    }
                                  }
                                },
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Color(0xFFDC2626),
                          ),
                          label: const Text(
                            'Reject',
                            style: TextStyle(
                              color: Color(0xFFDC2626),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: const Color(0xFFDC2626)
                                  .withValues(alpha: 0.45),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: isBusy
                              ? null
                              : () async {
                                  final reason =
                                      await _promptVerificationRejectionReason(
                                        context,
                                      );
                                  if (reason == null || reason.trim().isEmpty) {
                                    return;
                                  }
                                  final token = await _getToken();
                                  if (token == null) return;
                                  setState(
                                    () => _processingVerificationId = id,
                                  );
                                  try {
                                    await getIt<ApiClient>()
                                        .adminRejectProfileVerification(
                                          accessToken: token,
                                          id: id,
                                          rejectionReason: reason.trim(),
                                        );
                                    Fluttertoast.showToast(
                                      msg: 'Verification rejected',
                                    );
                                    await _loadSectionData();
                                  } catch (e) {
                                    Fluttertoast.showToast(
                                      msg: 'Reject failed: $e',
                                    );
                                  } finally {
                                    if (mounted) {
                                      setState(
                                        () => _processingVerificationId = null,
                                      );
                                    }
                                  }
                                },
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isApproved
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isApproved
                              ? const Color(0xFF16A34A).withValues(alpha: 0.3)
                              : const Color(0xFFDC2626).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isApproved
                                ? Icons.verified_rounded
                                : Icons.cancel_rounded,
                            size: 16,
                            color: isApproved
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isApproved ? 'Approved' : 'Rejected',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isApproved
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              if (isRejected && rejectionReason.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rejection reason: $rejectionReason',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF991B1B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Submitted Documents Gallery
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _buildVerificationImage('Document Front', frontUrl),
                  _buildVerificationImage('Document Back', backUrl),
                  _buildVerificationImage('Live Selfie', selfieUrl),
                ],
              ),

              const SizedBox(height: 14),

              // Applicant Profile Details (Material-safe ExpansionTile)
              Material(
                color: const Color(0xFFF8F9FC),
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 0,
                    ),
                    leading: Icon(
                      Icons.badge_outlined,
                      size: 18,
                      color: Colors.grey[700],
                    ),
                    title: const Text(
                      'Applicant Profile Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF374151),
                      ),
                    ),
                    children: [
                      _buildVerificationProfileDetails(req, applicant, profile),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _promptVerificationRejectionReason(
    BuildContext context,
  ) async {
    final controller = TextEditingController();
    const presets = [
      'Blurry document',
      'Expired ID',
      'Selfie does not match',
      'Document details unreadable',
    ];
    final dialogWidth =
        (MediaQuery.of(context).size.width - 80).clamp(260.0, 380.0);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Reject Verification',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: SingleChildScrollView(
          child: SizedBox(
            width: dialogWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Provide a rejection reason so the user knows what to fix:',
                  style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: presets.map((reason) {
                    return ActionChip(
                      label: Text(reason, style: const TextStyle(fontSize: 11.5)),
                      backgroundColor: const Color(0xFFF3F4F6),
                      onPressed: () {
                        controller.text = reason;
                        controller.selection = TextSelection.fromPosition(
                          TextPosition(offset: reason.length),
                        );
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'e.g. Blurry document',
                    filled: true,
                    fillColor: const Color(0xFFF6F7FB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFFF50083),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) {
                Fluttertoast.showToast(msg: 'Please enter a rejection reason');
                return;
              }
              Navigator.pop(dialogCtx, text);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Widget _buildVerificationImage(String label, String url) {
    return Material(
      color: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: url.isEmpty
            ? null
            : () => showDialog<void>(
                context: context,
                barrierColor: Colors.black.withValues(alpha: 0.85),
                builder: (dialogCtx) => Dialog(
                  backgroundColor: const Color(0xFF111827),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 720,
                      maxHeight: 620,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white70,
                                ),
                                onPressed: () => Navigator.pop(dialogCtx),
                              ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: Container(
                            color: Colors.black,
                            width: double.infinity,
                            child: InteractiveViewer(
                              minScale: 1.0,
                              maxScale: 4.0,
                              child: Image.network(
                                url,
                                fit: BoxFit.contain,
                                errorBuilder: (_, error, ___) {
                                  debugPrint(
                                    '[Profile Verification] $label image failed: $url ($error)',
                                  );
                                  return const Padding(
                                    padding: EdgeInsets.all(32),
                                    child: Text(
                                      'Could not load image',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        child: Container(
          width: 172,
          height: 114,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E7EB)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: url.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.image_not_supported_outlined,
                        size: 22,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$label\nNot provided',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, error, ___) {
                        debugPrint(
                          '[Profile Verification] $label image failed: $url ($error)',
                        );
                        return const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: Colors.grey,
                          ),
                        );
                      },
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.zoom_in_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.78),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  String _normalizeVerificationUrl(dynamic value) {
    var url = (value ?? '').toString().trim();
    // Accept URLs pasted as Markdown links as well as raw API URLs.
    final markdownUrl = RegExp(r'\]\((https?://[^)]+)\)').firstMatch(url)?.group(1);
    if (markdownUrl != null) url = markdownUrl;
    url = url.replaceAll(RegExp(r'\s'), '%20');
    return url;
  }

  Widget _buildVerificationProfileDetails(Map<String, dynamic> req, Map<String, dynamic> user, ProfileModel? profile) {
    final values = <String, dynamic>{
      'User ID': user['id'] ?? req['user_id'],
      'Email': user['email'] ?? profile?.email,
      'Phone': user['phone'] ?? profile?.phone,
      'Document type': _formatDocTypeLabel(req['document_type']),
      'Status': req['status'],
      'Rejection reason': req['rejection_reason'],
      'City': user['city'] ?? profile?.city,
      'Country': user['country'] ?? profile?.country,
      'Bio': user['bio'] ?? profile?.bio,
      'Profile views': user['profile_views'] ?? profile?.profileViews,
      'Followers': user['follower_count'] ?? profile?.followerCount,
      'Following': user['following_count'] ?? profile?.followingCount,
      'Submitted': req['created_at'],
    };
    final entries = values.entries
        .where(
          (e) =>
              e.value != null &&
              e.value.toString().trim().isNotEmpty &&
              e.value.toString().trim().toLowerCase() != 'null' &&
              !e.value.toString().startsWith('0001-01-01'),
        )
        .toList();
    final work = user['work_experience'];
    final education = user['education_details'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: entries.map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF111827),
                    ),
                    children: [
                      TextSpan(
                        text: '${e.key}: ',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      TextSpan(
                        text: '${e.value}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          if (work is List && work.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Work experience',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ...work.whereType<Map>().map(
              (e) => Text(
                '${e['role'] ?? ''} • ${e['company'] ?? ''} (${e['start_date'] ?? ''} – ${e['end_date'] ?? ''})',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
          if (education is List && education.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Education',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ...education.whereType<Map>().map(
              (e) => Text(
                '${e['school'] ?? ''}${(e['college'] ?? '').toString().isNotEmpty ? ' • ${e['college']}' : ''} (${e['start_date'] ?? ''} – ${e['end_date'] ?? ''})',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================================
  // 3. USER REPORTS SECTION (REAL DATA)
  // =========================================================================
  Widget _buildUserReportsSection() {
    Color statusColorFor(String status) {
      switch (status.toLowerCase()) {
        case 'action_taken':
        case 'resolved':
        case 'done':
          return const Color(0xFF16A34A);
        case 'reviewed':
          return const Color(0xFF2563EB);
        case 'rejected':
          return const Color(0xFFDC2626);
        default:
          return const Color(0xFFD97706);
      }
    }

    final filteredReports = _userReports.where((raw) {
      if (_userReportFilter == 'all') return true;
      final map = raw is Map ? raw : const {};
      final s = (map['Status'] ?? map['status'] ?? 'pending')
          .toString()
          .trim()
          .toLowerCase();
      return s == _userReportFilter;
    }).toList();

    final filterItems = <({String key, String label})>[
      (key: 'all', label: 'All (${_userReports.length})'),
      (
        key: 'pending',
        label:
            'Pending (${_userReports.where((r) => ((r as Map)['Status'] ?? r['status'] ?? 'pending').toString().toLowerCase() == 'pending').length})'
      ),
      (
        key: 'reviewed',
        label:
            'Reviewed (${_userReports.where((r) => ((r as Map)['Status'] ?? r['status'] ?? '').toString().toLowerCase() == 'reviewed').length})'
      ),
      (
        key: 'action_taken',
        label:
            'Action Taken (${_userReports.where((r) => ((r as Map)['Status'] ?? r['status'] ?? '').toString().toLowerCase() == 'action_taken').length})'
      ),
      (
        key: 'rejected',
        label:
            'Rejected (${_userReports.where((r) => ((r as Map)['Status'] ?? r['status'] ?? '').toString().toLowerCase() == 'rejected').length})'
      ),
    ];

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "User Reports & Moderation",
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      "${filteredReports.length} of ${_userReports.length} reports",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filterItems.map((item) {
                    final selected = _userReportFilter == item.key;
                    return ChoiceChip(
                      label: Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? primaryColor : const Color(0xFF374151),
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFFFFF0F6),
                      backgroundColor: const Color(0xFFF9FAFB),
                      side: BorderSide(
                        color: selected
                            ? primaryColor.withValues(alpha: 0.45)
                            : const Color(0xFFE5E7EB),
                      ),
                      onSelected: (_) =>
                          setState(() => _userReportFilter = item.key),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          if (filteredReports.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36.0),
              child: Center(
                child: Text(
                  _errorMessage != null
                      ? "Could not load user reports."
                      : "No user reports in this filter.",
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: filteredReports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final rep =
                    Map<String, dynamic>.from(filteredReports[index] as Map);
                final id = (rep['ID'] ?? rep['id'] ?? rep['_id'] ?? 'REP-$index')
                    .toString();
                final targetUser = _resolveAdminReportUser(rep, isReporter: false);
                final reporterUser = _resolveAdminReportUser(rep, isReporter: true);
                final reportedId = targetUser.id;
                final reportedName = targetUser.fullName;
                final reportedUsername = targetUser.username;
                final reportedAvatar = targetUser.avatarUrl;
                final reportedVerified = targetUser.isVerified;
                final reporterId = reporterUser.id;
                final evidenceUrls = _extractEvidenceUrls(rep);
                final reason =
                    (rep['Reason'] ?? rep['reason'] ?? 'Other').toString();
                final status =
                    (rep['Status'] ?? rep['status'] ?? 'pending').toString();
                final description =
                    (rep['Description'] ?? rep['description'] ?? '')
                        .toString()
                        .trim();
                final statusColor = statusColorFor(status);
                final statusLabel = status.replaceAll('_', ' ').toUpperCase();

                return Card(
                  elevation: 0,
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE7E9EF)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor:
                                  Colors.orange.withValues(alpha: 0.12),
                              backgroundImage: reportedAvatar.isNotEmpty
                                  ? NetworkImage(reportedAvatar)
                                  : null,
                              child: reportedAvatar.isEmpty
                                  ? const Icon(
                                      Icons.flag_outlined,
                                      color: Colors.orange,
                                      size: 20,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          reportedName.isNotEmpty
                                              ? reportedName
                                              : 'Target: ${_shortReportId(reportedId)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      if (reportedVerified) ...[
                                        const SizedBox(width: 4),
                                        const VerifiedBadge(size: 15),
                                      ],
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF0F6),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          _formatReportReason(reason),
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusColor.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          statusLabel,
                                          style: TextStyle(
                                            color: statusColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (reportedUsername.isNotEmpty)
                                        Text(
                                          '@$reportedUsername',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Reported by: ',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          if (reporterUser
                                              .avatarUrl.isNotEmpty) ...[
                                            CircleAvatar(
                                              radius: 9,
                                              backgroundImage: NetworkImage(
                                                reporterUser.avatarUrl,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            reporterUser.fullName.isNotEmpty
                                                ? reporterUser.fullName
                                                : _shortReportId(reporterId),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF374151),
                                            ),
                                          ),
                                          if (reporterUser.isVerified) ...[
                                            const SizedBox(width: 3),
                                            const VerifiedBadge(size: 12),
                                          ],
                                          if (reporterUser
                                              .username.isNotEmpty) ...[
                                            const SizedBox(width: 4),
                                            Text(
                                              '(@${reporterUser.username})',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (description.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      description,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF374151),
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                  if (evidenceUrls.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: evidenceUrls.map((url) {
                                        return MouseRegion(
                                          cursor: SystemMouseCursors.click,
                                          child: GestureDetector(
                                            onTap: () =>
                                                _showFullScreenEvidenceImage(
                                              url,
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Stack(
                                                children: [
                                                  Image.network(
                                                    url,
                                                    width: 84,
                                                    height: 84,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) =>
                                                        Container(
                                                      width: 84,
                                                      height: 84,
                                                      color: Colors.grey[200],
                                                      child: const Icon(
                                                        Icons
                                                            .broken_image_outlined,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    right: 4,
                                                    bottom: 4,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                        3,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.black
                                                            .withValues(
                                                          alpha: 0.55,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6),
                                                      ),
                                                      child: const Icon(
                                                        Icons.zoom_in_rounded,
                                                        size: 13,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showReportDetails(rep),
                              icon: const Icon(Icons.visibility_outlined, size: 15),
                              label: const Text('Details', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF374151),
                                side: const BorderSide(color: Color(0xFFD1D5DB)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _showUpdateReportStatusDialog(
                                id,
                                currentStatus: status,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text(
                                "Update Status",
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (reportedId.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () => _showQuickSuspendUserDialog(
                                  userId: reportedId,
                                  userName: reportedName.isNotEmpty
                                      ? reportedName
                                      : _shortReportId(reportedId),
                                  defaultReason: _formatReportReason(reason),
                                ),
                                icon: const Icon(Icons.block_rounded, size: 15),
                                label: const Text('Suspend User', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFDC2626),
                                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            IconButton(
                              tooltip: 'Delete report',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 20,
                              ),
                              onPressed: () => _confirmDeleteReport(reportId: id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  String _formatReportReason(String reason) {
    final words = reason.replaceAll('_', ' ').replaceAll('-', ' ').trim().split(RegExp(r'\s+'));
    return words.map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}').join(' ');
  }

  String _shortReportId(String value) {
    if (value.isEmpty) return '—';
    if (value.length <= 16) return value;
    return '${value.substring(0, 8)}...${value.substring(value.length - 4)}';
  }

  void _showReportDetails(Map<String, dynamic> report) {
    final targetUser = _resolveAdminReportUser(report, isReporter: false);
    final reporterUser = _resolveAdminReportUser(report, isReporter: true);
    final evidenceUrls = _extractEvidenceUrls(report);
    final reportId = (report['ID'] ?? report['id'] ?? report['_id'] ?? '').toString();
    final reason = (report['Reason'] ?? report['reason'] ?? 'other').toString();
    final description = (report['Description'] ?? report['description'] ?? '').toString().trim();
    final status = (report['Status'] ?? report['status'] ?? 'pending').toString();
    final created = (report['CreatedAt'] ?? report['created_at'] ?? '').toString();

    Widget userTile(String label, ({String id, String fullName, String username, String avatarUrl, bool isVerified}) u) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.grey[200],
              backgroundImage:
                  u.avatarUrl.isNotEmpty ? NetworkImage(u.avatarUrl) : null,
              child: u.avatarUrl.isEmpty
                  ? const Icon(Icons.person, color: Colors.grey, size: 20)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey[600],
                    ),
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          u.fullName.isNotEmpty
                              ? u.fullName
                              : _shortReportId(u.id),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (u.isVerified) ...[
                        const SizedBox(width: 4),
                        const VerifiedBadge(size: 14),
                      ],
                    ],
                  ),
                  Text(
                    [
                      if (u.username.isNotEmpty) '@${u.username}',
                      if (u.id.isNotEmpty) u.id,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Future<void> quickUpdateStatus(
      BuildContext dialogCtx,
      String newStatus,
    ) async {
      if (reportId.isEmpty) return;
      final token = await _getToken();
      if (token == null) return;
      try {
        await getIt<ApiClient>().adminUpdateReportStatus(
          accessToken: token,
          reportId: reportId,
          status: newStatus,
        );
        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
        _showAdminNotice(
          "Report marked as ${newStatus.replaceAll('_', ' ').toUpperCase()}",
        );
        _loadSectionData();
      } catch (e) {
        _showAdminNotice("Status update failed: $e", isError: true);
      }
    }

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Report Details',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                userTile('REPORTED USER (TARGET)', targetUser),
                const SizedBox(height: 10),
                userTile('REPORTED BY (REPORTER)', reporterUser),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(
                      label: Text(_formatReportReason(reason)),
                      backgroundColor: const Color(0xFFFFF0F6),
                      labelStyle: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Chip(
                      label: Text(status.replaceAll('_', ' ').toUpperCase()),
                      backgroundColor: const Color(0xFFF3F4F6),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                if (reportId.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SelectableText(
                    'Report ID: $reportId',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey[600]),
                  ),
                ],
                if (created.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Submitted: $created',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey[600]),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Description',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                const SizedBox(height: 4),
                Text(
                  description.isNotEmpty
                      ? description
                      : 'No description provided.',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                Text(
                  'Evidence Screenshots (${evidenceUrls.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 8),
                if (evidenceUrls.isEmpty)
                  Text(
                    'No evidence images returned for this report.',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: evidenceUrls.map((url) {
                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => _showFullScreenEvidenceImage(url),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              url,
                              width: 115,
                              height: 115,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 115,
                                height: 115,
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                if (reportId.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: Color(0xFFE5E7EB)),
                  const SizedBox(height: 12),
                  const Text(
                    'Quick Moderation Actions',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: status == 'reviewed'
                            ? null
                            : () => quickUpdateStatus(dialogCtx, 'reviewed'),
                        icon: const Icon(Icons.visibility_outlined, size: 15),
                        label: const Text('Mark Reviewed',
                            style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: const BorderSide(color: Color(0xFF93C5FD)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: status == 'action_taken'
                            ? null
                            : () =>
                                quickUpdateStatus(dialogCtx, 'action_taken'),
                        icon: const Icon(Icons.gavel_rounded, size: 15),
                        label: const Text('Action Taken',
                            style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      if (targetUser.id.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogCtx);
                            _showQuickSuspendUserDialog(
                              userId: targetUser.id,
                              userName: targetUser.fullName.isNotEmpty
                                  ? targetUser.fullName
                                  : _shortReportId(targetUser.id),
                              defaultReason: _formatReportReason(reason),
                            );
                          },
                          icon: const Icon(Icons.block_rounded, size: 15),
                          label: const Text('Suspend User',
                              style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: status == 'rejected'
                            ? null
                            : () => quickUpdateStatus(dialogCtx, 'rejected'),
                        icon: const Icon(Icons.close_rounded, size: 15),
                        label: const Text('Reject',
                            style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF6B7280),
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete report',
                        icon: const Icon(Icons.delete_outline,
                            color: Color(0xFFDC2626), size: 20),
                        onPressed: () => _confirmDeleteReport(
                          reportId: reportId,
                          onDeleted: () {
                            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showUpdateReportStatusDialog(
    String reportId, {
    String currentStatus = 'pending',
  }) {
    const validStatuses = [
      (
        value: 'reviewed',
        label: 'Reviewed',
        subtitle: 'Mark report as reviewed by admin',
        color: Color(0xFF2563EB),
      ),
      (
        value: 'action_taken',
        label: 'Action Taken',
        subtitle: 'Moderation action has been applied',
        color: Color(0xFF16A34A),
      ),
      (
        value: 'rejected',
        label: 'Rejected',
        subtitle: 'No violation found; dismiss report',
        color: Color(0xFFDC2626),
      ),
    ];

    String selectedStatus = validStatuses
            .any((s) => s.value == currentStatus.trim().toLowerCase())
        ? currentStatus.trim().toLowerCase()
        : 'reviewed';
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(
              "Update Report Status",
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Report ID: ${_shortReportId(reportId)}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 12),
                  RadioGroup<String>(
                    groupValue: selectedStatus,
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedStatus = val);
                      }
                    },
                    child: Column(
                      children: validStatuses.map((item) {
                        final isSelected = selectedStatus == item.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: isSelected
                                ? item.color.withValues(alpha: 0.08)
                                : const Color(0xFFF9FAFB),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isSelected
                                    ? item.color.withValues(alpha: 0.45)
                                    : const Color(0xFFE5E7EB),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: RadioListTile<String>(
                              dense: true,
                              activeColor: item.color,
                              value: item.value,
                              title: Text(
                                item.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: item.color,
                                ),
                              ),
                              subtitle: Text(
                                item.subtitle,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: "Admin Notes (optional)",
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final token = await _getToken();
                  if (token == null) return;
                  try {
                    await getIt<ApiClient>().adminUpdateReportStatus(
                      accessToken: token,
                      reportId: reportId,
                      status: selectedStatus,
                      notes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    );
                    _showAdminNotice(
                      "Report marked as ${selectedStatus.replaceAll('_', ' ').toUpperCase()}",
                    );
                    _loadSectionData();
                  } catch (e) {
                    _showAdminNotice("Update failed: $e", isError: true);
                  }
                },
                child: const Text("Update Status"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAdminNotice(String message, {bool isError = false}) {
    try {
      Fluttertoast.showToast(msg: message);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  String _formatAdminApiError(
    Object error, {
    String? on404,
    String? on409,
    String fallback = 'Request failed',
  }) {
    if (error is ApiException) {
      if (error.statusCode == 404 && on404 != null) return on404;
      if (error.statusCode == 409 && on409 != null) return on409;
      final raw = error.message.trim();
      if (raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            final msg = (decoded['message'] ?? decoded['error'] ?? '')
                .toString()
                .trim();
            if (msg.isNotEmpty) return msg;
          }
        } catch (_) {
          return raw;
        }
      }
      return fallback;
    }
    return error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  Future<void> _confirmDeleteReport({
    required String reportId,
    VoidCallback? onDeleted,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete Report?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Are you sure you want to permanently delete this user report? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final token = await _getToken();
    if (token == null) return;
    try {
      await getIt<ApiClient>().adminDeleteReport(
        accessToken: token,
        reportId: reportId,
      );
      if (mounted) {
        setState(() {
          _userReports.removeWhere((r) {
            if (r is! Map) return false;
            final rid = (r['ID'] ?? r['id'] ?? '').toString().trim();
            return rid == reportId.trim();
          });
        });
      }
      onDeleted?.call();
      _showAdminNotice('Report deleted');
      _loadSectionData();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        if (mounted) {
          setState(() {
            _userReports.removeWhere((r) {
              if (r is! Map) return false;
              final rid = (r['ID'] ?? r['id'] ?? '').toString().trim();
              return rid == reportId.trim();
            });
          });
        }
        onDeleted?.call();
        _showAdminNotice('Report not found', isError: true);
        _loadSectionData();
      } else {
        _showAdminNotice(
          _formatAdminApiError(e, fallback: 'Delete failed'),
          isError: true,
        );
      }
    } catch (e) {
      _showAdminNotice('Delete failed: $e', isError: true);
    }
  }

  void _showEditCredentialsDialog({
    required String userId,
    required String userName,
    required String currentUsername,
    String currentEmail = '',
  }) {
    final emailCtrl = TextEditingController(text: currentEmail);
    final usernameCtrl = TextEditingController(text: currentUsername);
    final passwordCtrl = TextEditingController();
    bool obscurePassword = true;
    bool isSubmitting = false;
    String? inlineError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Edit Credentials • $userName',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'User ID: ${_shortReportId(userId)} • All fields are optional — only modified fields are sent.',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) {
                        if (inlineError != null) {
                          setDialogState(() => inlineError = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Email (optional)',
                        hintText: 'Leave unchanged or empty to keep current',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: usernameCtrl,
                      onChanged: (_) {
                        if (inlineError != null) {
                          setDialogState(() => inlineError = null);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Username (optional)',
                        hintText: 'Leave unchanged or empty to keep current',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordCtrl,
                      obscureText: obscurePassword,
                      onChanged: (_) {
                        if (inlineError != null) {
                          setDialogState(() => inlineError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'New Password (optional)',
                        hintText: 'Leave empty to keep current password',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 18,
                          ),
                          onPressed: () => setDialogState(
                            () => obscurePassword = !obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    if (inlineError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          inlineError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFFB91C1C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final rawEmail = emailCtrl.text.trim();
                        final rawUsername = usernameCtrl.text.trim();
                        final newPassword = passwordCtrl.text.trim();

                        final String? emailToSend = (rawEmail.isNotEmpty &&
                                rawEmail != currentEmail.trim())
                            ? rawEmail
                            : null;
                        final String? usernameToSend =
                            (rawUsername.isNotEmpty &&
                                    rawUsername != currentUsername.trim())
                                ? rawUsername
                                : null;
                        final String? passwordToSend =
                            newPassword.isNotEmpty ? newPassword : null;

                        if (emailToSend == null &&
                            usernameToSend == null &&
                            passwordToSend == null) {
                          setDialogState(
                            () => inlineError =
                                'Update email, username, or enter a new password',
                          );
                          return;
                        }
                        final token = await _getToken();
                        if (token == null) return;
                        setDialogState(() {
                          isSubmitting = true;
                          inlineError = null;
                        });
                        try {
                          await getIt<ApiClient>().adminUpdateUserCredentials(
                            accessToken: token,
                            userId: userId,
                            email: emailToSend,
                            username: usernameToSend,
                            password: passwordToSend,
                          );
                          ProfileBloc.clearCache();
                          if (ctx.mounted) Navigator.pop(ctx);
                          final updatedParts = <String>[
                            if (emailToSend != null) 'email',
                            if (usernameToSend != null) 'username',
                            if (passwordToSend != null) 'password',
                          ].join(', ');
                          _showAdminNotice(
                            'Updated $updatedParts for $userName',
                          );
                          _loadSectionData();
                        } on ApiException catch (e) {
                          if (e.statusCode == 404) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showAdminNotice('User not found', isError: true);
                            _loadSectionData();
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                              inlineError = _formatAdminApiError(
                                e,
                                on409: 'Email or username is already taken',
                                fallback: 'Failed to update credentials',
                              );
                            });
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = 'Update failed: $e';
                          });
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.key_outlined, size: 16),
                label: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showQuickSuspendUserDialog({
    required String userId,
    required String userName,
    String? defaultReason,
  }) {
    final reasonCtrl = TextEditingController();
    int? selectedDays = 7; // null = permanent
    bool isSubmitting = false;
    String? inlineError;

    final quickReasons = <String>[
      if (defaultReason != null &&
          defaultReason.trim().isNotEmpty &&
          defaultReason.trim().toLowerCase() != 'policy violation')
        defaultReason.trim(),
      'Fake Profile',
      'Spam or Scam',
      'Harassment / Abuse',
      'Inappropriate Content',
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(
              "Suspend $userName?",
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "User ID: ${_shortReportId(userId)}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    autofocus: true,
                    onChanged: (_) {
                      if (inlineError != null) {
                        setDialogState(() => inlineError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: "Suspension Reason *",
                      hintText: "Write exact reason shown to this user...",
                      errorText: inlineError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickReasons.map((preset) {
                      return ActionChip(
                        label: Text(
                          preset,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        backgroundColor: const Color(0xFFF3F4F6),
                        onPressed: isSubmitting
                            ? null
                            : () {
                                reasonCtrl.text = preset;
                                reasonCtrl.selection = TextSelection.collapsed(
                                  offset: preset.length,
                                );
                                setDialogState(() => inlineError = null);
                              },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Duration",
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ...[1, 3, 7, 30].map((days) {
                        final active = selectedDays == days;
                        return ChoiceChip(
                          label: Text('$days ${days == 1 ? "day" : "days"}'),
                          selected: active,
                          selectedColor: const Color(0xFFFEF2F2),
                          onSelected: isSubmitting
                              ? null
                              : (_) =>
                                  setDialogState(() => selectedDays = days),
                        );
                      }),
                      ChoiceChip(
                        label: const Text('Permanent'),
                        selected: selectedDays == null,
                        selectedColor: const Color(0xFFFEE2E2),
                        onSelected: isSubmitting
                            ? null
                            : (_) => setDialogState(() => selectedDays = null),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final reason = reasonCtrl.text.trim();
                        if (reason.isEmpty) {
                          setDialogState(
                            () => inlineError = "Please enter a suspension reason",
                          );
                          return;
                        }
                        final token = await _getToken();
                        if (token == null) return;
                        setDialogState(() {
                          isSubmitting = true;
                          inlineError = null;
                        });
                        final String? until = selectedDays != null
                            ? DateFormat('yyyy-MM-dd').format(
                                DateTime.now()
                                    .add(Duration(days: selectedDays!)),
                              )
                            : null;
                        try {
                          await getIt<ApiClient>().adminSuspendUser(
                            accessToken: token,
                            userId: userId,
                            suspendedReason: reason,
                            suspendedUntil: until,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          final durationLabel = selectedDays != null
                              ? 'for $selectedDays ${selectedDays == 1 ? 'day' : 'days'}'
                              : 'permanently';
                          _showAdminNotice(
                            "$userName suspended $durationLabel (Reason: $reason)",
                          );
                          _loadSectionData();
                        } on ApiException catch (e) {
                          if (e.statusCode == 404) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showAdminNotice('User not found', isError: true);
                            _loadSectionData();
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                              inlineError = _formatAdminApiError(
                                e,
                                fallback: 'Suspend failed',
                              );
                            });
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = "Suspend failed: $e";
                          });
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text("Suspend User"),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================================================================
  // 4. USER MANAGEMENT SECTION (LIVE USERS DIRECTORY + MANAGE MODAL)
  // =========================================================================
  _AdminUserItem _parseAdminUser(Map<String, dynamic> raw) {
    final id = (raw['id'] ?? raw['ID'] ?? '').toString().trim();
    final fullName = (raw['full_name'] ?? raw['FullName'] ?? '').toString().trim();
    final username = (raw['username'] ?? raw['Username'] ?? '').toString().trim();
    final email = (raw['email'] ?? raw['Email'] ?? '').toString().trim();
    final role = (raw['role'] ?? raw['Role'] ?? 'USER').toString().trim();
    final profilePicture =
        (raw['profile_picture'] ?? raw['ProfilePicture'] ?? '').toString().trim();
    final dynamic rawFollowerCount = raw['follower_count'] ??
        raw['followers_count'] ??
        raw['FollowerCount'] ??
        raw['total_followers'];
    final int? parsedFollowerCount = rawFollowerCount is num
        ? rawFollowerCount.toInt()
        : int.tryParse((rawFollowerCount ?? '').toString());
    final int? effectiveFollowerCount =
        _userFollowerCountOverrides[id] ?? parsedFollowerCount;
    final isVerified = raw['is_verified'] == true || raw['IsVerified'] == true;
    final dynamic rawIsActive = raw.containsKey('is_active')
        ? raw['is_active']
        : raw['IsActive'];
    final isActive = rawIsActive == null ? true : rawIsActive == true;

    final suspendedReason = (raw['suspended_reason'] ??
            raw['SuspendedReason'] ??
            raw['reason'] ??
            '')
        .toString()
        .trim();
    final suspendedUntilRaw = (raw['suspended_until'] ??
            raw['SuspendedUntil'] ??
            raw['suspend_until'] ??
            '')
        .toString()
        .trim();
    final parsedUntil = DateTime.tryParse(suspendedUntilRaw);
    final validUntil =
        parsedUntil != null && parsedUntil.year > 1 ? parsedUntil : null;
    final suspendedUntilFormatted = validUntil != null
        ? DateFormat('MMM dd, yyyy • hh:mm a').format(validUntil.toLocal())
        : '';

    final bool explicitSuspended =
        raw['suspended'] == true || raw['is_suspended'] == true;
    final bool untilInFuture =
        validUntil != null && validUntil.isAfter(DateTime.now());
    final bool isSuspended = !isActive ||
        explicitSuspended ||
        suspendedReason.isNotEmpty ||
        untilInFuture;
    final bool isSystemUser = email.toLowerCase().endsWith('@system.local') ||
        (fullName.toLowerCase() == 'system user' &&
            username.toLowerCase().startsWith('user_'));

    return (
      id: id,
      fullName: fullName.isNotEmpty
          ? fullName
          : (username.isNotEmpty ? username : 'Unknown User'),
      username: username,
      email: email,
      role: role,
      profilePicture: profilePicture,
      followerCount: effectiveFollowerCount,
      isVerified: isVerified,
      isActive: isActive,
      isSuspended: isSuspended,
      isSystemUser: isSystemUser,
      suspendedReason: suspendedReason,
      suspendedUntilFormatted: suspendedUntilFormatted,
    );
  }

  void _showAddFollowersDialog({
    required String userId,
    required String userName,
    int? currentFollowers,
  }) {
    final countCtrl = TextEditingController(text: '10');
    bool autoFollowBack = false;
    bool isSubmitting = false;
    String? inlineError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(
              "Add Followers to $userName",
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentFollowers != null
                        ? "Current followers: $currentFollowers • User ID: ${_shortReportId(userId)}"
                        : "User ID: ${_shortReportId(userId)}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: countCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) {
                      if (inlineError != null) {
                        setDialogState(() => inlineError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: "Followers Count (1 – 10,000) *",
                      hintText: "e.g. 10",
                      errorText: inlineError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [10, 50, 100, 500].map((preset) {
                      return ActionChip(
                        label: Text(
                          '+$preset',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        backgroundColor: const Color(0xFFEFF6FF),
                        onPressed: isSubmitting
                            ? null
                            : () {
                                countCtrl.text = '$preset';
                                countCtrl.selection = TextSelection.collapsed(
                                  offset: countCtrl.text.length,
                                );
                                setDialogState(() => inlineError = null);
                              },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: isSubmitting
                        ? null
                        : () => setDialogState(
                              () => autoFollowBack = !autoFollowBack,
                            ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Checkbox(
                            value: autoFollowBack,
                            activeColor: primaryColor,
                            onChanged: isSubmitting
                                ? null
                                : (val) => setDialogState(
                                      () => autoFollowBack = val ?? false,
                                    ),
                          ),
                          const Expanded(
                            child: Text(
                              "Auto follow back (mutual follow)",
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final count = int.tryParse(countCtrl.text.trim()) ?? 0;
                        if (count < 1 || count > 10000) {
                          setDialogState(
                            () => inlineError =
                                "Enter a number between 1 and 10,000",
                          );
                          return;
                        }
                        final token = await _getToken();
                        if (token == null) return;
                        setDialogState(() {
                          isSubmitting = true;
                          inlineError = null;
                        });
                        try {
                          final res = await getIt<ApiClient>().adminAddFollowers(
                            accessToken: token,
                            userId: userId,
                            count: count,
                            autoFollowBack: autoFollowBack,
                          );
                          final data = res is Map && res['data'] is Map
                              ? Map<String, dynamic>.from(res['data'] as Map)
                              : (res is Map
                                  ? Map<String, dynamic>.from(res)
                                  : <String, dynamic>{});
                          final added = (data['added_followers'] as num?)
                                  ?.toInt() ??
                              count;
                          final totalNow =
                              (data['total_followers_now'] as num?)?.toInt();
                          if (totalNow != null && mounted) {
                            setState(() {
                              _userFollowerCountOverrides[userId] = totalNow;
                            });
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showAdminNotice(
                            totalNow != null
                                ? "Added $added followers to $userName • Total followers: $totalNow"
                                : "Added $added followers to $userName",
                          );
                          _loadSectionData();
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = "Failed: $e";
                          });
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text("Add Followers"),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmUnsuspendUser({
    required String userId,
    required String userName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          "Unsuspend $userName?",
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          "This will immediately reactivate the account and allow the user to sign in again.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Unsuspend"),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final token = await _getToken();
    if (token == null) return;
    try {
      await getIt<ApiClient>().adminUnsuspendUser(
        accessToken: token,
        userId: userId,
      );
      _showAdminNotice("$userName unsuspended successfully");
      _loadSectionData();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _showAdminNotice('User not found', isError: true);
        _loadSectionData();
      } else {
        _showAdminNotice(
          _formatAdminApiError(e, fallback: 'Unsuspend failed'),
          isError: true,
        );
      }
    } catch (e) {
      _showAdminNotice("Unsuspend failed: $e", isError: true);
    }
  }

  void _showAddProfileViewsDialog({
    required String userId,
    required String userName,
  }) {
    final countCtrl = TextEditingController(text: '10');
    bool isSubmitting = false;
    String? inlineError;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              "Add Profile Views • $userName",
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Profile ID: ${_shortReportId(userId)}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: countCtrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    onChanged: (_) {
                      if (inlineError != null) {
                        setDialogState(() => inlineError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: "Views Count (1 – 10,000) *",
                      hintText: "e.g. 25",
                      errorText: inlineError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [10, 50, 100, 500].map((preset) {
                      return ActionChip(
                        label: Text(
                          '+$preset',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                        backgroundColor: const Color(0xFFF0FDFA),
                        side: const BorderSide(color: Color(0xFF99F6E4)),
                        onPressed: isSubmitting
                            ? null
                            : () {
                                countCtrl.text = '$preset';
                                countCtrl.selection = TextSelection.collapsed(
                                  offset: countCtrl.text.length,
                                );
                                setDialogState(() => inlineError = null);
                              },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text("Cancel"),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final count = int.tryParse(countCtrl.text.trim()) ?? 0;
                        if (count < 1 || count > 10000) {
                          setDialogState(
                            () => inlineError =
                                "Enter a number between 1 and 10,000",
                          );
                          return;
                        }
                        final token = await _getToken();
                        if (token == null) return;
                        setDialogState(() {
                          isSubmitting = true;
                          inlineError = null;
                        });
                        try {
                          await getIt<ApiClient>().adminManualAddProfileViewer(
                            accessToken: token,
                            profileId: userId,
                            count: count,
                          );
                          ProfileBloc.clearCache();
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showAdminNotice(
                            "Added $count profile views to $userName",
                          );
                          _loadSectionData();
                        } on ApiException catch (e) {
                          if (e.statusCode == 404) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            _showAdminNotice('User not found', isError: true);
                            _loadSectionData();
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                              inlineError = _formatAdminApiError(
                                e,
                                fallback: 'Failed to add profile views',
                              );
                            });
                          }
                        } catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = "Failed: $e";
                          });
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.visibility_outlined, size: 16),
                label: const Text("Add Views"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showManageUserModal(_AdminUserItem u) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Profile Summary Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: u.isSuspended
                          ? const Color(0xFFFFF8F8)
                          : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: u.isSuspended
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: u.isSuspended
                                      ? const Color(0xFFFCA5A5)
                                      : primaryColor.withValues(alpha: 0.35),
                                  width: 2,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 27,
                                backgroundColor: const Color(0xFFF3F4F6),
                                backgroundImage: u.profilePicture.isNotEmpty
                                    ? NetworkImage(u.profilePicture)
                                    : null,
                                child: u.profilePicture.isEmpty
                                    ? Text(
                                        u.fullName.isNotEmpty
                                            ? u.fullName[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF4B5563),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          u.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      if (u.isVerified) ...[
                                        const SizedBox(width: 5),
                                        const VerifiedBadge(size: 18),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 2,
                                    children: [
                                      if (u.username.isNotEmpty)
                                        Text(
                                          "@${u.username}",
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF4B5563),
                                          ),
                                        ),
                                      if (u.email.isNotEmpty)
                                        Text(
                                          u.email,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _buildUserStatusPill(u.isSuspended),
                                      if (u.role.isNotEmpty)
                                        _buildUserRolePill(u.role),
                                      if (u.followerCount != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEFF6FF),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFFBFDBFE),
                                            ),
                                          ),
                                          child: Text(
                                            "${u.followerCount} followers",
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1D4ED8),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: "Close",
                              onPressed: () => Navigator.pop(dialogCtx),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: Color(0xFF6B7280),
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                  color: Color(0xFFE5E7EB),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: Color(0xFFE5E7EB)),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (u.id.isNotEmpty)
                              Material(
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: const BorderSide(
                                    color: Color(0xFFE5E7EB),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: u.id),
                                    );
                                    Fluttertoast.showToast(
                                      msg: "User ID copied",
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "ID: ${_shortReportId(u.id)}",
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF4B5563),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.copy_rounded,
                                          size: 13,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (u.id.isNotEmpty)
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(dialogCtx);
                                  context.push(AppRoutes.profilePath(u.id));
                                },
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 14,
                                ),
                                label: const Text(
                                  "View Profile",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primaryColor,
                                  backgroundColor: const Color(0xFFFFF0F6),
                                  side: BorderSide(
                                    color: primaryColor.withValues(alpha: 0.3),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (u.isSuspended &&
                            (u.suspendedReason.isNotEmpty ||
                                u.suspendedUntilFormatted.isNotEmpty)) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (u.suspendedReason.isNotEmpty)
                                  Text(
                                    "Suspension Reason: ${u.suspendedReason}",
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF991B1B),
                                    ),
                                  ),
                                if (u.suspendedUntilFormatted.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    "Until: ${u.suspendedUntilFormatted}",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    "MANAGE ACTIONS",
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isTwoCol = constraints.maxWidth >= 380;
                      final cardWidth = isTwoCol
                          ? (constraints.maxWidth - 12) / 2
                          : constraints.maxWidth;

                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: cardWidth,
                            child: _buildManageActionTile(
                              title: "Edit Credentials",
                              subtitle: "Update email, @username, or password",
                              icon: Icons.key_rounded,
                              accentColor: const Color(0xFF4F46E5),
                              softBg: const Color(0xFFEEF2FF),
                              onTap: () {
                                Navigator.pop(dialogCtx);
                                _showEditCredentialsDialog(
                                  userId: u.id,
                                  userName: u.fullName,
                                  currentUsername: u.username,
                                  currentEmail: u.email,
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _buildManageActionTile(
                              title: "Add Followers",
                              subtitle: "Boost followers count (1 – 10,000)",
                              icon: Icons.person_add_alt_1_rounded,
                              accentColor: const Color(0xFF2563EB),
                              softBg: const Color(0xFFEFF6FF),
                              onTap: () {
                                Navigator.pop(dialogCtx);
                                _showAddFollowersDialog(
                                  userId: u.id,
                                  userName: u.fullName,
                                  currentFollowers: u.followerCount,
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _buildManageActionTile(
                              title: "Add Profile Views",
                              subtitle: "Add manual views to this profile",
                              icon: Icons.visibility_rounded,
                              accentColor: const Color(0xFF0D9488),
                              softBg: const Color(0xFFF0FDFA),
                              onTap: () {
                                Navigator.pop(dialogCtx);
                                _showAddProfileViewsDialog(
                                  userId: u.id,
                                  userName: u.fullName,
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: u.isSuspended
                                ? _buildManageActionTile(
                                    title: "Unsuspend Account",
                                    subtitle:
                                        "Reactivate & restore sign-in access",
                                    icon: Icons.lock_open_rounded,
                                    accentColor: const Color(0xFF16A34A),
                                    softBg: const Color(0xFFF0FDF4),
                                    onTap: () {
                                      Navigator.pop(dialogCtx);
                                      _confirmUnsuspendUser(
                                        userId: u.id,
                                        userName: u.fullName,
                                      );
                                    },
                                  )
                                : _buildManageActionTile(
                                    title: "Suspend Account",
                                    subtitle:
                                        "Block access with reason & duration",
                                    icon: Icons.block_rounded,
                                    accentColor: const Color(0xFFDC2626),
                                    softBg: const Color(0xFFFEF2F2),
                                    onTap: () {
                                      Navigator.pop(dialogCtx);
                                      _showQuickSuspendUserDialog(
                                        userId: u.id,
                                        userName: u.fullName,
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildManageActionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color softBg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accentColor.withValues(alpha: 0.22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: softBg.withValues(alpha: 0.7),
        splashColor: accentColor.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: accentColor, size: 20),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: accentColor.withValues(alpha: 0.7),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserStatusPill(bool isSuspended) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSuspended
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSuspended
              ? const Color(0xFFFCA5A5)
              : const Color(0xFF86EFAC),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSuspended
                ? Icons.block_rounded
                : Icons.check_circle_outline_rounded,
            size: 12,
            color: isSuspended
                ? const Color(0xFFB91C1C)
                : const Color(0xFF15803D),
          ),
          const SizedBox(width: 4),
          Text(
            isSuspended ? "SUSPENDED" : "ACTIVE",
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: isSuspended
                  ? const Color(0xFFB91C1C)
                  : const Color(0xFF15803D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserRolePill(String role) {
    final upper = role.toUpperCase();
    final isAdminRole = upper.contains('ADMIN');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAdminRole
            ? const Color(0xFFF3E8FF)
            : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAdminRole
              ? const Color(0xFFD8B4FE)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Text(
        upper,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: isAdminRole
              ? const Color(0xFF7E22CE)
              : const Color(0xFF4B5563),
        ),
      ),
    );
  }

  Widget _buildUserManagementSection() {
    final allUsers = _adminUsers
        .whereType<Map>()
        .map((e) => _parseAdminUser(Map<String, dynamic>.from(e)))
        .toList();

    final realUsers = allUsers.where((u) => !u.isSystemUser).toList();
    final systemUsers = allUsers.where((u) => u.isSystemUser).toList();

    final effectiveFilter =
        (_userStatusFilter == 'system' && systemUsers.isEmpty)
            ? 'all'
            : _userStatusFilter;

    final suspendedCount = realUsers.where((u) => u.isSuspended).length;
    final activeCount = realUsers.where((u) => !u.isSuspended).length;
    final verifiedCount = realUsers.where((u) => u.isVerified).length;

    final query = _userSearchQuery.trim().toLowerCase();
    final baseList = effectiveFilter == 'system' ? systemUsers : realUsers;

    final filteredUsers = baseList.where((u) {
      if (effectiveFilter == 'suspended' && !u.isSuspended) return false;
      if (effectiveFilter == 'active' && u.isSuspended) return false;
      if (effectiveFilter == 'verified' && !u.isVerified) return false;
      if (query.isNotEmpty) {
        final haystack =
            '${u.fullName} ${u.username} ${u.email} ${u.id}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Users Directory",
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        "Click any user to manage credentials, followers, profile views, or suspension",
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Text(
                    "${filteredUsers.length} of ${baseList.length} ${effectiveFilter == 'system' ? 'system bots' : 'users'}",
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF4B5563),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: _userSearchCtrl,
                    onChanged: (v) => setState(() => _userSearchQuery = v),
                    decoration: InputDecoration(
                      hintText: "Search name, @username, email...",
                      hintStyle: const TextStyle(fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      suffixIcon: _userSearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                _userSearchCtrl.clear();
                                setState(() => _userSearchQuery = '');
                              },
                            )
                          : null,
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: primaryColor),
                      ),
                    ),
                  ),
                ),
                ChoiceChip(
                  label: Text("All (${realUsers.length})"),
                  selected: effectiveFilter == 'all',
                  selectedColor: const Color(0xFFFFF0F6),
                  side: BorderSide(
                    color: effectiveFilter == 'all'
                        ? primaryColor.withValues(alpha: 0.4)
                        : const Color(0xFFE5E7EB),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: effectiveFilter == 'all'
                        ? primaryColor
                        : const Color(0xFF374151),
                  ),
                  onSelected: (_) =>
                      setState(() => _userStatusFilter = 'all'),
                ),
                ChoiceChip(
                  label: Text("Active ($activeCount)"),
                  selected: effectiveFilter == 'active',
                  selectedColor: const Color(0xFFDCFCE7),
                  side: BorderSide(
                    color: effectiveFilter == 'active'
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFFE5E7EB),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: effectiveFilter == 'active'
                        ? const Color(0xFF15803D)
                        : const Color(0xFF374151),
                  ),
                  onSelected: (_) =>
                      setState(() => _userStatusFilter = 'active'),
                ),
                ChoiceChip(
                  label: Text("Suspended ($suspendedCount)"),
                  selected: effectiveFilter == 'suspended',
                  selectedColor: const Color(0xFFFEE2E2),
                  side: BorderSide(
                    color: effectiveFilter == 'suspended'
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFE5E7EB),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: effectiveFilter == 'suspended'
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFF374151),
                  ),
                  onSelected: (_) =>
                      setState(() => _userStatusFilter = 'suspended'),
                ),
                ChoiceChip(
                  label: Text("Verified ($verifiedCount)"),
                  selected: effectiveFilter == 'verified',
                  selectedColor: const Color(0xFFFFF0F6),
                  side: BorderSide(
                    color: effectiveFilter == 'verified'
                        ? primaryColor.withValues(alpha: 0.4)
                        : const Color(0xFFE5E7EB),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: effectiveFilter == 'verified'
                        ? primaryColor
                        : const Color(0xFF374151),
                  ),
                  onSelected: (_) =>
                      setState(() => _userStatusFilter = 'verified'),
                ),
                if (systemUsers.isNotEmpty)
                  ChoiceChip(
                    label: Text("System Bots (${systemUsers.length})"),
                    selected: effectiveFilter == 'system',
                    selectedColor: const Color(0xFFF3F4F6),
                    side: BorderSide(
                      color: effectiveFilter == 'system'
                          ? const Color(0xFF9CA3AF)
                          : const Color(0xFFE5E7EB),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: effectiveFilter == 'system'
                          ? const Color(0xFF111827)
                          : const Color(0xFF6B7280),
                    ),
                    onSelected: (_) =>
                        setState(() => _userStatusFilter = 'system'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: Color(0xFFE5E7EB)),
            if (filteredUsers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 36,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        allUsers.isEmpty
                            ? "No users loaded yet."
                            : "No users match your search or filter.",
                        style: TextStyle(color: Colors.grey[600], fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 14),
                itemCount: filteredUsers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final u = filteredUsers[index];
                  return Material(
                    color: u.isSuspended
                        ? const Color(0xFFFFFBFB)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: u.isSuspended
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: u.id.isEmpty ? null : () => _showManageUserModal(u),
                      hoverColor: u.isSuspended
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFFFF7FB),
                      splashColor: primaryColor.withValues(alpha: 0.08),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 23,
                                  backgroundColor: const Color(0xFFF3F4F6),
                                  backgroundImage: u.profilePicture.isNotEmpty
                                      ? NetworkImage(u.profilePicture)
                                      : null,
                                  child: u.profilePicture.isEmpty
                                      ? Text(
                                          u.fullName.isNotEmpty
                                              ? u.fullName[0].toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF6B7280),
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 5,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                u.fullName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  color: Color(0xFF111827),
                                                ),
                                              ),
                                              if (u.isVerified) ...[
                                                const SizedBox(width: 4),
                                                const VerifiedBadge(size: 16),
                                              ],
                                            ],
                                          ),
                                          _buildUserStatusPill(u.isSuspended),
                                          if (u.role.isNotEmpty)
                                            _buildUserRolePill(u.role),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 3,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (u.username.isNotEmpty)
                                            Text(
                                              "@${u.username}",
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Color(0xFF4B5563),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          if (u.email.isNotEmpty)
                                            Text(
                                              u.email,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                          if (u.followerCount != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEFF6FF),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                "${u.followerCount} followers",
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1D4ED8),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (u.id.isNotEmpty) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF0F6),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color:
                                            primaryColor.withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "Manage",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: primaryColor,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: primaryColor,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (u.isSuspended &&
                                (u.suspendedReason.isNotEmpty ||
                                    u.suspendedUntilFormatted.isNotEmpty)) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Wrap(
                                  spacing: 16,
                                  runSpacing: 4,
                                  children: [
                                    if (u.suspendedReason.isNotEmpty)
                                      Text(
                                        "Reason: ${u.suspendedReason}",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF991B1B),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    if (u.suspendedUntilFormatted.isNotEmpty)
                                      Text(
                                        "Until: ${u.suspendedUntilFormatted}",
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 5. PRODUCTS SECTION (REAL DATA)
  // =========================================================================
  Widget _buildProductsSection() {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Rejected Products", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text("${_products.length} products", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          if (_products.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36.0),
              child: Center(
                child: Text(
                  _errorMessage != null ? "Could not fetch rejected products." : "No rejected products found.",
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _products.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE5E7EB)),
              itemBuilder: (context, index) {
                final prod = _products[index] as Map<String, dynamic>;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepOrange.withValues(alpha: 0.1),
                    child: const Icon(Icons.shopping_bag_outlined, color: Colors.deepOrange, size: 20),
                  ),
                  title: Text(prod['title']?.toString() ?? prod['name']?.toString() ?? 'Product $index',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Text("Category: ${prod['category'] ?? 'Marketplace'} • Status: ${prod['status'] ?? 'rejected'}",
                      style: const TextStyle(fontSize: 11)),
                );
              },
            ),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. ROLES SECTION (CREATE REAL ROLE)
  // =========================================================================
  Widget _buildRolesSection() {
    final roleNameCtrl = TextEditingController();
    bool isActiveRole = true;

    return StatefulBuilder(
      builder: (context, setRoleState) {
        return Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 480,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.security, color: Colors.purple, size: 20),
                      SizedBox(width: 8),
                      Text("Create System Role", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: roleNameCtrl,
                    decoration: const InputDecoration(
                      labelText: "Role Name",
                      hintText: "e.g. content_moderator",
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Is Active", style: TextStyle(fontSize: 13)),
                    subtitle: const Text("Enable this role immediately", style: TextStyle(fontSize: 11)),
                    value: isActiveRole,
                    activeTrackColor: purpleColor,
                    onChanged: (val) => setRoleState(() => isActiveRole = val),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purpleColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () async {
                      if (roleNameCtrl.text.isEmpty) {
                        Fluttertoast.showToast(msg: "Please enter role name");
                        return;
                      }
                      final token = await _getToken();
                      if (token == null) return;
                      try {
                        await getIt<ApiClient>().adminCreateRole(
                          accessToken: token,
                          name: roleNameCtrl.text,
                          isActive: isActiveRole,
                        );
                        Fluttertoast.showToast(msg: "Role '${roleNameCtrl.text}' created!");
                        roleNameCtrl.clear();
                      } catch (e) {
                        Fluttertoast.showToast(msg: "Failed: $e");
                      }
                    },
                    child: const Text("Create Role"),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================================================================
  // 7. OVERVIEW SECTION (REAL METRICS)
  // =========================================================================
  Widget _buildOverviewSection() {
    final pendingVerifications = _verificationRequests
        .whereType<Map>()
        .where((r) => _normalizeVerificationStatus(r['status']) == 'pending')
        .length;
    final approvedVerifications = _verificationRequests
        .whereType<Map>()
        .where((r) => _normalizeVerificationStatus(r['status']) == 'approved')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard(
              icon: Icons.rate_review_outlined,
              title: "Review Reports",
              value: "${_reviewReports.length}",
              trend: "Review activity",
              color: purpleColor,
            ),
            _buildStatCard(
              icon: Icons.report_problem_outlined,
              title: "User Reports",
              value: "${_userReports.length}",
              trend: "User safety",
              color: Colors.orange,
            ),
            _buildStatCard(
              icon: Icons.verified_user_outlined,
              title: "Pending Verifications",
              value: "$pendingVerifications",
              trend: approvedVerifications > 0
                  ? "$approvedVerifications approved • ${_verificationRequests.length} total"
                  : "Verification queue",
              color: Colors.blue,
            ),
            _buildStatCard(
              icon: Icons.shopping_bag_outlined,
              title: "Rejected Products",
              value: "${_products.length}",
              trend: "Product moderation",
              color: Colors.deepOrange,
            ),
          ],
        ),
        const SizedBox(height: 24),

        const Text("Quick Navigation", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildQuickNavTile("Review Reports", Icons.rate_review_outlined, purpleColor, 'Review Reports'),
            _buildQuickNavTile("Profile Verification", Icons.verified_user_outlined, Colors.blue, 'Profile Verification'),
            _buildQuickNavTile("User Reports", Icons.report_outlined, Colors.orange, 'User Reports'),
            _buildQuickNavTile("User Management", Icons.manage_accounts_outlined, Colors.teal, 'User Management'),
            _buildQuickNavTile("Rejected Products", Icons.shopping_bag_outlined, Colors.deepOrange, 'Products'),
            _buildQuickNavTile("Role Management", Icons.security_outlined, Colors.purple, 'Roles'),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickNavTile(String title, IconData icon, Color color, String targetSection) {
    return InkWell(
      onTap: () => SuperAdminState.activeSection.value = targetSection,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 210,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String trend,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(color: Colors.grey[700], fontSize: 12, fontWeight: FontWeight.w500)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 2),
              Text(trend, style: TextStyle(color: Colors.grey[500], fontSize: 10), overflow: TextOverflow.ellipsis),
            ],
          ),
        ],
      ),
    );
  }
}
