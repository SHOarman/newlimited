import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_event.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_state.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';

class HighlightBloc extends Bloc<HighlightEvent, HighlightState> {
  final HighlightRepository repository;

  HighlightBloc(this.repository) : super(HighlightInitial()) {
    // 1. Fetch Highlight Details
    on<FetchHighlightDetails>((event, emit) async {
      emit(HighlightLoading());
      try {
        final highlight = await repository.fetchHighlightDetails(event.id);
        emit(HighlightLoaded(highlight));
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          emit(HighlightNotFound(event.id, 'Highlight was already deleted'));
        } else if (e.statusCode == 403) {
          emit(HighlightError(
            'You do not have permission to view this highlight',
            statusCode: 403,
          ));
        } else {
          emit(HighlightError(e.message, statusCode: e.statusCode));
        }
      } catch (e) {
        emit(HighlightError("Failed to load highlight: ${e.toString()}"));
      }
    });

    // 2. Create Highlight
    on<CreateHighlightRequested>((event, emit) async {
      if (event.title.trim().isEmpty || event.storyIds.isEmpty) {
        emit(
          HighlightError(
            "Please provide a title and select at least one story",
          ),
        );
        return;
      }

      emit(HighlightLoading());
      try {
        await repository.createHighlight(
          event.title.trim(),
          event.storyIds,
          coverStoryId: event.coverStoryId,
          isPublic: event.isPublic,
        );
        emit(HighlightCreatedSuccess());
      } on ApiException catch (e) {
        emit(HighlightError(e.message, statusCode: e.statusCode));
      } catch (e) {
        emit(HighlightError("Failed to create highlight: ${e.toString()}"));
      }
    });

    // 3. Update Highlight (PUT /api/story-highlights/{id})
    on<UpdateHighlightRequested>((event, emit) async {
      if (event.title.trim().isEmpty) {
        emit(HighlightError("Please provide a highlight title"));
        return;
      }

      emit(HighlightLoading());
      try {
        await repository.updateHighlight(
          event.highlightId,
          event.title.trim(),
          event.storyIds,
        );
        emit(HighlightUpdatedSuccess(event.highlightId, event.title.trim()));
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          emit(HighlightNotFound(event.highlightId, 'Highlight was already deleted'));
        } else if (e.statusCode == 403) {
          emit(HighlightError(
            'You do not have permission to edit this highlight',
            statusCode: 403,
          ));
        } else {
          emit(HighlightError(e.message, statusCode: e.statusCode));
        }
      } catch (e) {
        emit(HighlightError("Failed to update highlight: ${e.toString()}"));
      }
    });

    // 4. Delete Highlight (DELETE /api/story-highlights/{id})
    on<DeleteHighlightRequested>((event, emit) async {
      emit(HighlightLoading());
      try {
        await repository.deleteHighlight(event.highlightId);
        emit(HighlightDeletedSuccess(event.highlightId));
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          emit(HighlightNotFound(event.highlightId, 'Highlight was already deleted'));
        } else if (e.statusCode == 403) {
          emit(HighlightError(
            'You do not have permission to delete this highlight',
            statusCode: 403,
          ));
        } else {
          emit(HighlightError(e.message, statusCode: e.statusCode));
        }
      } catch (e) {
        emit(HighlightError("Failed to delete highlight: ${e.toString()}"));
      }
    });
  }
}
