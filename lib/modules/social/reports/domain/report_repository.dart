import 'package:image_picker/image_picker.dart';

abstract class ReportRepository {
  Future<dynamic> sendReport(
    String reportedProfileId,
    String reason,
    String description,
    String fileType,
    String fileUrl, {
    List<XFile> evidenceFiles = const [],
  });
  Future<dynamic> getReporLists();
  Future<Map<String, dynamic>> getReportById(String reportId);
  Future<Map<String, dynamic>> updateReport({
    required String reportId,
    required String reportedProfileId,
    String? reason,
    String? description,
    List<XFile> evidenceFiles = const [],
  });
  Future<Map<String, dynamic>> deleteReport({
    required String reportId,
    required String reportedProfileId,
    required String reason,
    required String description,
    required String fileType,
    required String fileUrl,
  });
}