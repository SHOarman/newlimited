import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_content_selector.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_state.dart';

class SavedPostsPage extends StatefulWidget {
  final String userId;
  const SavedPostsPage({super.key, required this.userId});

  @override
  State<SavedPostsPage> createState() => _SavedPostsPageState();
}

class _SavedPostsPageState extends State<SavedPostsPage> {
  static const Color _primaryColor = Color(0xfff50083);

  @override
  void initState() {
    super.initState();
    context.read<SavedPostsBloc>().add(FetchSavedPostsRequested(widget.userId));
  }

  Future<void> _refresh() async {
    context.read<SavedPostsBloc>().add(FetchSavedPostsRequested(widget.userId));
  }

  void _unsavePost(String postId) {
    FeedBloc? feedBloc;
    ProfileBloc? profileBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    context.read<SavedPostsBloc>().add(
      UnsaveSavedPostRequested(
        postId,
        onCompleted: (isSaved, saveCount) {
          feedBloc?.add(
            SyncPostStatsInFeed(
              postId,
              isSaved: isSaved,
              totalSaveCount: saveCount,
            ),
          );
          profileBloc?.add(
            SyncProfilePostSaved(
              postId: postId,
              isSaved: isSaved,
              totalSaveCount: saveCount,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return WebPageFrame(
      maxWidth: 740,
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text(
          "Saved Posts",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: _primaryColor,
                  size: 24,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        iconTheme: const IconThemeData(color: _primaryColor),
      ),
      body: BlocBuilder<SavedPostsBloc, SavedPostsState>(
        builder: (context, state) {
          if (state is SavedPostsLoading) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            );
          } else if (state is SavedPostsFailure) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.grey, size: 44),
                    const SizedBox(height: 12),
                    Text(
                      state.error,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _refresh,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          } else if (state is SavedPostsLoaded) {
            if (state.posts.isEmpty) {
              return RefreshIndicator(
                color: _primaryColor,
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFF0F6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.bookmark_border_rounded,
                              color: _primaryColor,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            "No saved posts yet",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Tap the bookmark icon on any post to save it here.",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              color: _primaryColor,
              onRefresh: _refresh,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                itemCount: state.posts.length,
                itemBuilder: (context, index) {
                  final post = state.posts[index];
                  final avatarUrl = post.user?.profilePicture ?? '';
                  final username = post.user?.username ?? '';
                  final authorId = (post.user?.id.isNotEmpty == true)
                      ? post.user!.id
                      : post.userId;
                  final hasAuthor = authorId.isNotEmpty &&
                      authorId != '00000000-0000-0000-0000-000000000000';

                  void openAuthorProfile({bool focusOnPost = false}) {
                    if (hasAuthor) {
                      context.push(
                        AppRoutes.profilePath(
                          authorId,
                          focusPostId: focusOnPost ? post.id : null,
                        ),
                        extra: focusOnPost
                            ? {'focusPostId': post.id, 'focusPost': post}
                            : null,
                      );
                    } else {
                      context.push(
                        AppRoutes.postPath(post.id),
                        extra: {'post': post},
                      );
                    }
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF0F1F5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () =>
                                        openAuthorProfile(focusOnPost: false),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: Colors.grey[200],
                                            backgroundImage: avatarUrl.isNotEmpty
                                                ? CachedNetworkImageProvider(
                                                    avatarUrl,
                                                    maxWidth: 160,
                                                  )
                                                : null,
                                            child: avatarUrl.isEmpty
                                                ? const Icon(
                                                    Icons.person,
                                                    color: Colors.grey,
                                                  )
                                                : null,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        post.user?.fullName
                                                                    .isNotEmpty ==
                                                                true
                                                            ? post.user!.fullName
                                                            : (username.isNotEmpty
                                                                ? username
                                                                : 'User'),
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 14.5,
                                                        ),
                                                      ),
                                                    ),
                                                    if (post.user?.isVerified ==
                                                        true) ...[
                                                      const SizedBox(width: 4),
                                                      const VerifiedBadge(
                                                        size: 14,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                Text(
                                                  username.isNotEmpty
                                                      ? "@$username • ${timeAgo(post.createdAt ?? DateTime.now())}"
                                                      : timeAgo(
                                                          post.createdAt ??
                                                              DateTime.now(),
                                                        ),
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove from saved',
                                icon: const Icon(
                                  Icons.bookmark_rounded,
                                  color: _primaryColor,
                                  size: 24,
                                ),
                                onPressed: () => _unsavePost(post.id),
                              ),
                            ],
                          ),
                        ),
                        if (post.caption.isNotEmpty)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => openAuthorProfile(focusOnPost: true),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                              child: HashtagText(
                                post.caption,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                            ),
                          ),
                        GestureDetector(
                          onTap: () => openAuthorProfile(focusOnPost: true),
                          child: PostContentSelector(post: post),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  );
                },
              ),
            );
          }
          return const SizedBox();
        },
      ),
    ),
    );
  }
}
