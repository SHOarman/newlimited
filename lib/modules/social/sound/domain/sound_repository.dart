import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';

abstract class SoundRepository {
  Future<List<SoundModel>> getAllSounds();
  Future<List<SoundModel>> getTrendingSounds();
  Future<List<SoundModel>> searchSounds(String query);
}
