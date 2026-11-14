import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_state.dart'; // Reuse your feed card logic

class SavedPostsPage extends StatelessWidget {
  final String userId;
  const SavedPostsPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          SavedPostsBloc(getIt())..add(FetchSavedPostsRequested(userId)),
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text(
            "Saved Posts",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          iconTheme: const IconThemeData(color: Color(0xfff50083)),
        ),
        body: BlocBuilder<SavedPostsBloc, SavedPostsState>(
          builder: (context, state) {
            if (state is SavedPostsLoading) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xfff50083)),
              );
            } else if (state is SavedPostsFailure) {
              return Center(child: Text(state.error));
            } else if (state is SavedPostsLoaded) {
              if (state.posts.isEmpty) {
                return const Center(
                  child: Text("You haven't saved any posts yet."),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: state.posts.length,
                itemBuilder: (context, index) {
                  final post = state.posts[index];
                  // Reusing your feed card layout
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            backgroundImage: NetworkImage(
                              post.user?.profilePicture ?? '',
                            ),
                          ),
                          title: Text(
                            post.user?.fullName ?? 'User',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: (post.user?.username != null && post.user!.username.isNotEmpty)
                              ? Text(
                                  "@${post.user!.username}",
                                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                )
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 8,
                          ),
                          child: Text(post.caption),
                        ),
                        PostContentSelector(
                          post: post,
                        ), // This handles images/videos automatically
                        const SizedBox(height: 10),
                      ],
                    ),
                  );
                },
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }
}
