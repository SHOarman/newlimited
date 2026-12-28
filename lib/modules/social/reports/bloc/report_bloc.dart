import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_event.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_state.dart';
import 'package:limlit_new/modules/social/reports/domain/report_repository.dart';

class ReportBloc extends Bloc<ReportEvent, ReportState> {
  final ReportRepository reportRepository;

  ReportBloc(this.reportRepository) : super(ReportInitial()) {
    on<SubmitReport>((event, emit) async {
      emit(ReportLoading());
      try {
        final response = await reportRepository.sendReport(
          event.reportedProfileId,
          event.reason,
          event.description,
          event.fileType,
          event.fileUrl,
          evidenceFiles: event.evidenceFiles,
        );

        if (response is Map &&
            (response['status'] == null ||
                response['status'] == 200 ||
                response['status'] == 201)) {
          emit(
            ReportSuccess(
              response['message']?.toString() ??
                  "Report submitted successfully",
            ),
          );
        } else {
          emit(
            ReportFailure(
              (response is Map ? response['message']?.toString() : null) ??
                  "Failed to submit report",
            ),
          );
        }
      } catch (e) {
        emit(ReportFailure(e.toString()));
      }
    });

    on<UpdateReportSubmitted>((event, emit) async {
      emit(ReportLoading());
      try {
        final response = await reportRepository.updateReport(
          reportId: event.reportId,
          reportedProfileId: event.reportedProfileId,
          reason: event.reason,
          description: event.description,
          evidenceFiles: event.evidenceFiles,
        );

        if (response['status'] == null ||
            response['status'] == 200 ||
            response['status'] == 201) {
          emit(
            ReportSuccess(
              response['message']?.toString() ??
                  "Report updated successfully",
            ),
          );
        } else {
          emit(
            ReportFailure(
              response['message']?.toString() ?? "Failed to update report",
            ),
          );
        }
      } catch (e) {
        emit(ReportFailure(e.toString()));
      }
    });

    // 2. 🔹 NEW: Fetch List logic
    on<FetchReportsList>((event, emit) async {
      emit(ReportsListLoading());
      try {
        final response = await reportRepository.getReporLists();

        if (response is Map &&
            (response['status'] == null || response['status'] == 200)) {
          final rawData = response['data'];
          final List<dynamic> reportsData =
              rawData is List ? List<dynamic>.from(rawData) : const [];
          emit(ReportsListLoaded(reportsData));
        } else {
          emit(
            ReportsListError(
              (response is Map ? response['message']?.toString() : null) ??
                  "Failed to load reports",
            ),
          );
        }
      } catch (e) {
        emit(ReportsListError(e.toString()));
      }
    });

    on<DeleteReportRequested>((event, emit) async {
      if (state is ReportsListLoaded) {
        final currentState = state as ReportsListLoaded;
        final reportId = (event.report['id'] ?? '').toString();
        final reportedProfileId =
            (event.report['reported_profile_id'] ?? '').toString();
        final reason = (event.report['reason'] ?? '').toString();
        final description = (event.report['description'] ?? '').toString();
        try {
          final response = await reportRepository.deleteReport(
            reportId: reportId,
            reportedProfileId: reportedProfileId,
            reason: reason,
            description: description,
            fileType: (event.report['file_type'] ?? 'image').toString(),
            fileUrl: (event.report['file_url'] ?? '').toString(),
          );

          if (response['status'] == null ||
              response['status'] == 200 ||
              response['status'] == 204) {
            final updatedList = List.from(currentState.reports)
              ..removeWhere((r) => (r['id'] ?? '').toString() == reportId);

            emit(ReportsListLoaded(updatedList));
            Fluttertoast.showToast(msg: "Report deleted");
          } else {
            Fluttertoast.showToast(
              msg: response['message']?.toString() ?? "Failed to delete report",
            );
          }
        } catch (e) {
          Fluttertoast.showToast(msg: "Delete failed: $e");
        }
      }
    });
  }
}