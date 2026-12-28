import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/core/network/api_client.dart';

class ReportRemoteDs {
  final ApiClient apiClient;

  ReportRemoteDs(this.apiClient);

  Future<dynamic> sendReport(
    String accessToken,
    String reportedProId,
    String rMessage,
    String des,
    String fileType,
    String fileUrl, {
    List<XFile> evidenceFiles = const [],
  }) async {
    return apiClient.createReport(
      accessToken: accessToken,
      reportedProfileId: reportedProId,
      reason: rMessage,
      description: des,
      fileType: fileType,
      fileUrl: fileUrl,
      evidenceFiles: evidenceFiles,
    );
  }

  Future<dynamic> getReports(String token, String uId) async {
    return await apiClient.getAllReports(accessToken: token, userId: uId);
  }

  Future<Map<String, dynamic>> getReportById(
    String token,
    String reportId,
  ) async {
    return await apiClient.getReportById(
      accessToken: token,
      reportId: reportId,
    );
  }

  Future<Map<String, dynamic>> updateReport({
    required String userToken,
    required String reportId,
    required String reportedProfileId,
    String? reason,
    String? description,
    List<XFile> evidenceFiles = const [],
  }) async {
    return await apiClient.updateReport(
      accessToken: userToken,
      reportId: reportId,
      reportedProfileId: reportedProfileId,
      reason: reason,
      description: description,
      evidenceFiles: evidenceFiles,
    );
  }

  Future<Map<String, dynamic>> deleteReport({
    required String userToken,
    required String reportId,
    required String reportedProfileId,
    required String reason,
    required String description,
    required String fileType,
    required String fileUrl,
  }) async {
    return await apiClient.deleteReport(
      accessToken: userToken,
      reportId: reportId,
      reportedProfileId: reportedProfileId,
      reason: reason,
      description: description,
      fileType: fileType,
      fileUrl: fileUrl,
    );
  }
}
