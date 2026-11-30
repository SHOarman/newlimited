import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_bloc.dart'; // Adjust path
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_event.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_state.dart'; // Assuming you use GetIt for repo injection

class ReportListPage extends StatelessWidget {
  const ReportListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Trigger the fetch event as soon as the page opens
      create: (context) => ReportBloc(getIt())..add(FetchReportsList()),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Color(0xfff50083),
              size: 28,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Reports",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
        ),
        body: BlocBuilder<ReportBloc, ReportState>(
          builder: (context, state) {
            if (state is ReportsListLoading) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xfff50083)),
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
                onRefresh: () async {
                  context.read<ReportBloc>().add(FetchReportsList());
                },
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  itemCount: state.reports.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, indent: 70),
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
    );
  }

  // --- Individual Report Item ---
  Widget _buildReportItem(BuildContext context, dynamic report) {
    // --- Data Parsing ---
    final DateTime createdAt =
        DateTime.tryParse(report['created_at'] ?? '') ?? DateTime.now();
    final String formattedDate = DateFormat('MMM dd, yyyy').format(createdAt);
    final String status = (report['status'] ?? 'pending')
        .toString()
        .toLowerCase();
    final Color statusColor = status == 'pending'
        ? Colors.orange
        : Colors.green;
    final String rawName = report['user']?['full_name']?.toString() ?? '';
    final String reportedId = report['reported_profile_id']?.toString() ?? '';
    final String reportedName = rawName.isNotEmpty
        ? rawName
        : (reportedId.isNotEmpty
            ? "User (${reportedId.length > 8 ? reportedId.substring(0, 8) : reportedId}...)"
            : "Unknown User");
    final String reportedAvatar = report['user']?['profile_picture'] ?? "";

    return Dismissible(
      key: Key(report['id']),
      direction: DismissDirection.endToStart,
      // --- Swipe Background ---
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_forever, color: Colors.white),
            Text(
              "Remove",
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      // --- Confirmation Logic ---
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmation(context, report);
      },
      onDismissed: (direction) {
        context.read<ReportBloc>().add(DeleteReportRequested(report));
      },
      // --- The Tile ---
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: Colors.grey[200],
          backgroundImage: reportedAvatar.isNotEmpty
              ? NetworkImage(reportedAvatar)
              : null,
          child: reportedAvatar.isEmpty
              ? const Icon(Icons.person, color: Colors.grey)
              : null,
        ),
        title: Text(
          "Reported: $reportedName",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Reason: ${report['reason'].toString().replaceAll('_', ' ')}",
              style: const TextStyle(fontSize: 13),
            ),
            Text(
              formattedDate,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            status.toUpperCase(),
            style: TextStyle(
              color: statusColor,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: () => _showReportDetails(context, report),
        onLongPress: () => _showDeleteConfirmation(context, report),
      ),
    );
  }

  // --- Detailed Dialog (When clicking a report) ---
  void _showReportDetails(BuildContext context, dynamic report) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Report Description",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Text(
              report['description'] ?? "No description provided.",
              style: const TextStyle(color: Colors.black54, fontSize: 14),
            ),
            const SizedBox(height: 20),
            const Text(
              "Evidence",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            // Example if evidence was an image list
            const Text(
              "No files attached",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(
    BuildContext context,
    dynamic report,
  ) async {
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

  // --- State Views ---

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_turned_in_outlined,
            size: 80,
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
                style: TextStyle(color: Color(0xfff50083)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
