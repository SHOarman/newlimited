import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/modules/social/posts/create/domain/create_post_repository.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_event.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_state.dart';
import 'package:limlit_new/modules/social/posts/poll/data/models/poll_create_request.dart';
import 'package:limlit_new/modules/social/posts/poll/data/models/poll_opttion_request.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PollCreateBloc extends Bloc<PollCreateEvent, PollCreateState> {
  final CreatePostRepository _repository;

  PollCreateBloc({CreatePostRepository? repository})
      : _repository = repository ?? getIt<CreatePostRepository>(),
        super(PollCreateState.initial()) {
    on<PollQuestionChanged>((e, emit) {
      emit(state.copyWith(question: e.question));
    });

    on<PollOptionChanged>((e, emit) {
      final updated = List<String>.from(state.options);
      updated[e.index] = e.value;
      emit(state.copyWith(options: updated));
    });

    on<AddPollOption>((e, emit) {
      emit(state.copyWith(options: [...state.options, '']));
    });

    on<RemovePollOption>((e, emit) {
      if (state.options.length <= 2) return;
      final updated = List<String>.from(state.options)..removeAt(e.index);
      emit(state.copyWith(options: updated));
    });

    on<SubmitPoll>((e, emit) async {
      final question = state.question.trim();
      if (question.isEmpty || state.options.any((o) => o.trim().isEmpty)) {
        emit(state.copyWith(error: "All fields required"));
        return;
      }

      emit(state.copyWith(isSubmitting: true, error: null));

      try {
        final payload = PollCreateRequest(
          question: question,
          allowMultiple: false,
          expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
          options: state.options.asMap().entries.map((entry) {
            int idx = entry.key + 1; // position starts at 1
            String text = entry.value.trim();
            return PollOptionRequest(optionText: text, position: idx);
          }).toList(),
        );

        final String pollJson = jsonEncode(payload.toJson());
        print("Submitting poll: $pollJson");

        final request = CreatePostRequest(
          title: question,
          content: question,
          hashtags: const [],
          type: "poll",
          audience: e.audience.toLowerCase().replaceAll(' ', '_'),
          poll: pollJson,
        );

        final success = await _repository.createPost(request);
        if (success) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('last_poll_payload');
          emit(state.copyWith(
            isSubmitting: false,
            isSuccess: true,
            createdPost: _repository.lastCreatedPost,
          ));
        } else {
          emit(
            state.copyWith(
              isSubmitting: false,
              error: "Failed to post poll. Please try again.",
            ),
          );
        }
      } catch (err) {
        emit(state.copyWith(isSubmitting: false, error: err.toString()));
      }
    });
  }
}
