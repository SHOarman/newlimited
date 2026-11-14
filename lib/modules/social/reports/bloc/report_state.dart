abstract class ReportState {}

class ReportInitial extends ReportState {}
class ReportLoading extends ReportState {}
class ReportSuccess extends ReportState {
  final String message;
  ReportSuccess(this.message);
}
class ReportFailure extends ReportState {
  final String error;
  ReportFailure(this.error);
}

// 🔹 New States for the List View
class ReportsListLoading extends ReportState {}

class ReportsListLoaded extends ReportState {
  final List<dynamic> reports; // We pass the 'data' part of your JSON
  ReportsListLoaded(this.reports);
}

class ReportsListError extends ReportState {
  final String error;
  ReportsListError(this.error);
}