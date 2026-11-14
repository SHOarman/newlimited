class PollOptionRequest {
  final String optionText;
  final int position;

  PollOptionRequest({
    required this.optionText,
    required this.position,
  });

  Map<String, dynamic> toJson() {
    return {
      "option_text": optionText,
      "position": position,
    };
  }
}