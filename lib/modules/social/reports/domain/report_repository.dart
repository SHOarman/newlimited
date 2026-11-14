abstract class ReportRepository {
  Future<dynamic> sendReport(String reportedProfileId,String reason,String description,String fileType,String fileUrl,);
  Future<dynamic> getReporLists();
   /// Deletes a specific report using its ID and required form-data parameters.
  Future<Map<String, dynamic>> deleteReport({
    required String reportId,
    required String reportedProfileId,
    required String reason,
    required String description,
    required String fileType,
    required String fileUrl,
  });
}