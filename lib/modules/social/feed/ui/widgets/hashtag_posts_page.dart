import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';

class HashtagPostsPage extends StatefulWidget {
  final String hashtag;

  const HashtagPostsPage({super.key, required this.hashtag});

  @override
  State<HashtagPostsPage> createState() => _HashtagPostsPageState();
}

class _HashtagPostsPageState extends State<HashtagPostsPage> {
  late Future<List<PostModel>> _postsFuture;

  String get _displayTag {
    return widget.hashtag.startsWith('#')
        ? widget.hashtag
        : '#${widget.hashtag}';
  }

  @override
  void initState() {
    super.initState();
    _postsFuture = _fetchPosts();
  }

  Future<List<PostModel>> _fetchPosts() async {
    final token = await getIt<AuthLocalDataSource>().getToken();
    if (token == null || token.isEmpty) {
      throw Exception("User is not authenticated");
    }
    return await getIt<ApiClient>().getPostsByHashtag(
      accessToken: token,
      hashtag: widget.hashtag,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          _displayTag,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xfff50083),
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<PostModel>>(
        future: _postsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xfff50083)),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  "Failed to load posts: ${snapshot.error}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            );
          }
          final posts = snapshot.data ?? [];
          if (posts.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tag, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    "No posts found for $_displayTag",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              return InkWell(
                onTap: () {
                  context.push(
                    AppRoutes.postPath(post.id),
                    extra: {'post': post},
                  );
                },
                child: Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.grey[200],
                          backgroundImage: (post.user?.profilePicture != null &&
                                  post.user!.profilePicture.isNotEmpty)
                              ? NetworkImage(post.user!.profilePicture)
                              : null,
                          child: (post.user?.profilePicture == null ||
                                  post.user!.profilePicture.isEmpty)
                              ? const Icon(Icons.person, color: Colors.grey)
                              : null,
                        ),
                        title: Text(
                          post.user?.fullName.isNotEmpty == true
                              ? post.user!.fullName
                              : (post.user?.username ?? 'User'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: (post.user?.username != null &&
                                post.user!.username.isNotEmpty)
                            ? Text(
                                "@${post.user!.username}",
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              )
                            : null,
                      ),
                      if (post.caption.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          child: HashtagText(
                            post.caption,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      if (post.media.isNotEmpty)
                        PostContentSelector(post: post),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
