import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_bloc.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_event.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_state.dart';

class PollCreatePage extends StatelessWidget {
  final String? userName;
  final String? userProfilePic;

  final ValueNotifier<String> _selectedAudienceNotifier = ValueNotifier<String>('Public');

  PollCreatePage({super.key, this.userName, this.userProfilePic});

  IconData _getAudienceIcon(String audienceType) {
    switch (audienceType) {
      case 'Public':
        return Icons.public;
      case 'Friends':
        return Icons.people;
      case 'Only Me':
        return Icons.lock;
      default:
        return Icons.public;
    }
  }

  void _showAudiencePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: ['Public', 'Friends', 'Only Me'].map((e) => ValueListenableBuilder<String>(
              valueListenable: _selectedAudienceNotifier,
              builder: (context, selectedAudience, _) {
                return ListTile(
                  leading: Icon(_getAudienceIcon(e)),
                  title: Text(e),
                  trailing: selectedAudience == e
                      ? const Icon(Icons.check, color: Color(0xfff50083))
                      : null,
                  onTap: () {
                    _selectedAudienceNotifier.value = e;
                    Navigator.pop(context);
                  },
                );
              },
            )).toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PollCreateBloc(),
      child: Builder(
        builder: (context) {
          const Color primaryColor = Color(0xfff50083);

          return BlocConsumer<PollCreateBloc, PollCreateState>(
            listener: (context, state) {
              if (state.isSuccess) {
                Navigator.pop(context, state.createdPost ?? true);
              } else if (state.error != null && state.error!.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.error!)),
                );
              }
            },
            builder: (context, state) {
              return Scaffold(
                backgroundColor: Colors.white,
                appBar: AppBar(
                  backgroundColor: Colors.white,
                  elevation: 0.5,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: const Text(
                    "Create Poll",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  centerTitle: true,
                ),
                body: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundImage: userProfilePic != null && userProfilePic!.isNotEmpty
                                      ? NetworkImage(userProfilePic!)
                                      : null,
                                  backgroundColor: Colors.grey[300],
                                  child: userProfilePic == null || userProfilePic!.isEmpty
                                      ? const Icon(Icons.person, color: Colors.grey)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      userName ?? "User",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    GestureDetector(
                                      onTap: () => _showAudiencePicker(context),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200],
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: ValueListenableBuilder<String>(
                                          valueListenable: _selectedAudienceNotifier,
                                          builder: (context, selectedAudience, _) {
                                            return Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(_getAudienceIcon(selectedAudience), size: 14, color: Colors.grey[700]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  selectedAudience,
                                                  style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                                                ),
                                                const SizedBox(width: 2),
                                                Icon(Icons.arrow_drop_down, size: 16, color: Colors.grey[700]),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            TextField(
                              onChanged: (val) =>
                                  context.read<PollCreateBloc>().add(PollQuestionChanged(val)),
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: "Ask a question...",
                                border: InputBorder.none,
                                hintStyle: TextStyle(fontSize: 18, color: Colors.grey),
                              ),
                              style: const TextStyle(fontSize: 18),
                            ),
                            const Divider(height: 32),

                            const Text(
                              "Poll Options",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 12),

                            ...state.options.asMap().entries.map((entry) {
                              int index = entry.key;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        onChanged: (val) => context.read<PollCreateBloc>().add(
                                              PollOptionChanged(index, val),
                                            ),
                                        decoration: InputDecoration(
                                          hintText: "Option ${index + 1}",
                                          filled: true,
                                          fillColor: Colors.grey[100],
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (state.options.length > 2)
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                        onPressed: () => context.read<PollCreateBloc>().add(
                                              RemovePollOption(index),
                                            ),
                                      ),
                                  ],
                                ),
                              );
                            }),

                            if (state.options.length < 5)
                              GestureDetector(
                                onTap: () =>
                                    context.read<PollCreateBloc>().add(AddPollOption()),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: primaryColor.withValues(alpha: 0.5),
                                      style: BorderStyle.solid,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add, color: primaryColor, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        "Add another option",
                                        style: TextStyle(
                                          color: primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: (state.isFormValid && !state.isSubmitting)
                                ? () => context.read<PollCreateBloc>().add(
                                      SubmitPoll(
                                        audience: _selectedAudienceNotifier.value,
                                      ),
                                    )
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              disabledBackgroundColor: primaryColor.withValues(alpha: 0.4),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: state.isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    "Post Poll",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
