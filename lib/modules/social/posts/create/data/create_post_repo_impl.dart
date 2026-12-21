import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/posts/create/data/create_post_remote_data_source.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/modules/social/posts/create/domain/create_post_repository.dart';

class CreatePostRepoImpl extends CreatePostRepository {
  final AuthLocalDataSource localDataSource;
  final CreatePostRemoteDataSource remoteDataSource;

  CreatePostRepoImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  PostModel? get lastCreatedPost => remoteDataSource.lastCreatedPost;

  @override
  Future<bool> createPost(CreatePostRequest request) async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDataSource.createPost(request, token);
    } else {
      throw Exception('No access token found');
    }
  }

  @override
  Future<dynamic> getAuthUserDetails() async{
    final token = await localDataSource.getToken();
    if (token != null){
      return remoteDataSource.getMyDetails(token);
    }else {
      throw Exception("No access token found");
    }
  }

  @override
  Future<List<String>> getTrendingHashtags() async {
    final token = await localDataSource.getToken();
    if (token != null) {
      return remoteDataSource.getTrendingHashtags(token);
    } else {
      throw Exception('No access token found');
    }
  }
}
