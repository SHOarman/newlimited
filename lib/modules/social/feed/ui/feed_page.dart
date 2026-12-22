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

  String _apiTabForTitle(String tabTitle) {
    switch (tabTitle) {
      case 'Following':
        return 'following';
      case 'Connections':
        return 'connections';
      case 'Groups':
        return 'groups';
      case 'Community':
      default:
        return 'all';
    }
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

    final apiTab = _apiTabForTitle(tabTitle);
    return _FeedTabContent(
      key: PageStorageKey<String>('feed_tab_$apiTab'),
      tabTitle: tabTitle,
      apiTab: apiTab,
      state: state,
      primaryColor: primaryColor,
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

class _FeedTabContent extends StatefulWidget {
  final String tabTitle;
  final String apiTab;
  final FeedLoaded state;
  final Color primaryColor;

  const _FeedTabContent({
    super.key,
    required this.tabTitle,
    required this.apiTab,
    required this.state,
    required this.primaryColor,
  });

  @override
  State<_FeedTabContent> createState() => _FeedTabContentState();
}

class _FeedTabContentState extends State<_FeedTabContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  @override
  void didUpdateWidget(covariant _FeedTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureLoaded();
  }

  void _ensureLoaded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tabData = widget.state.tabData(widget.apiTab, isReels: false);
      if (!tabData.hasLoaded && !tabData.isLoading && tabData.error == null) {
        context.read<FeedBloc>().add(
              FeedTabRequested(tab: widget.apiTab, isReels: false),
            );
      }
    });
  }

  Future<void> _onRefresh() async {
    if (widget.apiTab == 'all') {
      context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
    } else {
      context.read<FeedBloc>().add(
            FeedTabRequested(
              tab: widget.apiTab,
              isReels: false,
              forceRefresh: true,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tabData = widget.state.tabData(widget.apiTab, isReels: false);
    final posts = tabData.posts;

    if (tabData.isLoading && posts.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: widget.primaryColor),
      );
    }

    if (tabData.error != null && posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        color: widget.primaryColor,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.grey, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    tabData.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _onRefresh,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Retry"),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (posts.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        color: widget.primaryColor,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.feed_outlined, color: Colors.grey[400], size: 48),
                  const SizedBox(height: 16),
                  Text(
                    widget.tabTitle == 'Groups'
                        ? "No group posts yet"
                        : widget.tabTitle == 'Connections'
                            ? "No posts from connections yet"
                            : widget.tabTitle == 'Following'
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

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: widget.primaryColor,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          if (scrollInfo.metrics.pixels >=
              scrollInfo.metrics.maxScrollExtent - 250) {
            final bloc = context.read<FeedBloc>();
            if (bloc.state is FeedLoaded) {
              final latestTab = (bloc.state as FeedLoaded)
                  .tabData(widget.apiTab, isReels: false);
              if (latestTab.hasNextPage &&
                  latestTab.nextCursor.isNotEmpty &&
                  !latestTab.isLoadingMore &&
                  !latestTab.isLoading) {
                bloc.add(
                  LoadMoreTabFeedRequested(tab: widget.apiTab, isReels: false),
                );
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
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            itemCount: posts.length + (tabData.isLoadingMore ? 1 : 0),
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
                key: ValueKey('${widget.apiTab}_${post.id}'),
                child: PostCard(
                  post: post,
                  primaryColor: widget.primaryColor,
                  state: widget.state,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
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
