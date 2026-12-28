import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_bloc.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_event.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_state.dart';
import 'package:limlit_new/modules/social/reports/domain/report_repository.dart';
import 'package:limlit_new/modules/social/reports/ui/report_user_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class ReportListPage extends StatelessWidget {
  const ReportListPage({super.key});

  static const Color _primaryColor = Color(0xFFF50083);
  static const String _zeroUuid = '00000000-0000-0000-0000-000000000000';

  String _cleanUuid(dynamic raw) {
    final value = (raw ?? '').toString().trim();
    if (value.isEmpty || value == _zeroUuid || value.toLowerCase() == 'null') {
      return '';
    }
    return value;
  }

  String _formatReason(dynamic raw) {
    final cleaned = (raw ?? 'other').toString().trim();
    if (cleaned.isEmpty) return 'Other';
    return cleaned
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'action_taken':
      case 'resolved':
      case 'done':
      case 'approved':
        return const Color(0xFF16A34A);
      case 'reviewed':
        return const Color(0xFF2563EB);
      case 'rejected':
      case 'dismissed':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFFD97706);
    }
  }

  String _formatStatusLabel(String status) {
    return status.replaceAll('_', ' ').toUpperCase();
  }

  ({
    String userId,
    String fullName,
    String username,
    String avatarUrl,
    bool isVerified,
  }) _extractReportedUser(dynamic report) {
    final userMap =
        report is Map && report['user'] is Map ? report['user'] as Map : null;
    final userIdFromUser = _cleanUuid(userMap?['id']);
    final fallbackProfileId = _cleanUuid(report?['reported_profile_id']);
    final resolvedUserId =
        userIdFromUser.isNotEmpty ? userIdFromUser : fallbackProfileId;

    final rawName = (userMap?['full_name'] ?? '').toString().trim();
    final rawUsername = (userMap?['username'] ?? '').toString().trim();
    final avatar = (userMap?['profile_picture'] ?? '').toString().trim();
    final isVerified = userMap?['is_verified'] == true;

    final displayName = rawName.isNotEmpty
        ? rawName
        : (rawUsername.isNotEmpty
            ? '@$rawUsername'
            : (resolvedUserId.isNotEmpty
                ? 'User (${resolvedUserId.length > 8 ? resolvedUserId.substring(0, 8) : resolvedUserId}...)'
                : 'Unknown User'));

    return (
      userId: resolvedUserId,
      fullName: displayName,
      username: rawUsername,
      avatarUrl: avatar,
      isVerified: isVerified,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ReportBloc(getIt())..add(FetchReportsList()),
      child: WebPageFrame(
        maxWidth: 720,
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F7FB),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: _primaryColor,
                size: 24,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              "My Reports",
              style: TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
          ),
          body: BlocBuilder<ReportBloc, ReportState>(
            builder: (context, state) {
              if (state is ReportsListLoading) {
                return const Center(
                  child: CircularProgressIndicator(color: _primaryColor),
                );
              }

              if (state is ReportsListError) {
                return _buildErrorState(context, state.error);
              }

              if (state is ReportsListLoaded) {
                if (state.reports.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  color: _primaryColor,
                  onRefresh: () async {
                    context.read<ReportBloc>().add(FetchReportsList());
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: state.reports.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final report = state.reports[index];
                      return _buildReportItem(context, report);
                    },
                  ),
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildReportItem(BuildContext context, dynamic report) {
    final DateTime createdAt =
        DateTime.tryParse((report['created_at'] ?? '').toString()) ??
            DateTime.now();
    final String formattedDate =
        DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt.toLocal());
    final String status =
        (report['status'] ?? 'pending').toString().trim().toLowerCase();
    final Color statusColor = _statusColor(status);
    final user = _extractReportedUser(report);
    final reasonLabel = _formatReason(report['reason']);
    final description = (report['description'] ?? '').toString().trim();
    final reportKey = (report['id'] ?? '${user.userId}_${createdAt.millisecondsSinceEpoch}').toString();

    return Dismissible(
      key: Key(reportKey),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_forever_rounded, color: Colors.white),
            SizedBox(height: 2),
            Text(
              "Remove",
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) => _showDeleteConfirmation(context),
      onDismissed: (_) {
        context.read<ReportBloc>().add(DeleteReportRequested(report));
      },
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showReportDetails(context, report),
          onLongPress: () async {
            final confirmed = await _showDeleteConfirmation(context);
            if (confirmed == true && context.mounted) {
              context.read<ReportBloc>().add(DeleteReportRequested(report));
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: user.userId.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProfilePage(userId: user.userId),
                            ),
                          );
                        },
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFFF3F4F6),
                    backgroundImage: user.avatarUrl.isNotEmpty
                        ? CachedNetworkImageProvider(user.avatarUrl)
                        : null,
                    child: user.avatarUrl.isEmpty
                        ? const Icon(Icons.person_rounded, color: Colors.grey)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    user.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                if (user.isVerified) ...[
                                  const SizedBox(width: 4),
                                  const VerifiedBadge(size: 15),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _formatStatusLabel(status),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (user.username.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '@${user.username}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0F6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              reasonLabel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _primaryColor,
                              ),
                            ),
                          ),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF4B5563),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReportDetails(BuildContext context, dynamic initialReport) {
    final reportBloc = context.read<ReportBloc>();
    final reportId = (initialReport['id'] ?? '').toString().trim();

    Future<Map<String, dynamic>> loadFreshDetail() async {
      final fallback = Map<String, dynamic>.from(initialReport as Map);
      if (reportId.isEmpty) return fallback;
      try {
        final res = await getIt<ReportRepository>().getReportById(reportId);
        if (res['data'] is Map) {
          return Map<String, dynamic>.from(res['data'] as Map);
        }
        if (res['id'] != null) {
          return res;
        }
      } catch (_) {}
      return fallback;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => FutureBuilder<Map<String, dynamic>>(
        initialData: Map<String, dynamic>.from(initialReport as Map),
        future: loadFreshDetail(),
        builder: (context, snapshot) {
          final report = snapshot.data ?? Map<String, dynamic>.from(initialReport);
          final user = _extractReportedUser(report);
          final status =
              (report['status'] ?? 'pending').toString().trim().toLowerCase();
          final statusColor = _statusColor(status);
          final reasonRaw = (report['reason'] ?? 'other').toString();
          final reasonLabel = _formatReason(reasonRaw);
          final description = (report['description'] ?? '').toString().trim();
          final evidenceList = (report['evidence'] ?? report['Evidence']) is List
              ? (report['evidence'] ?? report['Evidence']) as List
              : const [];

          return Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Reported User Card
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: user.avatarUrl.isNotEmpty
                                ? CachedNetworkImageProvider(user.avatarUrl)
                                : null,
                            child: user.avatarUrl.isEmpty
                                ? const Icon(Icons.person, color: Colors.grey)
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
                                        user.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    if (user.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const VerifiedBadge(size: 15),
                                    ],
                                  ],
                                ),
                                if (user.username.isNotEmpty)
                                  Text(
                                    '@${user.username}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF6B7280),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (user.userId.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                Navigator.pop(sheetCtx);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProfilePage(userId: user.userId),
                                  ),
                                );
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: _primaryColor,
                              ),
                              child: const Text(
                                'View Profile',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            reasonLabel,
                            style: const TextStyle(
                              color: _primaryColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _formatStatusLabel(status),
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Report Description",
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description.isNotEmpty
                          ? description
                          : "No description provided.",
                      style: const TextStyle(
                        color: Color(0xFF4B5563),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Evidence",
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    if (evidenceList.isEmpty)
                      const Text(
                        "No files attached",
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: evidenceList.map((item) {
                          final url = item is Map
                              ? (item['file_url'] ??
                                      item['FileURL'] ??
                                      item['url'] ??
                                      item['URL'] ??
                                      '')
                                  .toString()
                                  .trim()
                              : item.toString().trim();
                          final isHttpImage = url.startsWith('http');
                          if (isHttpImage) {
                            return GestureDetector(
                              onTap: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (imgCtx) => Dialog(
                                    backgroundColor: Colors.black,
                                    insetPadding: const EdgeInsets.all(16),
                                    child: Stack(
                                      children: [
                                        InteractiveViewer(
                                          child: CachedNetworkImage(
                                            imageUrl: url,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                        Positioned(
                                          top: 6,
                                          right: 6,
                                          child: IconButton(
                                            onPressed: () =>
                                                Navigator.pop(imgCtx),
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: Colors.white,
                                            ),
                                            style: IconButton.styleFrom(
                                              backgroundColor: Colors.black54,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: CachedNetworkImage(
                                  imageUrl: url,
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Container(
                                    width: 76,
                                    height: 76,
                                    color: Colors.grey[200],
                                    child: const Icon(
                                      Icons.insert_drive_file_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return Chip(
                            avatar: const Icon(Icons.attach_file, size: 16),
                            label: Text(
                              url.isNotEmpty ? url : 'Attachment',
                              style: const TextStyle(fontSize: 12),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (reportId.isNotEmpty && status == 'pending') ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReportUserPage(
                                      reportedProfileId: user.userId,
                                      reportedUserName: user.fullName,
                                      editReportId: reportId,
                                      initialReason: reasonRaw,
                                      initialDescription: description,
                                    ),
                                  ),
                                );
                                if (updated == true) {
                                  reportBloc.add(FetchReportsList());
                                }
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit Report'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFF0F6),
                                foregroundColor: _primaryColor,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final confirmed =
                                  await _showDeleteConfirmation(sheetCtx);
                              if (confirmed == true) {
                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                reportBloc.add(DeleteReportRequested(report));
                              }
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Remove'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ),
          );
        },
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (dContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text(
          "Remove Report?",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "This report will be permanently removed from your support history.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dContext, false),
            child: const Text("Keep", style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              elevation: 0,
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            size: 76,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          const Text(
            "No reports found",
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Oops! Something went wrong",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            TextButton(
              onPressed: () =>
                  context.read<ReportBloc>().add(FetchReportsList()),
              child: const Text(
                "Retry",
                style: TextStyle(color: _primaryColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
