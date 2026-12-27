import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/saved/data/saved_posts_remote_ds.dart';
import 'package:limlit_new/modules/social/saved/domain/saved_repository.dart';

class SavedPostsRepoImpl extends SavedPostsRepository {
  final SavedPostsRemoteDs remoteDs;
  final AuthLocalDataSource authLocalDataSource;

  SavedPostsRepoImpl(this.remoteDs, this.authLocalDataSource);

  @override
  Future<List<PostModel>> fetchSavedPosts(String userId) async {
    final token = await authLocalDataSource.getToken();
    if (token != null) {
      final posts = await remoteDs.getAllSavedPosts(token, userId);
      return posts.map((p) => p.copyWith(isSaved: true)).toList();
    } else {
      throw Exception('Token not found');
    }
  }

  @override
  Future<dynamic> unsavePost(String postId) async {
    final token = await authLocalDataSource.getToken();
    if (token != null) {
      return await remoteDs.unsavePost(token, postId);
    } else {
      throw Exception('Token not found');
    }
  }
}
