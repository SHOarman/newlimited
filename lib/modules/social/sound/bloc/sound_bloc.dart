import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_event.dart';
import 'package:limlit_new/modules/social/sound/bloc/sound_state.dart';
import 'package:limlit_new/modules/social/sound/domain/sound_repository.dart'; // You will need to create this interface

class SoundBloc extends Bloc<SoundEvent, SoundState> {
  final SoundRepository repository;

  SoundBloc(this.repository) : super(SoundInitial()) {
    // 1. Handle Fetch All Sounds
    on<FetchAllSounds>((event, emit) async {
      emit(SoundLoading());
      try {
        final all = await repository.getAllSounds();
        final trending = await repository.getTrendingSounds();

        emit(
          SoundLoaded(
            allSounds: all,
            trendingSounds: trending,
            searchResults: all, // Initially, results are the full list
          ),
        );
      } catch (e) {
        emit(SoundFailure(e.toString()));
      }
    });

    // 2. Handle Search (Local Filter)
    on<SearchSoundsRequested>((event, emit) {
      if (state is SoundLoaded) {
        final currentState = state as SoundLoaded;
        final query = event.query.toLowerCase();

        if (query.isEmpty) {
          emit(currentState.copyWith(searchResults: currentState.allSounds));
        } else {
          final filtered = currentState.allSounds.where((sound) {
            return sound.title.toLowerCase().contains(query) ||
                (sound.singer.toLowerCase().contains(query));
          }).toList();

          emit(currentState.copyWith(searchResults: filtered));
        }
      }
    });

    // 3. Handle Update Sound (PUT /sound/:id)
    on<UpdateSound>((event, emit) async {
      try {
        final updatedSound = await repository.updateSound(
          soundId: event.soundId,
          title: event.title,
          description: event.description,
          singer: event.singer,
          language: event.language,
        );

        if (state is SoundLoaded) {
          final currentState = state as SoundLoaded;
          final updatedAll = currentState.allSounds.map((s) {
            return s.id == event.soundId ? updatedSound : s;
          }).toList();
          final updatedSearch = currentState.searchResults.map((s) {
            return s.id == event.soundId ? updatedSound : s;
          }).toList();

          emit(
            currentState.copyWith(
              allSounds: updatedAll,
              searchResults: updatedSearch,
            ),
          );
        }
      } catch (e) {
        emit(SoundFailure(e.toString()));
      }
    });

    // 4. Handle Delete Sound (DELETE /sound/:id)
    on<DeleteSound>((event, emit) async {
      try {
        final success = await repository.deleteSound(event.soundId);
        if (success && state is SoundLoaded) {
          final currentState = state as SoundLoaded;
          final filteredAll = currentState.allSounds
              .where((s) => s.id != event.soundId)
              .toList();
          final filteredSearch = currentState.searchResults
              .where((s) => s.id != event.soundId)
              .toList();

          emit(
            currentState.copyWith(
              allSounds: filteredAll,
              searchResults: filteredSearch,
            ),
          );
        }
      } catch (e) {
        emit(SoundFailure(e.toString()));
      }
    });
  }
}
