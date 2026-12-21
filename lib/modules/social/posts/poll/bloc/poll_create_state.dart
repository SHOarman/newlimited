import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class PollCreateState {
  final String question;
  final List<String> options;
  final bool isSubmitting;
  final bool isSuccess;
  final PostModel? createdPost;
  final String? error;

  PollCreateState({
    required this.question,
    required this.options,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.createdPost,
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
    PostModel? createdPost,
    String? error,
  }) {
    return PollCreateState(
      question: question ?? this.question,
      options: options ?? this.options,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      createdPost: createdPost ?? this.createdPost,
      error: error,
    );
  }
}
