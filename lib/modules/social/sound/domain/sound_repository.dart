import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';

abstract class SoundRepository {
  Future<List<SoundModel>> getAllSounds();
  Future<List<SoundModel>> getTrendingSounds();
  Future<List<SoundModel>> searchSounds(String query);
  Future<SoundModel> updateSound({
    required String soundId,
    String? title,
    String? description,
    String? singer,
    String? language,
  });
  Future<bool> deleteSound(String soundId);
}
