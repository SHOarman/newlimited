import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/gestures.dart';
import 'package:get/get.dart';
import 'package:limlit_new/core/utils/video_preloader.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/controllers/video_controller.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/reel_item.dart';

class ReelsPage extends StatefulWidget {
  final List<PostModel>? videoPosts;
  final int? initialIndex;
  final bool isActive;

  const ReelsPage({
    super.key,
    this.videoPosts,
    this.initialIndex,
    this.isActive = true,
  });

  @override
  State<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage>
    with SingleTickerProviderStateMixin {
  static const List<String> _tabTitles = [
    'Community',
    'Following',
    'Connections',
    'Groups',
  ];

  late final TabController _tabController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabTitles.length, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ReelsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      if (Get.isRegistered<VideoController>()) {
        Get.find<VideoController>().pauseAll();
      }
      VideoPreloader.disposeAll();
    }
  }

  void _onTabChanged() {
    final newIndex = _tabController.index;
    if (newIndex != _selectedIndex) {
      if (Get.isRegistered<VideoController>()) {
        Get.find<VideoController>().pauseAll();
      }
      setState(() {
        _selectedIndex = newIndex;
      });
      final feedState = context.read<FeedBloc>().state;
      if (feedState is FeedLoaded && widget.isActive) {
        final apiTab = _apiTabForTitle(_tabTitles[newIndex]);
        _ensureTabLoaded(context, feedState, apiTab);
      }
    }
  }

  static String _apiTabForTitle(String title) {
    switch (title) {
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

  void _ensureTabLoaded(BuildContext context, FeedLoaded state, String apiTab) {
    final tabData = state.tabData(apiTab, isReels: true);
    if (!tabData.hasLoaded && !tabData.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<FeedBloc>().add(
              FeedTabRequested(tab: apiTab, isReels: true),
            );
      });
    }
  }

  void _loadMoreTab(BuildContext context, String apiTab) {
    final feedBloc = context.read<FeedBloc>();
    if (feedBloc.state is FeedLoaded) {
      final tabData = (feedBloc.state as FeedLoaded).tabData(apiTab, isReels: true);
      if (tabData.hasNextPage &&
          tabData.nextCursor.isNotEmpty &&
          !tabData.isLoadingMore &&
          !tabData.isLoading) {
        feedBloc.add(LoadMoreTabFeedRequested(tab: apiTab, isReels: true));
      }
    }
  }

  Widget _buildWebReelsSidebar(BuildContext context, FeedLoaded state) {
    final String selectedTab = _tabTitles[_selectedIndex];
    final Color primaryColor = const Color(0xfff50083);

    Widget buildSidebarItem(String title, IconData icon) {
      final isSelected = selectedTab == title;
      String displayTitle = title;
      if (title == 'Community') displayTitle = 'For you';

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Material(
          color: isSelected ? const Color(0xFFFFF5F8) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: () {
              final targetIndex = _tabTitles.indexOf(title);
              if (targetIndex != -1) {
                _tabController.animateTo(targetIndex);
              }
            },
            leading: Icon(
              icon,
              color: isSelected ? primaryColor : Colors.grey[700],
              size: 22,
            ),
            title: Text(
              displayTitle,
              style: TextStyle(
                color: isSelected ? primaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
              ),
            ),
            dense: true,
            horizontalTitleGap: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
    }

    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 20, top: 24, bottom: 16),
            child: Text(
              "Reels",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          buildSidebarItem('Community', Icons.star_outline),
          buildSidebarItem('Following', Icons.videocam_outlined),
          buildSidebarItem('Connections', Icons.people_outline),
          buildSidebarItem('Groups', Icons.group_outlined),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isWeb = MediaQuery.of(context).size.width > 900;

    if (!widget.isActive) {
      VideoPreloader.disposeAll();
    }

    if (widget.videoPosts != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: ReelSwiperWidget(
          posts: widget.videoPosts!,
          isActive: widget.isActive,
          initialIndex: widget.initialIndex ?? 0,
        ),
      );
    }

    return BlocBuilder<FeedBloc, FeedState>(
      builder: (context, state) {
        if (state is FeedLoading) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: CircularProgressIndicator(color: Color(0xfff50083)),
            ),
          );
        }

        if (state is FeedLoaded) {
          if (widget.isActive) {
            final activeApiTab = _apiTabForTitle(_tabTitles[_selectedIndex]);
            _ensureTabLoaded(context, state, activeApiTab);
          }

          Widget buildReelTab(String apiTab, int tabIndex) {
            final tabIsActive = widget.isActive && (_selectedIndex == tabIndex);
            final tabData = state.tabData(apiTab, isReels: true);
            if (tabIsActive) {
              _ensureTabLoaded(context, state, apiTab);
            }
            if ((tabData.isLoading || !tabData.hasLoaded) && tabData.posts.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xfff50083)),
              );
            }
            return ReelSwiperWidget(
              key: ValueKey('reels_tab_$apiTab'),
              posts: tabData.posts,
              isActive: tabIsActive,
              onLoadMore: () => _loadMoreTab(context, apiTab),
            );
          }

          if (isWeb) {
            return Scaffold(
              backgroundColor: const Color(0xFF0F0F0F),
              body: Row(
                children: [
                  _buildWebReelsSidebar(context, state),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        buildReelTab('all', 0),
                        buildReelTab('following', 1),
                        buildReelTab('connections', 2),
                        buildReelTab('groups', 3),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                TabBarView(
                  controller: _tabController,
                  children: [
                    buildReelTab('all', 0),
                    buildReelTab('following', 1),
                    buildReelTab('connections', 2),
                    buildReelTab('groups', 3),
                  ],
                ),
                _buildTopTabsOverlay(context),
              ],
            ),
          );
        }

        return const Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Text(
              "Something went wrong.",
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopTabsOverlay(BuildContext context) {
    final Color primaryColor = const Color(0xfff50083);

    Widget buildTabItem(String title, int index) {
      final isSelected = _selectedIndex == index;
      return GestureDetector(
        onTap: () {
          _tabController.animateTo(index);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              child: Text(
                title,
                style: TextStyle(
                  color: isSelected ? primaryColor : Colors.white70,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
            ),
            if (isSelected)
              Container(
                height: 2,
                width: 32,
                color: primaryColor,
              )
            else
              const SizedBox(height: 2),
          ],
        ),
      );
    }

    Widget buildDivider() {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          '|',
          style: TextStyle(color: Colors.white30, fontSize: 12),
        ),
      );
    }

    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              buildTabItem('Community', 0),
              buildDivider(),
              buildTabItem('Following', 1),
              buildDivider(),
              buildTabItem('Connections', 2),
              buildDivider(),
              buildTabItem('Groups', 3),
            ],
          ),
        ),
      ),
    );
  }
}

