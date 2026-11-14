import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';
import 'package:limlit_new/modules/social/sound/data/sound_remote_datasource.dart';
import 'package:limlit_new/modules/social/sound/domain/sound_repository.dart';

class SoundRepositoryImpl implements SoundRepository {
  final SoundRemoteDatasource remoteDatasource;
  final AuthLocalDataSource authLocalDataSource;
  SoundRepositoryImpl(this.authLocalDataSource, this.remoteDatasource);

  @override
  Future<List<SoundModel>> getAllSounds() async {
    final token = await authLocalDataSource.getToken();
    if (token != null) {
      return await remoteDatasource.getAllSoundsList(token);
    } else {
      throw Exception('Token not found');
    }
  }

  @override
  Future<List<SoundModel>> getTrendingSounds() async {
    final token = await authLocalDataSource.getToken();
    if (token != null) {
      return await remoteDatasource.getTrendingSoundsList(token);
    } else {
      throw Exception('Token not found');
    }
  }

  @override
  Future<List<SoundModel>> searchSounds(String query) async {
    // TODO: implement searchSounds
    throw UnimplementedError();
  }
}
