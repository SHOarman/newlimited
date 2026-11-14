import 'package:limlit_new/modules/social/posts/poll/data/models/poll_opttion_request.dart';

class PollCreateRequest {
  final String question;
  final bool allowMultiple;
  final DateTime expiresAt;
  final List<PollOptionRequest> options;

  PollCreateRequest({
    required this.question,
    required this.allowMultiple,
    required this.expiresAt,
    required this.options,
  });

  Map<String, dynamic> toJson() {
    return {
      "question": question,
      "allow_multiple": allowMultiple,
      "expires_at": expiresAt.toIso8601String(),
      "options": options.map((o) => o.toJson()).toList(),
    };
  }
}
