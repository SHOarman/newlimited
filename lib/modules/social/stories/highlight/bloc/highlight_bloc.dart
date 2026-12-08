import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_event.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_state.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/story_highlight.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';

class HighlightBloc extends Bloc<HighlightEvent, HighlightState> {
  final HighlightRepository repository;

  HighlightBloc(this.repository) : super(HighlightInitial()) {
    // 1. Fetch Highlight Details
    on<FetchHighlightDetails>((event, emit) async {
      emit(HighlightLoading());
      try {
        final dynamic response = await repository.fetchHighlightDetails(
          event.id,
        );

        // 🔹 Fix: Access the 'data' key from your API response before parsing
        if (response['data'] != null) {
          final highlight = StoryHighlight.fromJson(response['data']);
          emit(HighlightLoaded(highlight));
        } else {
          emit(HighlightError("Highlight data not found"));
        }
      } catch (e) {
        emit(HighlightError("Failed to load highlight: ${e.toString()}"));
      }
    });

    // 2. Create Highlight
    on<CreateHighlightRequested>((event, emit) async {
      // Don't emit loading if title or stories are empty
      if (event.title.isEmpty || event.storyIds.isEmpty) {
        emit(
          HighlightError(
            "Please provide a title and select at least one story",
          ),
        );
        return;
      }

      emit(HighlightLoading());
      try {
        // 🔹 Using the first selected story as the cover by default
        // final String coverId = event.storyIds.first;

        await repository.createHighlight(event.title, event.storyIds);

        emit(HighlightCreatedSuccess());
      } catch (e) {
        emit(HighlightError("Failed to create highlight: ${e.toString()}"));
      }
    });

    // 3. Delete Highlight
    on<DeleteHighlightRequested>((event, emit) async {
      emit(HighlightLoading());
      try {
        await repository.deleteHighlight(event.highlightId);
        emit(HighlightDeletedSuccess());
      } catch (e) {
        emit(HighlightError("Failed to delete highlight: ${e.toString()}"));
      }
    });
  }
}
