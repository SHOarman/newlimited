import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_event.dart';
import 'package:limlit_new/modules/social/posts/poll/bloc/poll_create_state.dart';
import 'package:limlit_new/modules/social/posts/poll/data/models/poll_create_request.dart';
import 'package:limlit_new/modules/social/posts/poll/data/models/poll_opttion_request.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PollCreateBloc extends Bloc<PollCreateEvent, PollCreateState> {
  PollCreateBloc() : super(PollCreateState.initial()) {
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
      if (state.question.isEmpty ||
          state.options.any((o) => o.trim().isEmpty)) {
        emit(state.copyWith(error: "All fields required"));
        return;
      }

      emit(state.copyWith(isSubmitting: true));
      final prefs = await SharedPreferences.getInstance();

      final payload = PollCreateRequest(
        question: state.question,
        allowMultiple: true,
        expiresAt: DateTime.parse("2025-09-30T00:00:00Z"),
        options: state.options.asMap().entries.map((entry) {
          int idx = entry.key + 1; // position starts at 1
          String text = entry.value;
          return PollOptionRequest(optionText: text, position: idx);
        }).toList(),
      );

      // 🔴 Send payload.toJson() to API here
      String pollJson = jsonEncode(payload.toJson());

      prefs.setString('last_poll_payload', pollJson);
      print("Submitting poll: $pollJson");

      emit(state.copyWith(isSubmitting: false, isSuccess: true));
    });
  }
}
