import 'package:image_picker/image_picker.dart';

abstract class ReportEvent {}

class SubmitReport extends ReportEvent {
  final String reportedProfileId;
  final String reason;
  final String description;
  final String fileType;
  final String fileUrl;
  final List<XFile> evidenceFiles;

  SubmitReport({
    required this.reportedProfileId,
    required this.reason,
    required this.description,
    this.fileType = '',
    this.fileUrl = '',
    this.evidenceFiles = const [],
  });
}

class UpdateReportSubmitted extends ReportEvent {
  final String reportId;
  final String reportedProfileId;
  final String reason;
  final String description;
  final List<XFile> evidenceFiles;

  UpdateReportSubmitted({
    required this.reportId,
    required this.reportedProfileId,
    required this.reason,
    required this.description,
    this.evidenceFiles = const [],
  });
}

class FetchReportsList extends ReportEvent {}

class DeleteReportRequested extends ReportEvent {
  final dynamic report;
  DeleteReportRequested(this.report);
}