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
    String fileUrl,
  ) async {
    return apiClient.createReport(
      accessToken: accessToken,
      reportedProfileId: reportedProId,
      reason: rMessage,
      description: des,
      fileType: fileType,
      fileUrl: fileUrl,
    );
  }

  Future<dynamic> getReports(String token, String uId) async {
    return await apiClient.getAllReports(accessToken: token, userId: uId);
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
    // Assuming you store your accessToken in the repository or get it from Auth local source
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
