import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';

class SoundRemoteDatasource {
  final ApiClient apiClient;
  SoundRemoteDatasource({required this.apiClient});

  Future<List<SoundModel>> getAllSoundsList(String token) async {
    return await apiClient.getAllSounds(token);
  }

  Future<List<SoundModel>> getTrendingSoundsList(String token) async {
    return await apiClient.getTrandingSounds(token);
  }
}
