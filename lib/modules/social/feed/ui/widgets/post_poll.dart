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
    const Color primaryColor = Color(0xfff50083); // Use your app's primary color

    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            poll.question.isNotEmpty ? poll.question : 'Poll Question',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 16),
          ...options.map((option) {
            return BlocBuilder<FeedBloc, FeedState>(
              builder: (context, state) {
                // 1. Identify if THIS option is the one selected for THIS poll
                String? selectedOptionId;
                if (state is FeedLoaded) {
                  selectedOptionId = state.selectedPollOptions[pollRealId];
                }
                final bool isThisOptionSelected = selectedOptionId == option.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      context.read<FeedBloc>().add(
                            PollOptionSelected(
                              postId: postId,
                              pollId: pollRealId,
                              optionId: option.id,
                            ),
                          );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 15),
                      decoration: BoxDecoration(
                        // 2. Change background color if selected
                        color: isThisOptionSelected 
                            ? primaryColor.withValues(alpha: 0.08) 
                            : Colors.grey[50],
                        // 3. Change border color if selected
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
                              option.optionText,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isThisOptionSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isThisOptionSelected ? primaryColor : Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // 4. Change Icon based on selection
                          Icon(
                            isThisOptionSelected ? Icons.check_circle : Icons.circle_outlined,
                            size: 20,
                            color: isThisOptionSelected ? primaryColor : Colors.grey[400],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}