class ReelSwiperWidget extends StatefulWidget {
  final List<PostModel> posts;
  final bool isActive;
  final int initialIndex;
  final VoidCallback? onLoadMore;

  const ReelSwiperWidget({
    super.key,
    required this.posts,
    required this.isActive,
    this.initialIndex = 0,
    this.onLoadMore,
  });

  @override
  State<ReelSwiperWidget> createState() => _ReelSwiperWidgetState();
}

class _ReelSwiperWidgetState extends State<ReelSwiperWidget> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.posts.isEmpty) {
      return const Center(
        child: Text(
          "No videos available.",
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    final safeIndex = _currentIndex.clamp(0, widget.posts.length - 1);

    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent) {
          if (pointerSignal.scrollDelta.dy > 0) {
            if (_pageController.hasClients &&
                _pageController.position.pixels < _pageController.position.maxScrollExtent) {
              _pageController.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          } else if (pointerSignal.scrollDelta.dy < 0) {
            if (_pageController.hasClients && _pageController.position.pixels > 0) {
              _pageController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          }
        }
      },
      child: PageView.builder(
        scrollDirection: Axis.vertical,
        controller: _pageController,
        physics: const BouncingScrollPhysics(parent: PageScrollPhysics()),
        itemCount: widget.posts.length,
        onPageChanged: (index) {
          // Immediately pause the previous reel before switching to the new one
          if (Get.isRegistered<VideoController>()) {
            final newUrl = widget.posts[index].media.isNotEmpty
                ? widget.posts[index].media[0].url
                : '';
            Get.find<VideoController>().pauseOthers(newUrl);
          }

          setState(() {
            _currentIndex = index;
          });

          if (index >= widget.posts.length - 2 && widget.onLoadMore != null) {
            widget.onLoadMore!();
          }
        },
        itemBuilder: (context, index) {
          final post = widget.posts[index];
          return ReelItem(
            key: ValueKey(post.id),
            post: post,
            isActive: widget.isActive && (index == safeIndex),
          );
        },
      ),
    );
  }
}
