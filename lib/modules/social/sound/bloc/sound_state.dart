import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';

abstract class SoundState {}

class SoundInitial extends SoundState {}

class SoundLoading extends SoundState {}

class SoundFailure extends SoundState {
  final String error;
  SoundFailure(this.error);
}

class SoundLoaded extends SoundState {
  final List<SoundModel> allSounds;
  final List<SoundModel> trendingSounds;
  final List<SoundModel> searchResults; // For filtering

  SoundLoaded({
    required this.allSounds,
    this.trendingSounds = const [],
    this.searchResults = const [],
  });

  // copyWith allows us to update search results without re-fetching everything
  SoundLoaded copyWith({
    List<SoundModel>? allSounds,
    List<SoundModel>? trendingSounds,
    List<SoundModel>? searchResults,
  }) {
    return SoundLoaded(
      allSounds: allSounds ?? this.allSounds,
      trendingSounds: trendingSounds ?? this.trendingSounds,
      searchResults: searchResults ?? this.searchResults,
    );
  }
}
