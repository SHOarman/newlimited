import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/gestures.dart';
import 'package:limlit_new/core/utils/video_preloader.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/reel_item.dart';

class ReelsPage extends StatelessWidget {
  final List<PostModel>? videoPosts;
  final int? initialIndex;
  final bool isActive;

  const ReelsPage({
    super.key,
    this.videoPosts,
    this.initialIndex,
    this.isActive = true,
  });

  void _loadMore(BuildContext context) {
    final feedBloc = context.read<FeedBloc>();
    if (feedBloc.state is FeedLoaded) {
      final state = feedBloc.state as FeedLoaded;
      if (!state.hasReachedMax && !state.isLoadingMore) {
        feedBloc.add(LoadMoreFeedRequested());
      }
    }
  }

  List<PostModel> _filterVideoPosts(List<PostModel> allPosts, String filter) {
    List<PostModel> filtered;
    switch (filter) {
      case 'Community':
        filtered = allPosts;
        break;
      case 'Following':
        filtered = allPosts.where((post) => post.user?.isFollowing == true).toList();
        break;
      case 'Connections':
        filtered = allPosts.where((post) => post.user?.isFollowing == true && post.user?.isFollowedBy == true).toList();
        break;
      case 'Groups':
        filtered = allPosts
            .where((post) =>
                post.audienceType.toLowerCase() == 'group' ||
                post.audienceType.toLowerCase() == 'groups')
            .toList();
        break;
      default:
        filtered = allPosts;
    }
    return filtered
        .where((post) =>
            post.type == 'video' ||
            (post.media.isNotEmpty && post.media[0].mediaType == 'video'))
        .toList();
  }

