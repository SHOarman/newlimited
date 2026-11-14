abstract class ReportEvent {}

class SubmitReport extends ReportEvent {
  final String reportedProfileId;
  final String reason;
  final String description;
  final String fileType;
  final String fileUrl;

  SubmitReport({
    required this.reportedProfileId,
    required this.reason,
    required this.description,
    required this.fileType,
    required this.fileUrl,
  });
}

class FetchReportsList extends ReportEvent {} // 🔹 New Event

class DeleteReportRequested extends ReportEvent {
  final dynamic report; // Pass the whole report object to get the IDs
  DeleteReportRequested(this.report);
}