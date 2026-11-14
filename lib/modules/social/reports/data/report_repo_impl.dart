import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/reports/data/report_remote_ds.dart';
import 'package:limlit_new/modules/social/reports/domain/report_repository.dart';

class ReportRepoImpl extends ReportRepository {
  final AuthLocalDataSource localDataSource;
  final ReportRemoteDs remoteDs;

  ReportRepoImpl(this.localDataSource, this.remoteDs);
  @override
  Future<dynamic> sendReport(
    String reportedProfileId,
    String reason,
    String description,
    String fileType,
    String fileUrl,
  ) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return await remoteDs.sendReport(
        token,
        reportedProfileId,
        reason,
        description,
        fileType,
        fileUrl,
      );
    } else {
      throw Exception("No access token");
    }
  }

  @override
  Future<dynamic> getReporLists() async {
    final token = await localDataSource.getToken();
    final userId = await localDataSource.getUserId();
    if (token != null && userId != null) {
      return remoteDs.getReports(token, userId);
    } else {
      throw Exception("No access token");
    }
  }

  @override
  Future<Map<String, dynamic>> deleteReport({
    required String reportId,
    required String reportedProfileId,
    required String reason,
    required String description,
    required String fileType,
    required String fileUrl,
  }) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      // Assuming you store your accessToken in the repository or get it from Auth local source
      return await remoteDs.deleteReport(
        userToken: token,
        reportId: reportId,
        reportedProfileId: reportedProfileId,
        reason: reason,
        description: description,
        fileType: fileType,
        fileUrl: fileUrl,
      );
    } else {
      throw Exception("No access token");
    }
  }
}
