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

// Triggered to update a sound (PUT /sound/:id)
class UpdateSound extends SoundEvent {
  final String soundId;
  final String? title;
  final String? description;
  final String? singer;
  final String? language;

  UpdateSound({
    required this.soundId,
    this.title,
    this.description,
    this.singer,
    this.language,
  });
}

// Triggered to delete a sound (DELETE /sound/:id)
class DeleteSound extends SoundEvent {
  final String soundId;
  DeleteSound(this.soundId);
}
