class PollCreateState {
  final String question;
  final List<String> options;
  final bool isSubmitting;
  final bool isSuccess;
  final String? error;

  PollCreateState({
    required this.question,
    required this.options,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.error,
  });

  bool get isFormValid =>
      question.trim().isNotEmpty &&
      options.where((o) => o.trim().isNotEmpty).length >= 2;

  factory PollCreateState.initial() {
    return PollCreateState(
      question: '',
      options: ['', ''], // minimum 2
    );
  }

  PollCreateState copyWith({
    String? question,
    List<String>? options,
    bool? isSubmitting,
    bool? isSuccess,
    String? error,
  }) {
    return PollCreateState(
      question: question ?? this.question,
      options: options ?? this.options,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      error: error,
    );
  }
}
