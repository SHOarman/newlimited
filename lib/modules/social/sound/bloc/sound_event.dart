abstract class SoundEvent {}

// Triggered to load the main library
class FetchAllSounds extends SoundEvent {}

// Triggered to load trending sounds (often shown at the top)
class FetchTrendingSounds extends SoundEvent {}

// Triggered when a user types in the search bar
class SearchSoundsRequested extends SoundEvent {
  final String query;
  SearchSoundsRequested(this.query);
}
