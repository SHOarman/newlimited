import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/ui/login_page.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/create_post_section.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_stories_section.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_card.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';

class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xfff50083);

    final bloc = context.read<FeedBloc>();
    if (bloc.state is FeedInitial) {
      bloc.add(FeedRequested());
    }

    return BlocConsumer<FeedBloc, FeedState>(
      listener: (context, state) {
        if (state is FeedFailure) {
          final isUnauthorized = state.error.toLowerCase().contains("unauthorized") ||
              state.error.contains("401") ||
              state.error.toLowerCase().contains("token");
          if (isUnauthorized) {
            context.read<AuthBloc>().add(LogoutRequested());
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => LoginPage()),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error), backgroundColor: Colors.red),
            );
          }
        }
      },
      builder: (context, state) {
        if (state is FeedLoading) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }
        return BlocProvider<GroupBloc>(
          create: (_) => getIt<GroupBloc>(),
          child: Builder(
            builder: (context) {
              return DefaultTabController(
                length: 4,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: NestedScrollView(
                      headerSliverBuilder: (context, innerBoxIsScrolled) {
                        return [
                          if (MediaQuery.of(context).size.width < 900)
                            SliverToBoxAdapter(
                              child: CreatePostSection(
                                state: state,
                                primaryColor: primaryColor,
                              ),
                            ),
                          SliverToBoxAdapter(
                            child: FeedStoriesSection(
                              state: state,
                              primaryColor: primaryColor,
                            ),
                          ),
                          SliverPersistentHeader(
                            pinned: false,
                            delegate: _SliverAppBarDelegate(
                              child: _buildFeedTabs(context, state),
                            ),
                          ),
                        ];
                      },
                      body: TabBarView(
                        children: [
                          _buildTabPostList(context, 'Community', state, primaryColor),
                          _buildTabPostList(context, 'Following', state, primaryColor),
                          _buildTabPostList(context, 'Connections', state, primaryColor),
                          _buildTabPostList(context, 'Groups', state, primaryColor),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  List<PostModel> _getPostsForTab(String tabTitle, FeedLoaded state) {
    List<PostModel> posts;
    switch (tabTitle) {
      case 'Community':
        posts = List.from(state.allPosts);
        break;
      case 'Following':
        posts = state.allPosts.where((post) => post.user?.isFollowing == true).toList();
        break;
      case 'Connections':
        posts = state.allPosts.where((post) => post.user?.isFollowing == true && post.user?.isFollowedBy == true).toList();
        break;
      case 'Groups':
        posts = state.allPosts.where((post) =>
            post.audienceType.toLowerCase() == 'group' ||
            post.audienceType.toLowerCase() == 'groups').toList();
        break;
      default:
        posts = List.from(state.allPosts);
    }

    return posts;
  }

  Widget _buildTabPostList(BuildContext context, String tabTitle, FeedState state, Color primaryColor) {
    if (state is! FeedLoaded) {
      if (state is FeedFailure) {
        return RefreshIndicator(
          onRefresh: () async {
            context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
          },
          color: primaryColor,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),
                  const Icon(Icons.error_outline, color: Colors.grey, size: 48),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      state.error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Retry"),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    final posts = _getPostsForTab(tabTitle, state);

    if (posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
        },
        color: primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.feed_outlined, color: Colors.grey[400], size: 48),
                  const SizedBox(height: 16),
                  Text(
                    tabTitle == 'Groups'
                        ? "No group posts yet"
                        : tabTitle == 'Connections'
                            ? "No posts from connections yet"
                            : tabTitle == 'Following'
                                ? "No posts from users you follow yet"
                                : "No posts available",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600], fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _KeepAliveWrapper(
      child: RefreshIndicator(
        onRefresh: () async {
          context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
        },
        color: primaryColor,
        child: NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
              final bloc = context.read<FeedBloc>();
              if (bloc.state is FeedLoaded) {
                final loadedState = bloc.state as FeedLoaded;
                if (!loadedState.hasReachedMax && !loadedState.isLoadingMore) {
                  bloc.add(LoadMoreFeedRequested());
                }
              }
            }
            return false;
          },
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 5, bottom: 20),
              cacheExtent: 600,
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              itemCount: posts.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == posts.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(color: Color(0xfff50083)),
                    ),
                  );
                }
                final post = posts[index];
                return RepaintBoundary(
                  key: ValueKey(post.id),
                  child: PostCard(
                    post: post,
                    primaryColor: primaryColor,
                    state: state,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedTabs(BuildContext context, FeedState state) {
    final Color primaryColor = const Color(0xfff50083);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TabBar(
        isScrollable: false,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        labelColor: primaryColor,
        unselectedLabelColor: Colors.black54,
        indicatorColor: primaryColor,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 11),
        tabs: const [
          Tab(text: 'Community'),
          Tab(text: 'Following'),
          Tab(text: 'Connections'),
          Tab(text: 'Groups'),
        ],
      ),
    );
  }
}

class _KeepAliveWrapper extends StatefulWidget {
  final Widget child;

  const _KeepAliveWrapper({required this.child});

  @override
  State<_KeepAliveWrapper> createState() => _KeepAliveWrapperState();
}

class _KeepAliveWrapperState extends State<_KeepAliveWrapper> with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }

  @override
  bool get wantKeepAlive => true;
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SliverAppBarDelegate({required this.child});

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