  Widget _buildWebReelsSidebar(BuildContext context, FeedLoaded state) {
    final String selectedTab = state.appliedFilter ?? 'Community';
    final Color primaryColor = const Color(0xfff50083);
    final filters = ['Community', 'Following', 'Connections', 'Groups'];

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
              final targetIndex = filters.indexOf(title);
              if (targetIndex != -1) {
                context.read<FeedBloc>().add(FilterChanged(title));
                DefaultTabController.of(context).animateTo(targetIndex);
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

    if (!isActive) {
      VideoPreloader.disposeAll();
    }

    if (videoPosts != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: ReelSwiperWidget(
          posts: videoPosts!,
          isActive: isActive,
          initialIndex: initialIndex ?? 0,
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
          final communityVideos = _filterVideoPosts(state.allPosts, 'Community');
          final followingVideos = _filterVideoPosts(state.allPosts, 'Following');
          final connectionsVideos = _filterVideoPosts(state.allPosts, 'Connections');
          final groupsVideos = _filterVideoPosts(state.allPosts, 'Groups');

          final filters = ['Community', 'Following', 'Connections', 'Groups'];
          final currentFilterIndex = filters.indexOf(state.appliedFilter ?? 'Community');
          final initialTab = currentFilterIndex != -1 ? currentFilterIndex : 0;

          return DefaultTabController(
            key: ValueKey(state.appliedFilter ?? 'Community'),
            length: 4,
            initialIndex: initialTab,
            child: Builder(
              builder: (context) {
                final tabController = DefaultTabController.of(context);

                if (isWeb) {
                  return Scaffold(
                    backgroundColor: const Color(0xFF0F0F0F),
                    body: Row(
                      children: [
                        _buildWebReelsSidebar(context, state),
                        Expanded(
                          child: TabBarView(
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              ReelSwiperWidget(
                                posts: communityVideos,
                                isActive: isActive && (tabController.index == 0),
                                onLoadMore: () => _loadMore(context),
                              ),
                              ReelSwiperWidget(
                                posts: followingVideos,
                                isActive: isActive && (tabController.index == 1),
                                onLoadMore: () => _loadMore(context),
                              ),
                              ReelSwiperWidget(
                                posts: connectionsVideos,
                                isActive: isActive && (tabController.index == 2),
                                onLoadMore: () => _loadMore(context),
                              ),
                              ReelSwiperWidget(
                                posts: groupsVideos,
                                isActive: isActive && (tabController.index == 3),
                                onLoadMore: () => _loadMore(context),
                              ),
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
                        children: [
                          ReelSwiperWidget(
                            posts: communityVideos,
                            isActive: isActive && (tabController.index == 0),
                            onLoadMore: () => _loadMore(context),
                          ),
                          ReelSwiperWidget(
                            posts: followingVideos,
                            isActive: isActive && (tabController.index == 1),
                            onLoadMore: () => _loadMore(context),
                          ),
                          ReelSwiperWidget(
                            posts: connectionsVideos,
                            isActive: isActive && (tabController.index == 2),
                            onLoadMore: () => _loadMore(context),
                          ),
                          ReelSwiperWidget(
                            posts: groupsVideos,
                            isActive: isActive && (tabController.index == 3),
                            onLoadMore: () => _loadMore(context),
                          ),
                        ],
                      ),
                      _buildTopTabsOverlay(context, state),
                    ],
                  ),
                );
              },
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

  Widget _buildTopTabsOverlay(BuildContext context, FeedLoaded state) {
    String selectedTab = state.appliedFilter ?? 'Community';
    final Color primaryColor = const Color(0xfff50083);
    final filters = ['Community', 'Following', 'Connections', 'Groups'];

    Widget buildTabItem(String title) {
      final isSelected = selectedTab == title;
      return GestureDetector(
        onTap: () {
          final targetIndex = filters.indexOf(title);
          if (targetIndex != -1) {
            context.read<FeedBloc>().add(FilterChanged(title));
            DefaultTabController.of(context).animateTo(targetIndex);
          }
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
              buildTabItem('Community'),
              buildDivider(),
              buildTabItem('Following'),
              buildDivider(),
              buildTabItem('Connections'),
              buildDivider(),
              buildTabItem('Groups'),
            ],
          ),
        ),
      ),
    );
  }
}

class ReelSwiperWidget extends StatelessWidget {
  final List<PostModel> posts;
  final bool isActive;
  final int initialIndex;
  final VoidCallback? onLoadMore;

  final PageController _pageController;
  final ValueNotifier<int> _currentIndexNotifier;

  ReelSwiperWidget({
    super.key,
    required this.posts,
    required this.isActive,
    this.initialIndex = 0,
    this.onLoadMore,
  })  : _pageController = PageController(initialPage: initialIndex),
        _currentIndexNotifier = ValueNotifier<int>(initialIndex) {
    _preloadCurrentAndNext(initialIndex);
  }

  void _preloadCurrentAndNext(int index) {
    if (!isActive || posts.isEmpty) return;

    if (index < posts.length && posts[index].media.isNotEmpty) {
      VideoPreloader.preload(posts[index].media[0].url);
    }
    if (index + 1 < posts.length && posts[index + 1].media.isNotEmpty) {
      VideoPreloader.preload(posts[index + 1].media[0].url);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return const Center(
        child: Text(
          "No videos available.",
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: _currentIndexNotifier,
      builder: (context, currentIndex, child) {
        return Listener(
          onPointerSignal: (pointerSignal) {
            if (pointerSignal is PointerScrollEvent) {
              if (pointerSignal.scrollDelta.dy > 0) {
                if (_pageController.position.pixels < _pageController.position.maxScrollExtent) {
                  _pageController.nextPage(
                      duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                }
              } else if (pointerSignal.scrollDelta.dy < 0) {
                if (_pageController.position.pixels > 0) {
                  _pageController.previousPage(
                      duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                }
              }
            }
          },
          child: PageView.builder(
            scrollDirection: Axis.vertical,
            controller: _pageController,
            physics: const BouncingScrollPhysics(parent: PageScrollPhysics()),
            itemCount: posts.length,
            onPageChanged: (index) {
              _currentIndexNotifier.value = index;

              if (index + 1 < posts.length) {
                final nextPost = posts[index + 1];
                if (nextPost.media.isNotEmpty) {
                  VideoPreloader.preload(nextPost.media[0].url);
                }
              }

              if (index >= posts.length - 2 && onLoadMore != null) {
                onLoadMore!();
              }
            },
            itemBuilder: (context, index) {
              final post = posts[index];
              return ReelItem(
                key: ValueKey(post.id),
                post: post,
                isActive: isActive && (index == currentIndex),
              );
            },
          ),
        );
      },
    );
  }
}
