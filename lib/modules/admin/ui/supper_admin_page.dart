import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';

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

  // Search & filter
  String _searchQuery = "";
  String _selectedStatusFilter = "All Status";

  // Data lists - REAL DATA ONLY
  bool _isLoading = false;
  String? _errorMessage;
  int? _errorStatusCode;
  List<dynamic> _reviewReports = [];
  List<dynamic> _userReports = [];
  List<dynamic> _verificationRequests = [];
  final Map<String, ProfileModel> _verificationProfiles = {};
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
      } else if (section == 'User Reports') {
        final res = await api.adminGetReports(token);
        _userReports = _extractList(res);
      } else if (section == 'Profile Verification') {
        final res = await api.adminGetAllProfileVerificationRequests(token);
        _verificationRequests = _extractList(res);
        await _loadVerificationProfiles(token, _verificationRequests);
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
    _products = [];
    _verificationProfiles.clear();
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

  Widget _buildApiBanner(String section) {
    List<Widget> badges = [];
    if (section == 'Review Reports') {
      badges = [
        _buildMethodBadge("GET", "/admin/support/review-reports", Colors.green),
        _buildMethodBadge("GET", "/admin/support/review-reports/:reportId", Colors.green),
        _buildMethodBadge("PUT", "/admin/support/review-reports/:reportId", purpleColor),
      ];
    } else if (section == 'Profile Verification') {
      badges = [
        _buildMethodBadge("GET", "/admin/profile-verification-requests", Colors.green),
        _buildMethodBadge("POST", "/admin/verification/:id", Colors.blue),
        _buildMethodBadge("POST", "/admin/verification-rejection/:id", Colors.orange),
      ];
    } else if (section == 'User Reports') {
      badges = [
        _buildMethodBadge("GET", "/admin/reports", Colors.green),
        _buildMethodBadge("PUT", "/admin/reports/:id/status", purpleColor),
        _buildMethodBadge("DELETE", "/admin/reports/:id", Colors.red),
      ];
    } else if (section == 'User Management') {
      badges = [
        _buildMethodBadge("PUT", "/admin/users/:userID/suspend", purpleColor),
        _buildMethodBadge("PUT", "/admin/users/:userID/unsuspend", purpleColor),
        _buildMethodBadge("PUT", "/admin/users/:userID", purpleColor),
        _buildMethodBadge("POST", "/admin/users/:userID/followers", Colors.blue),
        _buildMethodBadge("POST", "/admin/profiles/:profileID/views/manual", Colors.blue),
      ];
    } else if (section == 'Products') {
      badges = [
        _buildMethodBadge("GET", "/admin/products?status=rejected", Colors.green),
      ];
    } else if (section == 'Roles') {
      badges = [
        _buildMethodBadge("POST", "/admin/roles/create", Colors.blue),
      ];
    } else {
      badges = [
        _buildMethodBadge("GET", "/admin/*", Colors.indigo),
      ];
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.hub_outlined, size: 15, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                "Endpoints",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700]),
              ),
            ],
          ),
          Container(width: 1, height: 14, color: const Color(0xFFE5E7EB)),
          ...badges,
        ],
      ),
    );
  }

  Widget _buildMethodBadge(String method, String endpoint, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            method,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color),
          ),
          const SizedBox(width: 5),
          Text(
            endpoint,
            style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: Colors.grey[800]),
          ),
        ],
      ),
    );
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
  Widget _buildReviewReportsSection() {
    final filtered = _reviewReports.where((item) {
      if (item is! Map) return false;
      final id = (item['id'] ?? item['ID'] ?? item['_id'] ?? '').toString();
      final profile = (item['reported_profile'] ?? item['reported_user'] ?? item['username'] ?? item['user_id'] ?? '').toString();
      final reason = (item['reason'] ?? item['Reason'] ?? item['description'] ?? '').toString();
      final text = "$id $profile $reason".toLowerCase();
      final matchQuery = _searchQuery.isEmpty || text.contains(_searchQuery.toLowerCase());
      final status = (item['status'] ?? item['Status'] ?? 'Pending').toString();
      final matchStatus = _selectedStatusFilter == "All Status" ||
          status.toLowerCase() == _selectedStatusFilter.toLowerCase();
      return matchQuery && matchStatus;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool showSidePanel = _selectedReviewReport != null && constraints.maxWidth >= 950;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Table Section
            Expanded(
              flex: showSidePanel ? 7 : 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search & Filter Bar
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: TextField(
                            onChanged: (val) => setState(() => _searchQuery = val),
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search, size: 18, color: Colors.grey),
                              hintText: "Search reports by ID, profile or reason...",
                              hintStyle: TextStyle(fontSize: 12, color: Colors.grey),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedStatusFilter,
                            items: const [
                              DropdownMenuItem(value: "All Status", child: Text("All Status", style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: "Pending", child: Text("Pending", style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: "In Review", child: Text("In Review", style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: "Resolved", child: Text("Resolved", style: TextStyle(fontSize: 12))),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedStatusFilter = val);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Data Table with Horizontal Scroll (NEVER OVERFLOWS)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: filtered.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(36.0),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.inbox_outlined, size: 36, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text(
                                    _errorMessage != null
                                        ? "No live data available (API returned ${_errorStatusCode ?? 'error'})."
                                        : "No review reports to display.",
                                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: 780,
                              child: Column(
                                children: [
                                  // Header Row
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF9FAFB),
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                                    ),
                                    child: const Row(
                                      children: [
                                        SizedBox(width: 90, child: Text("Report ID", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                        SizedBox(width: 140, child: Text("Reported Profile", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                        SizedBox(width: 220, child: Text("Reason", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                        SizedBox(width: 130, child: Text("Submitted", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                        SizedBox(width: 100, child: Text("Status", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                        SizedBox(width: 100, child: Text("Action", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54))),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1, color: Color(0xFFE5E7EB)),

                                  // Rows
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE5E7EB)),
                                    itemBuilder: (context, index) {
                                      final item = filtered[index] as Map<String, dynamic>;
                                      final id = (item['id'] ?? item['ID'] ?? item['_id'] ?? 'RPT-$index').toString();
                                      final profile = (item['reported_profile'] ?? item['reported_user'] ?? item['user_id'] ?? item['username'] ?? 'User').toString();
                                      final reason = (item['reason'] ?? item['Reason'] ?? item['description'] ?? 'N/A').toString();
                                      final submitted = (item['submitted'] ?? item['created_at'] ?? item['CreatedAt'] ?? 'Recent').toString();
                                      final status = (item['status'] ?? item['Status'] ?? 'Pending').toString();
                                      final isSelected = _selectedReviewReport?['id'] == id;

                                      return InkWell(
                                        onTap: () => setState(() => _selectedReviewReport = item),
                                        child: Container(
                                          color: isSelected ? const Color(0xFFFAF5FF) : Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 90,
                                                child: Text(id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis),
                                              ),
                                              SizedBox(
                                                width: 140,
                                                child: Row(
                                                  children: [
                                                    CircleAvatar(
                                                      radius: 10,
                                                      backgroundColor: purpleColor.withValues(alpha: 0.15),
                                                      child: Icon(Icons.person, size: 12, color: purpleColor),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(profile, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              SizedBox(
                                                width: 220,
                                                child: Text(reason, style: TextStyle(fontSize: 12, color: Colors.grey[800]), overflow: TextOverflow.ellipsis),
                                              ),
                                              SizedBox(
                                                width: 130,
                                                child: Text(submitted, style: TextStyle(fontSize: 11, color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
                                              ),
                                              SizedBox(
                                                width: 100,
                                                child: _buildStatusPill(status),
                                              ),
                                              SizedBox(
                                                width: 100,
                                                child: InkWell(
                                                  onTap: () => setState(() => _selectedReviewReport = item),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text("View details", style: TextStyle(fontSize: 11, color: purpleColor, fontWeight: FontWeight.w600)),
                                                      Icon(Icons.chevron_right, size: 14, color: purpleColor),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),

                  // If narrow screen and report is selected, show details card below
                  if (_selectedReviewReport != null && !showSidePanel) ...[
                    const SizedBox(height: 16),
                    _buildReportDetailsCard(),
                  ],
                ],
              ),
            ),

            // Right Detail Side Panel (When wide)
            if (showSidePanel) ...[
              const SizedBox(width: 20),
              Expanded(
                flex: 4,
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 5, height: 5, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              status,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: dot),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportDetailsCard() {
    final report = _selectedReviewReport;
    if (report == null) return const SizedBox.shrink();

    final id = (report['id'] ?? report['ID'] ?? report['_id'] ?? '').toString();
    final profile = (report['reported_profile'] ?? report['reported_user'] ?? report['user_id'] ?? report['username'] ?? 'User').toString();
    final reason = (report['reason'] ?? report['Reason'] ?? 'N/A').toString();
    final description = (report['description'] ?? report['notes'] ?? report['Notes'] ?? 'No description provided.').toString();

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Report Details",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: purpleColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  id,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: purpleColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Reported Profile
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.person_outline, size: 18, color: purpleColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Reported Profile", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    const SizedBox(height: 2),
                    Text(profile, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Reason
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 18, color: Colors.redAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Reason", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    const SizedBox(height: 2),
                    Text(reason, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Description
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.article_outlined, size: 18, color: Colors.indigo),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Description", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                    const SizedBox(height: 2),
                    Text(description, style: TextStyle(fontSize: 12, color: Colors.grey[800], height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _showConfirmActionDialog(report),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purpleColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text("Take Action", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => setState(() => _selectedReviewReport = null),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text("Close", style: TextStyle(color: Colors.black87, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showConfirmActionDialog(Map<String, dynamic> report) {
    final id = (report['id'] ?? report['ID'] ?? report['_id'] ?? '').toString();
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Container(
            width: 420,
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Confirm Action", style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  "Are you sure you want to submit this action for report $id?",
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      const Text("Action ", style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(color: purpleColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
                        child: Text("PUT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: purpleColor)),
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          "Update review report",
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel", style: TextStyle(color: Colors.black87)),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final token = await _getToken();
                        if (token == null) return;
                        try {
                          await getIt<ApiClient>().adminTakeActionOnReviewReport(
                            accessToken: token,
                            reportId: id,
                            data: {
                              "status": "resolved",
                              "action_taken": "yes",
                              "notes": "Action taken by admin",
                            },
                          );
                          Fluttertoast.showToast(msg: "Action submitted successfully!");
                          _loadSectionData();
                        } catch (e) {
                          Fluttertoast.showToast(msg: "Failed: $e");
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: purpleColor, foregroundColor: Colors.white),
                      child: const Text("Confirm Action"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================================================
  // 2. PROFILE VERIFICATION SECTION (REAL DATA)
  // =========================================================================
  Widget _buildProfileVerificationSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Pending Verification Requests", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text("${_verificationRequests.length} records", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          if (_verificationRequests.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36.0),
              child: Center(
                child: Text(
                  _errorMessage != null ? "Could not load verification requests." : "No pending verification requests.",
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _verificationRequests.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE5E7EB)),
              itemBuilder: (context, index) {
                final req = Map<String, dynamic>.from(_verificationRequests[index] as Map);
                final id = (req['id'] ?? req['ID'] ?? req['_id'] ?? index.toString()).toString();
                final profileId = _verificationUserId(req);
                final profile = _verificationProfiles[profileId];
                final applicant = req['User'] is Map
                    ? Map<String, dynamic>.from(req['User'] as Map)
                    : (req['user'] is Map ? Map<String, dynamic>.from(req['user'] as Map) : <String, dynamic>{});
                final name = (applicant['full_name'] ?? req['full_name'] ?? req['fullName'] ?? req['name'] ?? profile?.fullName ?? '').toString().trim();
                final username = (applicant['username'] ?? req['username'] ?? profile?.username ?? '').toString().trim();
                final displayName = name.isNotEmpty ? name : (username.isNotEmpty ? '@$username' : 'User details unavailable');
                final avatarUrl = (applicant['profile_picture'] ?? req['profile_picture'] ?? req['avatar_url'] ?? profile?.profilePicture ?? '').toString();
                final frontUrl = _normalizeVerificationUrl(req['document_front']);
                final backUrl = _normalizeVerificationUrl(req['document_back']);
                final selfieUrl = _normalizeVerificationUrl(req['selfie_url']);

                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withValues(alpha: 0.1),
                    backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl.isEmpty
                        ? const Icon(Icons.verified_user_outlined, color: Colors.blue, size: 20)
                        : null,
                  ),
                  title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Text(
                    '${username.isNotEmpty ? '@$username  â€¢  ' : ''}Request ID: $id  â€¢  Status: ${req['status'] ?? 'pending'}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check, size: 14),
                        label: const Text("Approve", style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: () async {
                          final token = await _getToken();
                          if (token == null) return;
                          try {
                            await getIt<ApiClient>().adminApproveProfileVerification(accessToken: token, id: id);
                            Fluttertoast.showToast(msg: "Verification approved!");
                            _loadSectionData();
                          } catch (e) {
                            Fluttertoast.showToast(msg: "Approve failed: $e");
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.close, size: 14, color: Colors.red),
                        label: const Text("Reject", style: TextStyle(color: Colors.red, fontSize: 12)),
                        onPressed: () async {
                          final token = await _getToken();
                          if (token == null) return;
                          try {
                            await getIt<ApiClient>().adminRejectProfileVerification(accessToken: token, id: id);
                            Fluttertoast.showToast(msg: "Verification rejected");
                            _loadSectionData();
                          } catch (e) {
                            Fluttertoast.showToast(msg: "Reject failed: $e");
                          }
                        },
                      ),
                    ],
                  ),
                ),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 10, runSpacing: 10, children: [
                    _buildVerificationImage('Document front', frontUrl),
                    _buildVerificationImage('Document back', backUrl),
                    _buildVerificationImage('Selfie', selfieUrl),
                  ])),
                  ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: const Text('Applicant profile details', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    children: [_buildVerificationProfileDetails(req, applicant, profile)],
                  ),
                ]);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildVerificationImage(String label, String url) {
    return InkWell(
      onTap: url.isEmpty ? null : () => showDialog<void>(
        context: context,
        builder: (context) => Dialog(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.all(12), child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
          Flexible(child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain,
            errorBuilder: (_, error, ___) {
              debugPrint('[Profile Verification] $label image failed: $url ($error)');
              return const Padding(padding: EdgeInsets.all(24), child: Text('Could not load image'));
            }))),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ])),
      ),
      child: Container(width: 130, height: 92, clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE5E7EB)), borderRadius: BorderRadius.circular(8)),
        child: url.isEmpty
            ? Center(child: Text('$label\nNot provided', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)))
            : Stack(fit: StackFit.expand, children: [
                Image.network(url, fit: BoxFit.cover, errorBuilder: (_, error, ___) {
                  debugPrint('[Profile Verification] $label image failed: $url ($error)');
                  return const Icon(Icons.broken_image_outlined);
                }),
                Align(alignment: Alignment.bottomCenter, child: Container(color: Colors.black54, padding: const EdgeInsets.all(4),
                    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)))),
              ]),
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
      'User ID': user['id'] ?? req['user_id'], 'Email': user['email'] ?? profile?.email,
      'Phone': user['phone'] ?? profile?.phone, 'Document type': req['document_type'],
      'Request status': req['status'], 'Rejection reason': req['rejection_reason'],
      'Date of birth': user['dob'], 'Gender': user['gender'],
      'City': user['city'] ?? profile?.city, 'Country': user['country'] ?? profile?.country,
      'Bio': user['bio'] ?? profile?.bio, 'About': user['about'] ?? profile?.about,
      'Family members': user['family_members'], 'Cover photo': user['cover_photo'],
      'Resume': user['resume'], 'Provider': user['provider'],
      'Relationship status': user['relationship_status'], 'Profile locked': user['is_profile_locked'],
      'Super admin': user['is_super_admin'], 'Active': user['is_active'], 'Verified': user['is_verified'],
      'Email verified': user['email_verified'], 'Suspended reason': user['suspended_reason'],
      'Suspended until': user['suspended_until'], 'Profile views': user['profile_views'],
      'Followers': user['follower_count'], 'Following': user['following_count'],
      'Review count': user['total_review_count'], 'Overall rating': user['overall_rating'],
      'User created': user['created_at'], 'User updated': user['updated_at'],
      'Request created': req['created_at'], 'Request updated': req['updated_at'],
    };
    final work = user['work_experience'];
    final education = user['education_details'];
    return Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ...values.entries.where((e) => e.value != null && e.value.toString().trim().isNotEmpty).map((e) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2), child: Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 12)))),
      if (work is List && work.isNotEmpty) ...[
        const SizedBox(height: 6), const Text('Work experience', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ...work.whereType<Map>().map((e) => Text('${e['role'] ?? ''} â€¢ ${e['company'] ?? ''} (${e['start_date'] ?? ''} â€“ ${e['end_date'] ?? ''})', style: const TextStyle(fontSize: 12))),
      ],
      if (education is List && education.isNotEmpty) ...[
        const SizedBox(height: 6), const Text('Education', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ...education.whereType<Map>().map((e) => Text('${e['school'] ?? ''}${(e['college'] ?? '').toString().isNotEmpty ? ' â€¢ ${e['college']}' : ''} (${e['start_date'] ?? ''} â€“ ${e['end_date'] ?? ''})', style: const TextStyle(fontSize: 12))),
      ],
    ]));
  }

  // =========================================================================
  // 3. USER REPORTS SECTION (REAL DATA)
  // =========================================================================
  Widget _buildUserReportsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("User Reports & Moderation", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text("${_userReports.length} reports", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          if (_userReports.isEmpty)
            Padding(
              padding: const EdgeInsets.all(36.0),
              child: Center(
                child: Text(
                  _errorMessage != null ? "Could not load user reports." : "No user reports in database.",
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _userReports.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE5E7EB)),
              itemBuilder: (context, index) {
                final rep = Map<String, dynamic>.from(_userReports[index] as Map);
                final id = (rep['ID'] ?? rep['id'] ?? rep['_id'] ?? 'REP-$index').toString();
                final reportedId = (rep['ReportedProfileID'] ?? rep['reported_profile_id'] ?? rep['reported_user'] ?? '').toString();
                final reporterId = (rep['ReporterID'] ?? rep['reporter_id'] ?? rep['user_id'] ?? '').toString();
                final reason = (rep['Reason'] ?? rep['reason'] ?? 'Other').toString();
                final status = (rep['Status'] ?? rep['status'] ?? 'pending').toString();
                final description = (rep['Description'] ?? rep['description'] ?? '').toString().trim();
                final shortId = id.length > 12 ? '${id.substring(0, 8)}...${id.substring(id.length - 4)}' : id;
                final statusColor = status.toLowerCase() == 'done' || status.toLowerCase() == 'resolved'
                    ? Colors.green : (status.toLowerCase() == 'rejected' ? Colors.red : Colors.orange);

                return Card(
                  elevation: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE7E9EF))),
                  child: ListTile(
                  isThreeLine: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.withValues(alpha: 0.1),
                    child: const Icon(Icons.flag_outlined, color: Colors.orange, size: 20),
                  ),
                  title: Row(children: [
                    Expanded(child: Text("${_formatReportReason(reason)}  |  #$shortId", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: statusColor.withValues(alpha: .10), borderRadius: BorderRadius.circular(20)),
                      child: Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold))),
                  ]),
                  subtitle: Text("${description.isNotEmpty ? "$description\n" : ""}Target: ${_shortReportId(reportedId)}  |  Reporter: ${_shortReportId(reporterId)}", maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, height: 1.4)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'View report details',
                        icon: const Icon(Icons.open_in_new, size: 18, color: Colors.blueGrey),
                        onPressed: () => _showReportDetails(rep),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: purpleColor, foregroundColor: Colors.white),
                        onPressed: () => _showUpdateReportStatusDialog(id),
                        child: const Text("Update Status", style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () async {
                          final token = await _getToken();
                          if (token == null) return;
                          try {
                            await getIt<ApiClient>().adminDeleteReport(accessToken: token, reportId: id);
                            Fluttertoast.showToast(msg: "Report deleted");
                            _loadSectionData();
                          } catch (e) {
                            Fluttertoast.showToast(msg: "Delete failed: $e");
                          }
                        },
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
    final fields = <String, dynamic>{
      'Report ID': report['ID'] ?? report['id'] ?? report['_id'],
      'Reason': report['Reason'] ?? report['reason'],
      'Description': report['Description'] ?? report['description'],
      'Status': report['Status'] ?? report['status'],
      'Reported profile ID': report['ReportedProfileID'] ?? report['reported_profile_id'],
      'Reporter ID': report['ReporterID'] ?? report['reporter_id'],
      'Created': report['CreatedAt'] ?? report['created_at'],
      'Updated': report['UpdatedAt'] ?? report['updated_at'],
      'Evidence': report['Evidence'] ?? report['evidence'],
    };
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report details'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: fields.entries
                  .where((entry) => entry.value != null && entry.value.toString().trim().isNotEmpty)
                  .map((entry) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: SelectableText('${entry.key}: ${entry.value}', style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  void _showUpdateReportStatusDialog(String reportId) {
    final statusCtrl = TextEditingController(text: "done");
    final actionCtrl = TextEditingController(text: "yes");
    final notesCtrl = TextEditingController(text: "Moderation action taken");

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text("Update Report Status ($reportId)", style: const TextStyle(fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: statusCtrl, decoration: const InputDecoration(labelText: "Status (e.g. done)", isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: actionCtrl, decoration: const InputDecoration(labelText: "Action Taken (e.g. yes)", isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: "Notes", isDense: true)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: purpleColor, foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                final token = await _getToken();
                if (token == null) return;
                try {
                  await getIt<ApiClient>().adminUpdateReportStatus(
                    accessToken: token,
                    reportId: reportId,
                    status: statusCtrl.text,
                    actionTaken: actionCtrl.text,
                    notes: notesCtrl.text,
                  );
                  Fluttertoast.showToast(msg: "Report status updated!");
                  _loadSectionData();
                } catch (e) {
                  Fluttertoast.showToast(msg: "Update failed: $e");
                }
              },
              child: const Text("Submit"),
            ),
          ],
        );
      },
    );
  }

  // =========================================================================
  // 4. USER MANAGEMENT SECTION (REAL API FORMS)
  // =========================================================================
  Widget _buildUserManagementSection() {
    return Wrap(
      spacing: 18,
      runSpacing: 18,
      children: [
        _buildActionCard(
          title: "Suspend / Unsuspend User",
          icon: Icons.block,
          color: Colors.redAccent,
          content: _SuspendUserForm(onSuccess: _loadSectionData),
        ),
        _buildActionCard(
          title: "Update User Credentials",
          icon: Icons.key_outlined,
          color: Colors.indigo,
          content: _UpdateCredentialsForm(),
        ),
        _buildActionCard(
          title: "Add Followers to User",
          icon: Icons.person_add_alt_1_outlined,
          color: Colors.blue,
          content: _AddFollowersForm(),
        ),
        _buildActionCard(
          title: "Manual Add Profile Views",
          icon: Icons.visibility_outlined,
          color: Colors.teal,
          content: _ManualProfileViewsForm(),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget content,
  }) {
    return Container(
      width: 440,
      padding: const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 14),
          content,
        ],
      ),
    );
  }

  // =========================================================================
  // 5. PRODUCTS SECTION (REAL DATA)
  // =========================================================================
  Widget _buildProductsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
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
                  subtitle: Text("Category: ${prod['category'] ?? 'Marketplace'} â€¢ Status: ${prod['status'] ?? 'rejected'}",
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
        return Container(
          width: 480,
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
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
        );
      },
    );
  }

  // =========================================================================
  // 7. OVERVIEW SECTION (REAL METRICS)
  // =========================================================================
  Widget _buildOverviewSection() {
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
              value: "${_verificationRequests.length}",
              trend: "Verification queue",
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

  // =========================================================================
  // FOOTER: API MAPPING
  // =========================================================================
  Widget _buildApiMappingFooter(String section) {
    List<Widget> badges = [];
    if (section == 'Review Reports') {
      badges = [
        _buildFooterEndpointBadge("GET", "/admin/support/review-reports", "List reports", Colors.green),
        _buildFooterEndpointBadge("GET", "/admin/support/review-reports/:reportId", "Details", Colors.green),
        _buildFooterEndpointBadge("PUT", "/admin/support/review-reports/:reportId", "Action", purpleColor),
      ];
    } else if (section == 'Profile Verification') {
      badges = [
        _buildFooterEndpointBadge("GET", "/admin/profile-verification-requests", "Fetch requests", Colors.green),
        _buildFooterEndpointBadge("POST", "/admin/verification/:id", "Approve", Colors.blue),
        _buildFooterEndpointBadge("POST", "/admin/verification-rejection/:id", "Reject", Colors.orange),
      ];
    } else if (section == 'User Reports') {
      badges = [
        _buildFooterEndpointBadge("GET", "/admin/reports", "List reports", Colors.green),
        _buildFooterEndpointBadge("PUT", "/admin/reports/:id/status", "Update status", purpleColor),
        _buildFooterEndpointBadge("DELETE", "/admin/reports/:id", "Delete report", Colors.red),
      ];
    } else if (section == 'User Management') {
      badges = [
        _buildFooterEndpointBadge("PUT", "/admin/users/:userID/suspend", "Suspend user", purpleColor),
        _buildFooterEndpointBadge("PUT", "/admin/users/:userID/unsuspend", "Unsuspend user", purpleColor),
        _buildFooterEndpointBadge("PUT", "/admin/users/:userID", "Update credentials", purpleColor),
        _buildFooterEndpointBadge("POST", "/admin/users/:userID/followers", "Add followers", Colors.blue),
        _buildFooterEndpointBadge("POST", "/admin/profiles/:profileID/views/manual", "Manual views", Colors.blue),
      ];
    } else if (section == 'Products') {
      badges = [
        _buildFooterEndpointBadge("GET", "/admin/products?status=rejected", "Filter rejected", Colors.green),
      ];
    } else if (section == 'Roles') {
      badges = [
        _buildFooterEndpointBadge("POST", "/admin/roles/create", "Create role", Colors.blue),
      ];
    } else {
      badges = [
        _buildFooterEndpointBadge("GET", "/admin/*", "Aggregated endpoints", Colors.indigo),
      ];
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            "API Mapping",
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          ...badges,
        ],
      ),
    );
  }

  Widget _buildFooterEndpointBadge(String method, String endpoint, String description, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            method,
            style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color),
          ),
        ),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(endpoint, style: const TextStyle(fontSize: 10, fontFamily: 'monospace', fontWeight: FontWeight.w600)),
            Text(description, style: TextStyle(fontSize: 9, color: Colors.grey[500])),
          ],
        ),
      ],
    );
  }
}

// =========================================================================
// SUB-FORMS FOR USER MANAGEMENT
// =========================================================================

class _SuspendUserForm extends StatefulWidget {
  final VoidCallback onSuccess;
  const _SuspendUserForm({required this.onSuccess});

  @override
  State<_SuspendUserForm> createState() => _SuspendUserFormState();
}

class _SuspendUserFormState extends State<_SuspendUserForm> {
  final _userIdCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController(text: "Violation of rules");
  final _untilCtrl = TextEditingController(text: "2026-12-31T23:59:59Z");

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _userIdCtrl,
          decoration: const InputDecoration(labelText: "User ID", hintText: "Enter user ID", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reasonCtrl,
          decoration: const InputDecoration(labelText: "Suspended Reason", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _untilCtrl,
          decoration: const InputDecoration(labelText: "Suspended Until (ISO)", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                onPressed: () async {
                  if (_userIdCtrl.text.isEmpty) {
                    Fluttertoast.showToast(msg: "Please enter user ID");
                    return;
                  }
                  final token = await getIt<AuthLocalDataSource>().getToken();
                  if (token == null) return;
                  try {
                    await getIt<ApiClient>().adminSuspendUser(
                      accessToken: token,
                      userId: _userIdCtrl.text,
                      suspendedReason: _reasonCtrl.text,
                      suspendedUntil: _untilCtrl.text,
                    );
                    Fluttertoast.showToast(msg: "User suspended successfully!");
                    widget.onSuccess();
                  } catch (e) {
                    Fluttertoast.showToast(msg: "Suspend failed: $e");
                  }
                },
                child: const Text("Suspend", style: TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                if (_userIdCtrl.text.isEmpty) {
                  Fluttertoast.showToast(msg: "Please enter user ID");
                  return;
                }
                final token = await getIt<AuthLocalDataSource>().getToken();
                if (token == null) return;
                try {
                  await getIt<ApiClient>().adminUnsuspendUser(
                    accessToken: token,
                    userId: _userIdCtrl.text,
                  );
                  Fluttertoast.showToast(msg: "User unsuspended successfully!");
                  widget.onSuccess();
                } catch (e) {
                  Fluttertoast.showToast(msg: "Unsuspend failed: $e");
                }
              },
              child: const Text("Unsuspend", style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }
}

class _UpdateCredentialsForm extends StatefulWidget {
  @override
  State<_UpdateCredentialsForm> createState() => _UpdateCredentialsFormState();
}

class _UpdateCredentialsFormState extends State<_UpdateCredentialsForm> {
  final _userIdCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _userIdCtrl,
          decoration: const InputDecoration(labelText: "User ID", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _usernameCtrl,
          decoration: const InputDecoration(labelText: "New Username", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordCtrl,
          decoration: const InputDecoration(labelText: "New Password (Optional)", border: OutlineInputBorder(), isDense: true),
          obscureText: true,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
            onPressed: () async {
              if (_userIdCtrl.text.isEmpty || _usernameCtrl.text.isEmpty) {
                Fluttertoast.showToast(msg: "User ID and Username are required");
                return;
              }
              final token = await getIt<AuthLocalDataSource>().getToken();
              if (token == null) return;
              try {
                await getIt<ApiClient>().adminUpdateUserCredentials(
                  accessToken: token,
                  userId: _userIdCtrl.text,
                  username: _usernameCtrl.text,
                  password: _passwordCtrl.text.isNotEmpty ? _passwordCtrl.text : null,
                );
                Fluttertoast.showToast(msg: "User credentials updated!");
              } catch (e) {
                Fluttertoast.showToast(msg: "Update failed: $e");
              }
            },
            child: const Text("Update Credentials", style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}

class _AddFollowersForm extends StatefulWidget {
  @override
  State<_AddFollowersForm> createState() => _AddFollowersFormState();
}

class _AddFollowersFormState extends State<_AddFollowersForm> {
  final _userIdCtrl = TextEditingController();
  final _countCtrl = TextEditingController(text: "10");

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _userIdCtrl,
          decoration: const InputDecoration(labelText: "Target User ID", hintText: "Enter user ID", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _countCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Followers Count", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            onPressed: () async {
              if (_userIdCtrl.text.trim().isEmpty) {
                Fluttertoast.showToast(msg: "User ID is required");
                return;
              }
              final count = int.tryParse(_countCtrl.text.trim()) ?? 0;
              if (count <= 0) {
                Fluttertoast.showToast(msg: "Please enter a valid followers count");
                return;
              }
              final token = await getIt<AuthLocalDataSource>().getToken();
              if (token == null) return;
              try {
                await getIt<ApiClient>().adminAddFollowers(
                  accessToken: token,
                  userId: _userIdCtrl.text.trim(),
                  count: count,
                );
                Fluttertoast.showToast(msg: "Added $count followers successfully!");
              } catch (e) {
                Fluttertoast.showToast(msg: "Add Followers failed: $e");
              }
            },
            child: const Text("Add Followers", style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}

class _ManualProfileViewsForm extends StatefulWidget {
  @override
  State<_ManualProfileViewsForm> createState() => _ManualProfileViewsFormState();
}

class _ManualProfileViewsFormState extends State<_ManualProfileViewsForm> {
  final _profileIdCtrl = TextEditingController();
  final _countCtrl = TextEditingController(text: "10");

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _profileIdCtrl,
          decoration: const InputDecoration(labelText: "Profile ID", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _countCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Views Count", border: OutlineInputBorder(), isDense: true),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () async {
              if (_profileIdCtrl.text.isEmpty) {
                Fluttertoast.showToast(msg: "Profile ID is required");
                return;
              }
              final count = int.tryParse(_countCtrl.text) ?? 10;
              final token = await getIt<AuthLocalDataSource>().getToken();
              if (token == null) return;
              try {
                await getIt<ApiClient>().adminManualAddProfileViewer(
                  accessToken: token,
                  profileId: _profileIdCtrl.text,
                  count: count,
                );
                Fluttertoast.showToast(msg: "Added $count profile views!");
              } catch (e) {
                Fluttertoast.showToast(msg: "Manual Views failed: $e");
              }
            },
            child: const Text("Add Profile Views", style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    );
  }
}
