import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class PostPoll extends StatelessWidget {
  final PollModel poll;
  final String postId;

  const PostPoll({super.key, required this.poll, required this.postId});

  @override
  Widget build(BuildContext context) {
    final String pollRealId = poll.id;
    final List<PollOptionModel> options = poll.options;
    const Color primaryColor = Color(0xfff50083);
    final int sumVotes = options.fold(0, (sum, o) => sum + o.voteCount);
    final int totalVotes = poll.totalVotes > 0 ? poll.totalVotes : sumVotes;
    final bool isExpired =
        poll.expiresAt != null && poll.expiresAt!.isBefore(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: BlocBuilder<FeedBloc, FeedState>(
        builder: (context, state) {
          String? selectedOptionId;
          if (state is FeedLoaded) {
            selectedOptionId = state.selectedPollOptions[pollRealId];
          }
          if (selectedOptionId == null || selectedOptionId.isEmpty) {
            selectedOptionId = poll.userVotedOptionId;
          }
          final bool showResults =
              poll.hasVoted || (selectedOptionId != null && selectedOptionId.isNotEmpty) || totalVotes > 0 || isExpired;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                poll.question.isNotEmpty ? poll.question : 'Poll Question',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 14),
              ...options.asMap().entries.map((entry) {
                final idx = entry.key;
                final option = entry.value;
                final bool isThisOptionSelected =
                    option.isVoted || selectedOptionId == option.id;
                final String optionLabel = option.optionText.trim().isNotEmpty
                    ? option.optionText.trim()
                    : 'Option ${option.position > 0 ? option.position : idx + 1}';
                final double ratio =
                    totalVotes > 0 ? (option.voteCount / totalVotes).clamp(0.0, 1.0) : 0.0;
                final int percent = (ratio * 100).round();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: isExpired
                        ? null
                        : () {
                            context.read<FeedBloc>().add(
                                  PollOptionSelected(
                                    postId: postId,
                                    pollId: pollRealId,
                                    optionId: option.id,
                                  ),
                                );
                          },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          if (showResults && ratio > 0)
                            Positioned.fill(
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: ratio,
                                child: Container(
                                  color: isThisOptionSelected
                                      ? primaryColor.withValues(alpha: 0.14)
                                      : Colors.grey.withValues(alpha: 0.12),
                                ),
                              ),
                            ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 15),
                            decoration: BoxDecoration(
                              color: isThisOptionSelected
                                  ? primaryColor.withValues(alpha: ratio > 0 ? 0.06 : 0.12)
                                  : Colors.transparent,
                              border: Border.all(
                                color: isThisOptionSelected ? primaryColor : Colors.grey[200]!,
                                width: isThisOptionSelected ? 1.5 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    optionLabel,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isThisOptionSelected
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: isThisOptionSelected ? primaryColor : Colors.black87,
                                    ),
                                  ),
                                ),
                                if (showResults) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '$percent% (${option.voteCount})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isThisOptionSelected ? primaryColor : Colors.black54,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                Icon(
                                  isThisOptionSelected ? Icons.check_circle : Icons.circle_outlined,
                                  size: 20,
                                  color: isThisOptionSelected ? primaryColor : Colors.grey[400],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 2),
              Text(
                '${totalVotes} ${totalVotes == 1 ? 'vote' : 'votes'}${isExpired ? ' • Poll ended' : ''}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          );
        },
      ),
    );
  }
}