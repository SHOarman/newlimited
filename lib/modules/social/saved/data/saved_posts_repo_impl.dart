import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
// import 'package:limlit_new/modules/auth/data/auth_remote_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/saved/domain/saved_repository.dart';

class SavedPostsRepoImpl extends SavedPostsRepository {
  final SavedPostsRepository repository;
  final AuthLocalDataSource authLocalDataSource;

  SavedPostsRepoImpl(this.repository, this.authLocalDataSource);

  @override
  Future<List<PostModel>> fetchSavedPosts(String userId) async {
    final token = await authLocalDataSource.getToken();
    if (token != null) {
      return await repository.fetchSavedPosts(userId);
    } else {
      throw Exception('Token not found');
    }
  }
}
