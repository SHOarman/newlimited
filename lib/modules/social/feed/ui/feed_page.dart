import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/create_post_section.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_stories_section.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_card.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/notifications/notification_badge_controller.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  /// Signal incremented when clicking the Web brand logo to return to the top
  /// of the Community feed and force-refresh content (Facebook Web style).
  static final ValueNotifier<int> homeRefreshSignal = ValueNotifier<int>(0);
  static final ValueNotifier<bool> isHomeRefreshing = ValueNotifier<bool>(false);

  static void triggerHomeRefresh(BuildContext context) {
    isHomeRefreshing.value = true;
    try {
      context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
    } catch (_) {
      isHomeRefreshing.value = false;
    }
    NotificationBadgeController.instance.refreshUnreadCount(force: true);
    homeRefreshSignal.value = homeRefreshSignal.value + 1;
  }

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage>
    with SingleTickerProviderStateMixin {
  static const Color _primaryColor = Color(0xfff50083);
  static const List<String> _tabTitles = [
    'Community',
    'Following',
    'Connections',
    'Groups',
  ];
  static const List<String> _apiTabs = [
    'all',
    'following',
    'connections',
    'groups',
  ];

  late final TabController _tabController;
  final ScrollController _outerScrollController = ScrollController();
  final GlobalKey<NestedScrollViewState> _nestedScrollKey =
      GlobalKey<NestedScrollViewState>();

  @override
  void initState() {
    super.initState();
    // Smooth 420ms glide when tapping tabs or settling after a swipe.
    _tabController = TabController(
      length: _tabTitles.length,
      vsync: this,
      animationDuration: const Duration(milliseconds: 420),
    );
    _tabController.addListener(_handleTabSettled);
    FeedPage.homeRefreshSignal.addListener(_handleHomeRefreshSignal);
  }

  @override
  void dispose() {
    FeedPage.homeRefreshSignal.removeListener(_handleHomeRefreshSignal);
    _tabController.removeListener(_handleTabSettled);
    _tabController.dispose();
    _outerScrollController.dispose();
    super.dispose();
  }

  void _handleHomeRefreshSignal() {
    if (!mounted) return;
    if (_tabController.index != 0) {
      _tabController.animateTo(0);
    }
    final inner = _nestedScrollKey.currentState?.innerController;
    if (inner != null && inner.hasClients && inner.offset > 0) {
      inner.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
    if (_outerScrollController.hasClients && _outerScrollController.offset > 0) {
      _outerScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleTabSettled() {
    // Only adjust outer header AFTER a swipe/tap finishes so swiping is never
    // interrupted or rebuilt mid-gesture.
    if (_tabController.indexIsChanging) return;
    final state = context.read<FeedBloc>().state;
    _restoreHeaderIfEmptyTab(state, _tabController.index);
  }

  void _restoreHeaderIfEmptyTab(FeedState state, int tabIndex) {
    if (state is! FeedLoaded) return;
    final tabData = state.tabData(_apiTabs[tabIndex], isReels: false);
    if (tabData.posts.isEmpty &&
        _outerScrollController.hasClients &&
        _outerScrollController.offset > 0) {
      _outerScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<FeedBloc>();
    final currentToken = getIt<AuthLocalDataSource>().cachedToken;
    final currentUserId = getIt<AuthLocalDataSource>().getUserIdSync();
    if (currentToken != null && currentToken.isNotEmpty) {
      final currentState = bloc.state;
      if (currentState is FeedInitial) {
        bloc.add(FeedRequested());
      } else if (currentState is FeedLoaded &&
          currentUserId != null &&
          currentUserId.isNotEmpty &&
          currentState.userId != null &&
          currentState.userId!.isNotEmpty &&
          currentState.userId != currentUserId) {
        bloc
          ..add(ResetFeedRequested())
          ..add(FeedRequested(forceRefresh: true));
      }
    }

    return BlocProvider<GroupBloc>(
      create: (_) => getIt<GroupBloc>(),
      child: BlocConsumer<FeedBloc, FeedState>(
        listener: (context, state) {
          if (state is FeedLoaded || state is FeedFailure) {
            if (FeedPage.isHomeRefreshing.value) {
              FeedPage.isHomeRefreshing.value = false;
            }
          }
          if (state is FeedFailure) {
            final lowerError = state.error.toLowerCase();
            final isUnauthorized = lowerError.contains("unauthorized") ||
                lowerError.contains("401") ||
                lowerError.contains("signature is invalid");
            final hasToken =
                getIt<AuthLocalDataSource>().cachedToken?.isNotEmpty == true;
            if (isUnauthorized && !hasToken) {
              resetUserSessionState(context);
              context.go(AppRoutes.login);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.error),
                  backgroundColor: Colors.red,
                  action: SnackBarAction(
                    label: 'Retry',
                    textColor: Colors.white,
                    onPressed: () {
                      context
                          .read<FeedBloc>()
                          .add(FeedRequested(forceRefresh: true));
                    },
                  ),
                ),
              );
            }
          }
        },
        builder: (context, state) {
          if (state is FeedLoading) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            );
          }

          final bool isMobileWidth = MediaQuery.of(context).size.width < 900;

          return ValueListenableBuilder<bool>(
            valueListenable: FeedPage.isHomeRefreshing,
            builder: (context, isLogoRefreshing, child) {
              return Stack(
                children: [
                  child!,
                  if (isLogoRefreshing)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          color: Colors.white.withValues(alpha: 0.45),
                          alignment: Alignment.center,
                          child: Container(
                            width: 54,
                            height: 54,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const CircularProgressIndicator(
                              strokeWidth: 3,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0 &&
                        notification.metrics.axis == Axis.vertical) {
                      _restoreHeaderIfEmptyTab(state, _tabController.index);
                    }
                    return false;
                  },
                  child: NestedScrollView(
                    key: _nestedScrollKey,
                    controller: _outerScrollController,
                    headerSliverBuilder: (context, innerBoxIsScrolled) {
                      return [
                        if (isMobileWidth)
                          SliverToBoxAdapter(
                            child: CreatePostSection(
                              state: state,
                              primaryColor: _primaryColor,
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: FeedStoriesSection(
                            state: state,
                            primaryColor: _primaryColor,
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _SliverAppBarDelegate(
                            child: _buildFeedTabs(),
                          ),
                        ),
                      ];
                    },
                    body: TabBarView(
                      controller: _tabController,
                      children: List.generate(
                        _tabTitles.length,
                        (i) => _buildTabPostList(
                          context,
                          _tabTitles[i],
                          _apiTabs[i],
                          state,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabPostList(
    BuildContext context,
    String tabTitle,
    String apiTab,
    FeedState state,
  ) {
    if (state is! FeedLoaded) {
      if (state is FeedFailure) {
        return RefreshIndicator(
          onRefresh: () async {
            context.read<FeedBloc>().add(FeedRequested(forceRefresh: true));
          },
          color: _primaryColor,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                      context
                          .read<FeedBloc>()
                          .add(FeedRequested(forceRefresh: true));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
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

    return _FeedTabContent(
      key: PageStorageKey<String>('feed_tab_$apiTab'),
      tabTitle: tabTitle,
      apiTab: apiTab,
      state: state,
      primaryColor: _primaryColor,
    );
  }

  Widget _buildFeedTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TabBar(
        controller: _tabController,
        isScrollable: false,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        labelColor: _primaryColor,
        unselectedLabelColor: Colors.black54,
        indicatorColor: _primaryColor,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.normal, fontSize: 11),
        onTap: (index) {
          if (index == _tabController.index &&
              _outerScrollController.hasClients &&
              _outerScrollController.offset > 0) {
            _outerScrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
            );
          }
        },
        tabs: _tabTitles.map((t) => Tab(text: t)).toList(),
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
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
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
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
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
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            physics: const AlwaysScrollableScrollPhysics(),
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
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent
                ? const Color(0xFFE5E7EB)
                : Colors.transparent,
          ),
        ),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
