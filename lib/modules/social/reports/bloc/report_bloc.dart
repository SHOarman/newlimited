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
        );

        if (response['status'] == 200 || response['status'] == 201) {
          emit(ReportSuccess(response['message'] ?? "Report submitted successfully"));
        } else {
          emit(ReportFailure(response['message'] ?? "Failed to submit report"));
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

        if (response['status'] == 200) {
          // 'data' is the key in your JSON response containing the list
          final List<dynamic> reportsData = response['data'] ?? [];
          emit(ReportsListLoaded(reportsData));
        } else {
          emit(ReportsListError(response['message'] ?? "Failed to load reports"));
        }
      } catch (e) {
        emit(ReportsListError(e.toString()));
      }
    });

    on<DeleteReportRequested>((event, emit) async {
  if (state is ReportsListLoaded) {
    final currentState = state as ReportsListLoaded;
    try {
      // 1. Call API
      final response = await reportRepository.deleteReport(
        reportId: event.report['id'],
        reportedProfileId: event.report['reported_profile_id'],
        reason: event.report['reason'],
        description: event.report['description'],
        fileType: event.report['file_type'] ?? 'image',
        fileUrl: event.report['file_url'] ?? '',
      );

      if (response['status'] == 200 || response['status'] == 204) {
        // 2. Optimistic UI update: Remove from local list
        final updatedList = List.from(currentState.reports)
          ..removeWhere((r) => r['id'] == event.report['id']);
        
        emit(ReportsListLoaded(updatedList));
        Fluttertoast.showToast(msg: "Report deleted");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Delete failed: $e");
    }
  }
});
  }
}