import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/stories/create_stories_page.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_block.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_event.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_state.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/modules/social/posts/create/ui/create_post_page.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/stories/highlight/ui/widgets/create_highlight_popup.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/modules/social/comments/domain/comment_repository.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';

final Set<String> localViewedStoryIds = {};

class StoryPlayerPage extends StatelessWidget {
  final List<StoryModel> stories;
  final UserStoryGroup group;
  final bool isHighlight;
  final List<UserStoryGroup>? allGroups;
  final int initialGroupIndex;

  const StoryPlayerPage({
    super.key,
    required this.stories,
    required this.group,
    this.isHighlight = false,
    this.allGroups,
    this.initialGroupIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final activeStories = isHighlight
        ? stories
        : stories.where((s) => s.expiredAt.isAfter(DateTime.now())).toList();
    if (activeStories.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            "No stories available",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }
    return BlocProvider(
      create: (context) => StoryBloc(getIt()),
      child: StoryPlayerView(
        stories: activeStories,
        group: group,
        allGroups: allGroups,
        initialGroupIndex: initialGroupIndex,
      ),
    );
  }
}

class StoryPlayerView extends StatefulWidget {
  final List<StoryModel> stories;
  final UserStoryGroup group;
  final List<UserStoryGroup>? allGroups;
  final int initialGroupIndex;

  const StoryPlayerView({
    super.key,
    required this.stories,
    required this.group,
    this.allGroups,
    this.initialGroupIndex = 0,
  });

  @override
  State<StoryPlayerView> createState() => _StoryPlayerViewState();
}

class _StoryPlayerViewState extends State<StoryPlayerView> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final FocusNode _commentFocusNode = FocusNode();
  final TextEditingController _quickCommentController = TextEditingController();
  int _currentIndex = 0;
  bool _isOwnStory = false;
  bool _isLoading = false;
  bool _isSwitchingUser = false;
  int _modalPauseCount = 0;
  DateTime? _touchStartTime;

  void _pauseForModal() {
    _modalPauseCount++;
    _animController.stop();
  }

  void _resumeFromModal() {
    if (_modalPauseCount > 0) _modalPauseCount--;
    _resumeIfAllowed();
  }

  void _resumeIfAllowed() {
    if (_modalPauseCount == 0 &&
        mounted &&
        !_isLoading &&
        !_isSwitchingUser &&
        !_commentFocusNode.hasFocus) {
      _animController.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _animController = AnimationController(vsync: this);

    // Pause story timer whenever the comment box has keyboard focus; resume when dismissed
    _commentFocusNode.addListener(_onCommentFocusChanged);

    // Start at the first unseen story (fallback to index 0 if all are seen)
    final firstUnseenIdx = widget.stories.indexWhere(
      (s) => !s.isViewed && !localViewedStoryIds.contains(s.id),
    );
    _currentIndex = firstUnseenIdx >= 0 ? firstUnseenIdx : 0;

    _checkOwnership();
    _loadStory(story: widget.stories[_currentIndex]);

    // Pre-fetch friends in case they view the sheet
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StoryBloc>().add(FetchFriendsData());
    });

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animController.stop();
        _animController.reset();
        _goToNextStoryOrUser();
      }
    });
  }

  void _onCommentFocusChanged() {
    if (!mounted) return;
    setState(() {});
    if (_commentFocusNode.hasFocus) {
      _animController.stop();
    } else {
      _resumeIfAllowed();
    }
  }

  Future<void> _sendQuickComment(StoryModel story) async {
    final text = _quickCommentController.text.trim();
    if (text.isEmpty) return;
    _quickCommentController.clear();
    _commentFocusNode.unfocus();
    try {
      await getIt<CommentRepository>().sendStoriesComment(story.id, text);
      if (mounted) {
        setState(() {
          widget.stories[_currentIndex] = story.copyWith(
            totalComments: story.totalComments + 1,
          );
        });
      }
      Fluttertoast.showToast(msg: "Comment sent!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to send comment");
    }
  }

  void _goToNextStoryOrUser() {
    if (_isSwitchingUser) return;
    if (_currentIndex + 1 < widget.stories.length) {
      setState(() {
        _currentIndex++;
        _loadStory(story: widget.stories[_currentIndex]);
      });
    } else {
      final groups = widget.allGroups;
      if (groups != null && widget.initialGroupIndex + 1 < groups.length) {
        _openAdjacentUserStory(widget.initialGroupIndex + 1);
      } else if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _goToPreviousStoryOrUser() {
    if (_isSwitchingUser) return;
    if (_currentIndex - 1 >= 0) {
      setState(() {
        _currentIndex--;
        _loadStory(story: widget.stories[_currentIndex]);
      });
    } else {
      final groups = widget.allGroups;
      if (groups != null && widget.initialGroupIndex - 1 >= 0) {
        _openAdjacentUserStory(widget.initialGroupIndex - 1);
      } else {
        _resumeIfAllowed();
      }
    }
  }

  Future<void> _openAdjacentUserStory(int targetGroupIndex) async {
    final groups = widget.allGroups;
    if (groups == null || targetGroupIndex < 0 || targetGroupIndex >= groups.length) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    setState(() => _isSwitchingUser = true);
    _animController.stop();

    try {
      final nextGroup = groups[targetGroupIndex];
      final feedRepository = getIt<FeedRepository>();
      final list = await feedRepository
          .getUserStories(nextGroup.user.id)
          .timeout(const Duration(seconds: 10));
      final nextStories = list.whereType<StoryModel>().toList();

      if (!mounted) return;

      if (nextStories.isNotEmpty) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 160),
            pageBuilder: (_, __, ___) => StoryPlayerPage(
              stories: nextStories,
              group: nextGroup,
              allGroups: groups,
              initialGroupIndex: targetGroupIndex,
            ),
            transitionsBuilder: (_, animation, __, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      } else {
        // Skip empty user group automatically
        final step = targetGroupIndex > widget.initialGroupIndex ? 1 : -1;
        final nextIdx = targetGroupIndex + step;
        if (nextIdx >= 0 && nextIdx < groups.length) {
          _isSwitchingUser = false;
          _openAdjacentUserStory(nextIdx);
        } else {
          Navigator.of(context).pop();
        }
      }
    } catch (_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void dispose() {
    _commentFocusNode.removeListener(_onCommentFocusChanged);
    _commentFocusNode.dispose();
    _quickCommentController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _animController.dispose();
    super.dispose();
  }

  void _loadStory({required StoryModel story}) {
    _animController.stop();
    _animController.reset();
    _animController.duration = Duration(
      seconds: story.type == 'video'
          ? (story.videoDuration > 0 ? story.videoDuration : 5)
          : 5,
    );
    if (story.type == 'text') {
      _isLoading = false;
      _animController.forward();
    } else {
      _isLoading = true;
      // Wait for image loading builder to trigger forward()
    }
    


    // Notify backend that this story was viewed (only for other users' stories)
    if (!_isOwnStory) {
      localViewedStoryIds.add(story.id);

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          try {
            final String? viewerId = await getIt<AuthLocalDataSource>().getUserId();
            if (mounted && viewerId != null && viewerId.isNotEmpty) {
              context.read<StoryBloc>().add(MarkStoryViewed(story.id, viewerId));
            }
          } catch (_) {}
        }
      });
    }
  }

  Future<void> _checkOwnership() async {
    try {
      final userId = await getIt<AuthLocalDataSource>().getUserId();
      if (mounted) {
        setState(() {
          _isOwnStory = widget.group.user.id == userId;
        });
      }
    } catch (e) {
      print("Error checking story ownership: $e");
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final duration = DateTime.now().difference(dateTime);
    if (duration.inDays > 0) {
      return '${duration.inDays}d ago';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hrs';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} mins';
    } else {
      return 'Just now';
    }
  }

  Future<void> _saveStory(StoryModel story) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> savedList = prefs.getStringList('saved_stories') ?? [];
      
      bool alreadySaved = false;
      for (var item in savedList) {
        final Map<String, dynamic> decoded = jsonDecode(item);
        if (decoded['id'] == story.id) {
          alreadySaved = true;
          break;
        }
      }
      
      if (alreadySaved) {
        Fluttertoast.showToast(msg: "Story is already saved!");
        return;
      }
      
      final storyData = {
        'id': story.id,
        'type': story.type,
        'media_url': story.mediaUrl,
        'text_metadata': story.textMetadata,
        'thumbnail_url': story.thumbnailUrl,
        'is_viewed': story.isViewed,
        'allow_comments': story.allowComments,
        'allow_reactions': story.allowReactions,
        'has_reacted': story.hasReacted,
        'reaction_type': story.reactionType,
        'total_comments': story.totalComments,
        'total_reactions': story.totalReactions,
        'total_views': story.totalViews,
        'video_duration': story.videoDuration,
        'created_at': story.createdAt.toIso8601String(),
        'expired_at': story.expiredAt.toIso8601String(),
        'username': widget.group.user.username,
        'avatar_url': widget.group.user.avatarUrl,
        'full_name': widget.group.user.fullName,
      };
      
      savedList.add(jsonEncode(storyData));
      await prefs.setStringList('saved_stories', savedList);
      Fluttertoast.showToast(msg: "Story saved successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to save story: $e");
    }
  }



  @override
  Widget build(BuildContext context) {
    final storyModel = widget.stories[_currentIndex];
    final bool isWide = kIsWeb && MediaQuery.of(context).size.width > 600;

    final Widget playerContent = BlocConsumer<StoryBloc, StoryState>(
        listener: (context, state) {
          if (state is StoryFinished) {
            Navigator.pop(context);
          }

          if (state is StoryReactionSuccess && state.storyId == storyModel.id) {
            try {
              widget.stories[_currentIndex] = storyModel.copyWith(
                hasReacted: state.reaction.isNotEmpty,
                reactionType: state.reaction.isNotEmpty ? state.reaction : null,
              );
            } catch (e) {
              print("💡 Unable to mutate widget.stories: $e");
            }
            getIt<AuthLocalDataSource>().getUserId().then((userId) {
              if (userId != null && userId.isNotEmpty) {
                localStoryUserReactions.putIfAbsent(storyModel.id, () => {})[userId] = state.reaction;
              }
              if (_isOwnStory && context.mounted) {
                context.read<StoryBloc>().add(FetchStoryViewers(storyModel.id));
              }
            });
          }
        },
        builder: (context, state) {
          return GestureDetector(
                onTapDown: (details) {
                  _animController.stop();
                  _touchStartTime = DateTime.now();
                },
                onTapUp: (details) {
                  // If user is typing a comment, tapping the story closes keyboard & resumes timer
                  if (_commentFocusNode.hasFocus) {
                    _commentFocusNode.unfocus();
                    return;
                  }
                  final duration = _touchStartTime != null
                      ? DateTime.now().difference(_touchStartTime!)
                      : Duration.zero;
                  if (duration.inMilliseconds < 300) {
                    final double screenWidth = MediaQuery.of(context).size.width;
                    final double dx = details.globalPosition.dx;

                    if (dx < screenWidth / 3) {
                      // Tap Left third: previous slide or previous user's story
                      _goToPreviousStoryOrUser();
                    } else if (dx > 2 * screenWidth / 3) {
                      // Tap Right third: next slide or next user's story
                      _goToNextStoryOrUser();
                    } else {
                      // Middle tap: just resume
                      _resumeIfAllowed();
                    }
                  } else {
                    // Release after hold: resume timer
                    _resumeIfAllowed();
                  }
                },
                onTapCancel: () {
                  _resumeIfAllowed();
                },
                child: Stack(
                  children: [
                    // 1. MAIN BACKGROUND CONTENT
                    _buildStoryContent(storyModel),

                    // 2. TOP OVERLAY: Progress Indicators, User Profile Info & Close/Menu Buttons
                    SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _animController,
                            builder: (context, child) {
                              return _buildProgressBar(_animController.value);
                            },
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundImage: widget.group.user.avatarUrl.isNotEmpty
                                      ? NetworkImage(widget.group.user.avatarUrl)
                                      : null,
                                  backgroundColor: Colors.white24,
                                  child: widget.group.user.avatarUrl.isEmpty
                                      ? const Icon(Icons.person, color: Colors.white, size: 20)
                                      : null,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              widget.group.user.fullName.isNotEmpty
                                                  ? widget.group.user.fullName
                                                  : widget.group.user.username,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                              ),
                                            ),
                                          ),
                                          if (widget.group.user.isVerified) ...[
                                            const SizedBox(width: 4),
                                            const VerifiedBadge(size: 15),
                                          ],
                                          const SizedBox(width: 8),
                                          Text(
                                            _getTimeAgo(storyModel.createdAt),
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: const [
                                          Icon(Icons.music_note, color: Colors.white70, size: 10),
                                          SizedBox(width: 2),
                                          Expanded(
                                            child: Text(
                                              "Anshuman Sharma • Original Audio",
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10,
                                                overflow: TextOverflow.ellipsis,
                                                shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 24),
                                  onPressed: () {
                                    _showMoreSheet(context, state);
                                  },
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(8),
                                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3. BOTTOM INFO & ACTIONS
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 20,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (storyModel.textMetadata.isNotEmpty && storyModel.type != 'text')
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text(
                                storyModel.textMetadata,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          const SizedBox(height: 8),
                          if (_isOwnStory)
                            _buildOwnStoryBottomBar(context, storyModel, state)
                          else
                            _buildOtherStoryBottomBar(context, storyModel, state),
                        ],
                      ),
                    ),
                  ],
                ),
              );
        },
      );

    if (isWide) {
      return Scaffold(
        backgroundColor: const Color(0xFF18191A),
        body: Center(
          child: Container(
            width: 420,
            height: 740,
            margin: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Scaffold(
              backgroundColor: Colors.black,
              body: playerContent,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: playerContent,
    );
  }

  void _showMoreSheet(BuildContext context, StoryState state) {
    _pauseForModal();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _moreOptionTile(
              Icons.info_outline,
              "Report",
              isDestructive: true,
              onTap: () {
                Navigator.pop(modalCtx);
              },
            ),
            _moreOptionTile(
              Icons.bookmark_border,
              "Save",
              onTap: () {
                Navigator.pop(modalCtx);
                _saveStory(widget.stories[_currentIndex]);
              },
            ),
            _moreOptionTile(
              Icons.copy,
              "Copy Link",
              onTap: () {
                Navigator.pop(modalCtx);
              },
            ),
            _moreOptionTile(
              Icons.share_outlined,
              "Share to...",
              onTap: () {
                _pauseForModal();
                Navigator.pop(modalCtx);
                context.read<StoryBloc>().add(FetchFriendsData());
                _showShareSheet(context, state, alreadyPaused: true);
              },
            ),
            _moreOptionTile(
              Icons.block_flipped,
              "Not interested",
              onTap: () {
                Navigator.pop(modalCtx);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    ).then((_) => _resumeFromModal());
  }

  Widget _moreOptionTile(
    IconData icon,
    String label, {
    bool isDestructive = false,
    Function()? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: isDestructive ? Colors.red : Colors.black),
      title: Text(
        label,
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black,
          fontWeight: isDestructive ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onTap: onTap,
    );
  }

  String _getEmoji(String? reaction) {
    if (reaction == null || reaction.isEmpty) return '';
    final r = reaction.toLowerCase();
    if (r == 'love' || r == 'heart' || r == '❤️') return '❤️';
    if (r == 'appreciate' || r == '🙏') return '🙏';
    if (r == 'congratulations' || r == '🎉') return '🎉';
    if (r == 'learned' || r == '🧠') return '🧠';
    if (r == 'insightful' || r == '💡') return '💡';
    if (r == 'wow' || r == '😮') return '😮';
    if (r == 'disagree' || r == '👎') return '👎';
    if (r == 'like' || r == 'thumbs_up' || r == '👍') return '👍';
    return reaction;
  }

  void _showViewersSheet(BuildContext context, StoryModel story) {
    _pauseForModal();
    final storyBloc = context.read<StoryBloc>();
    storyBloc.add(FetchStoryViewers(story.id));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return BlocBuilder<StoryBloc, StoryState>(
          bloc: storyBloc,
          builder: (context, state) {
            List<StoryViewerModel> viewers = [];
            bool isLoading = state is StoryViewersLoading;
            
            if (state is StoryViewersLoaded) {
              viewers = state.viewers;
            }
            
            return Container(
              height: MediaQuery.of(context).size.height * 0.6,
              decoration: BoxDecoration(
                color: Colors.grey[900]?.withValues(alpha: 0.95),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: Colors.white12, width: 0.5),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "${story.totalViews} Viewers",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white70),
                          onPressed: () => Navigator.pop(context),
                        )
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator(color: Color(0xfff50083)))
                        : viewers.isEmpty
                            ? const Center(
                                child: Text(
                                  "No viewers yet",
                                  style: TextStyle(color: Colors.white54, fontSize: 14),
                                ),
                              )
                            : ListView.builder(
                                itemCount: viewers.length,
                                itemBuilder: (context, index) {
                                  final viewer = viewers[index];
                                  final emoji = _getEmoji(viewer.reaction);
                                  
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                                    leading: Stack(
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor: Colors.grey[800],
                                          backgroundImage: viewer.avatarUrl.isNotEmpty
                                              ? NetworkImage(viewer.avatarUrl)
                                              : null,
                                          child: viewer.avatarUrl.isEmpty
                                              ? const Icon(Icons.person, color: Colors.white54)
                                              : null,
                                        ),
                                        if (emoji.isNotEmpty)
                                          Positioned(
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: const BoxDecoration(
                                                color: Colors.black87,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                emoji,
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    title: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            viewer.fullName.isNotEmpty ? viewer.fullName : viewer.username,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                          ),
                                        ),
                                        if (viewer.isVerified) ...[
                                          const SizedBox(width: 4),
                                          const VerifiedBadge(size: 14),
                                        ],
                                      ],
                                    ),
                                    subtitle: viewer.username.isNotEmpty
                                        ? Text(
                                            "@${viewer.username}",
                                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                                          )
                                        : null,
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (emoji.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(right: 12.0),
                                            child: Text(
                                              emoji,
                                              style: const TextStyle(fontSize: 20),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((_) => _resumeFromModal());
  }

  void _showShareSheet(
    BuildContext context,
    StoryState state, {
    bool alreadyPaused = false,
  }) {
    if (!alreadyPaused) {
      _pauseForModal();
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const TextField(
                  decoration: InputDecoration(
                    icon: Icon(Icons.search, color: Colors.grey),
                    hintText: "Search",
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _shareActionIcon(Icons.link, "Copy link"),
                  _shareActionIcon(Icons.file_upload_outlined, "Share to..."),
                  _shareActionIcon(Icons.add_box_outlined, "Add to story"),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: state is FriendsLoaded ? state.friends.length : 0,
                itemBuilder: (context, index) {
                  final friend = (state as FriendsLoaded).friends[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.grey[300],
                      backgroundImage: friend.avatarUrl.isNotEmpty
                          ? NetworkImage(friend.avatarUrl)
                          : null,
                    ),
                    title: Text(friend.name.isNotEmpty ? friend.name : friend.username),
                    subtitle: Text(friend.username),
                    trailing: ElevatedButton(
                      onPressed: () {
                        context.read<StoryBloc>().add(StoryShared(widget.stories[_currentIndex].id));
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        "Send",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).then((_) => _resumeFromModal());
  }

  Widget _shareActionIcon(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Icon(icon, size: 24),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _buildStoryContent(StoryModel storyModel) {
    if (storyModel.type == 'text') {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF833ab4), Color(0xFFfd1d1d), Color(0xFFfcb045)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            storyModel.textMetadata.isNotEmpty
                ? storyModel.textMetadata
                : "No text data",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black45, blurRadius: 10)],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (storyModel.mediaUrl.isNotEmpty)
            Image.network(
              storyModel.mediaUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const SizedBox(),
            ),
          if (storyModel.mediaUrl.isNotEmpty)
            BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
              child: Container(
                color: Colors.black.withValues(alpha: 0.4),
              ),
            ),
          SizedBox.expand(
            child: storyModel.mediaUrl.isNotEmpty
                ? Image.network(
                    storyModel.mediaUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) {
                        return child;
                      }
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              color: Colors.white,
                            ),
                            SizedBox(height: 12),
                            Text(
                              "Loading story...",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                      if (frame != null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && _isLoading) {
                            setState(() {
                              _isLoading = false;
                            });
                            _resumeIfAllowed();
                          }
                        });
                      }
                      return child;
                    },
                    errorBuilder: (context, error, stackTrace) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _isLoading) {
                          setState(() {
                            _isLoading = false;
                          });
                          _resumeIfAllowed();
                        }
                      });
                      return Container(
                        color: Colors.grey[900],
                        child: const Icon(Icons.broken_image, color: Colors.white38),
                      );
                    },
                  )
                : Container(color: Colors.black),
          ),
          if (storyModel.textMetadata.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  storyModel.textMetadata,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 15),
                      Shadow(color: Colors.black87, blurRadius: 15),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      );
    }
  }

  Widget _buildProgressBar(double progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        children: List.generate(widget.stories.length, (index) {
          double value = 0.0;
          if (index < _currentIndex) {
            value = 1.0;
          } else if (index == _currentIndex) {
            value = progress;
          }
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: value,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                  minHeight: 2.5,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }



  Widget _buildOwnStoryBottomBar(BuildContext context, StoryModel story, StoryState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => _showViewersSheet(context, story),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 24),
                  const SizedBox(width: 4),
                  Text(
                    "${story.totalViews} viewers",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
            ),
            if (story.allowComments) ...[
              const SizedBox(width: 16),
              InkWell(
                onTap: () => _showCommentSheet(context, story.id),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.comment, color: Colors.white, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      story.totalComments > 0
                          ? "Comments (${story.totalComments})"
                          : "Comments",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                _pauseForModal();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CreateStoryPage()),
                ).then((_) => _resumeFromModal());
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.add_box_outlined, color: Colors.white, size: 24),
                  SizedBox(height: 4),
                  Text(
                    "Add New",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                context.read<StoryBloc>().add(FetchFriendsData());
                _showShareSheet(context, state);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.send_outlined, color: Colors.white, size: 24),
                  SizedBox(height: 4),
                  Text(
                    "Share",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                _pauseForModal();
                final bool isWide = MediaQuery.of(context).size.width > 600;
                if (isWide) {
                  showDialog(
                    context: context,
                    barrierColor: Colors.black.withValues(alpha: 0.4),
                    builder: (dialogContext) => Dialog(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: CreatePostPage(
                        userName: widget.group.user.username,
                      ),
                    ),
                  ).then((_) => _resumeFromModal());
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CreatePostPage(
                        userName: widget.group.user.username,
                      ),
                    ),
                  ).then((_) => _resumeFromModal());
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.ios_share, color: Colors.white, size: 24),
                  SizedBox(height: 4),
                  Text(
                    "Share as Post",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _showAddToHighlightSheet(context, story);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.star_border, color: Colors.white, size: 24),
                    SizedBox(height: 4),
                    Text(
                      "Highlight",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherStoryBottomBar(BuildContext context, StoryModel story, StoryState state) {
    final bool isTyping = _commentFocusNode.hasFocus;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: 7 Official Reactions (hidden while keyboard is open so comment box has full room)
          if (story.allowReactions && !isTyping) ...[
            GestureDetector(
              onHorizontalDragStart: (_) {},
              onHorizontalDragUpdate: (_) {},
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white12, width: 0.8),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _emojiReactionButton(story, "❤️", "love", Colors.red[700]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "🙏", "appreciate", Colors.pink[600]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "🎉", "congratulations", Colors.orange[700]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "🧠", "learned", Colors.indigo[600]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "💡", "insightful", Colors.amber[700]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "😮", "wow", Colors.purple[600]!),
                      const SizedBox(width: 8),
                      _emojiReactionButton(story, "👎", "disagree", Colors.blueGrey[700]!),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Bottom row: Comment input + Send button + Comments sheet button + Share
          Row(
            children: [
              if (story.allowComments)
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: isTyping ? const Color(0xfff50083) : Colors.white24,
                        width: isTyping ? 1.2 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _quickCommentController,
                            focusNode: _commentFocusNode,
                            onTap: () => _animController.stop(),
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: "Write a comment...",
                              hintStyle: TextStyle(color: Colors.white60, fontSize: 14),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                            ),
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendQuickComment(story),
                          ),
                        ),
                        if (isTyping)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: InkWell(
                              onTap: () => _sendQuickComment(story),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 34,
                                width: 34,
                                decoration: const BoxDecoration(
                                  color: Color(0xfff50083),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              else
                const Spacer(),

              if (!isTyping) ...[
                if (story.allowComments) ...[
                  const SizedBox(width: 8),
                  // Open Comments Sheet (view comments & reply)
                  GestureDetector(
                    onTap: () => _showCommentSheet(context, story.id),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white24, width: 0.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 19),
                          if (story.totalComments > 0) ...[
                            const SizedBox(width: 5),
                            Text(
                              "${story.totalComments}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                // Share / Reshare button
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.repeat, color: Colors.white, size: 20),
                    onPressed: () {
                      context.read<StoryBloc>().add(FetchFriendsData());
                      _showShareSheet(context, state);
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _emojiReactionButton(StoryModel story, String emoji, String reactionType, Color bgColor) {
    final bool isActive = (story.reactionType?.toLowerCase() == reactionType);
    return GestureDetector(
      onTap: () {
        context.read<StoryBloc>().add(StoryReactionSent(story.id, reactionType));
        Fluttertoast.showToast(
          msg: isActive ? "Reaction removed" : "Reacted $emoji",
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: isActive ? 42 : 34,
        width: isActive ? 42 : 34,
        decoration: BoxDecoration(
          color: isActive ? bgColor : Colors.white.withValues(alpha: 0.14),
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? const Color(0xfff50083) : Colors.transparent,
            width: isActive ? 2.5 : 0,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: const Color(0xfff50083).withValues(alpha: 0.65),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          emoji,
          style: TextStyle(fontSize: isActive ? 21 : 17),
        ),
      ),
    );
  }

  Future<List<HighlightData>> _fetchOwnHighlights() async {
    try {
      final userId = await getIt<AuthLocalDataSource>().getUserId();
      if (userId != null) {
        return await getIt<ProfileRepository>().getHighlights(userId);
      }
    } catch (e) {
      print("Error fetching own highlights: $e");
    }
    return [];
  }

  void _showAddToHighlightSheet(BuildContext context, StoryModel story) async {
    _pauseForModal();
    List<HighlightData> userHighlights = [];
    bool isLoading = true;
    bool hasFetched = false;
    final Set<String> selectedHighlightIds = {};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            if (!hasFetched) {
              hasFetched = true;
              _fetchOwnHighlights().then((list) {
                if (modalCtx.mounted) {
                  setModalState(() {
                    userHighlights = list;
                    isLoading = false;
                  });
                }
              });
            }

            return Material(
              color: Colors.grey[900]?.withValues(alpha: 0.96),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              clipBehavior: Clip.antiAlias,
              child: Container(
                height: MediaQuery.of(modalCtx).size.height * 0.52,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(color: Colors.white12, width: 0.5),
                ),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      height: 4,
                      width: 40,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Highlights",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70),
                            onPressed: () => Navigator.pop(modalCtx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    Expanded(
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xfff50083),
                              ),
                            )
                          : ListView(
                              children: [
                                ListTile(
                                  leading: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white54, width: 1.5),
                                    ),
                                    child: const Icon(Icons.add, color: Colors.white, size: 24),
                                  ),
                                  title: const Text(
                                    "New Highlight",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  onTap: () {
                                    // Hold an extra pause token BEFORE popping the sheet so the story timer never resumes while transitioning to the dialog.
                                    _pauseForModal();
                                    Navigator.pop(modalCtx);
                                    _showNewHighlightDialog(
                                      context,
                                      story,
                                      alreadyPaused: true,
                                    );
                                  },
                                ),
                                const Divider(color: Colors.white10),
                                ...userHighlights.map((highlight) {
                                  final h = highlight;
                                  final isSelected = selectedHighlightIds.contains(h.id);
                                  return ListTile(
                                    leading: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xfff50083)
                                              : Colors.transparent,
                                          width: isSelected ? 2.5 : 0,
                                        ),
                                      ),
                                      child: CircleAvatar(
                                        radius: 24,
                                        backgroundColor: isSelected
                                            ? const Color(0xfff50083).withValues(alpha: 0.18)
                                            : Colors.grey[800],
                                        backgroundImage:
                                            (h.coverMedia != null && h.coverMedia!.isNotEmpty)
                                                ? NetworkImage(h.coverMedia!)
                                                : null,
                                        child: (h.coverMedia == null || h.coverMedia!.isEmpty)
                                            ? Icon(
                                                Icons.star,
                                                color: isSelected
                                                    ? const Color(0xfff50083)
                                                    : Colors.white70,
                                              )
                                            : null,
                                      ),
                                    ),
                                    title: Text(
                                      h.title,
                                      style: TextStyle(
                                        color: isSelected
                                            ? const Color(0xfff50083)
                                            : Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      "${h.storyCount} stories",
                                      style: TextStyle(
                                        color: isSelected
                                            ? const Color(0xfff50083).withValues(alpha: 0.8)
                                            : Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: Color(0xfff50083),
                                            size: 22,
                                          )
                                        : null,
                                    onTap: () async {
                                      setModalState(() {
                                        selectedHighlightIds.add(h.id);
                                      });
                                      final removed = await _addStoryToExistingHighlight(
                                        context,
                                        h,
                                        story,
                                      );
                                      if (removed && modalCtx.mounted) {
                                        setModalState(() {
                                          selectedHighlightIds.remove(h.id);
                                          userHighlights = userHighlights
                                              .where((item) => item.id != h.id)
                                              .toList();
                                        });
                                      }
                                    },
                                  );
                                }),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) => _resumeFromModal());
  }

  void _showNewHighlightDialog(
    BuildContext context,
    StoryModel story, {
    bool alreadyPaused = false,
  }) {
    if (!alreadyPaused) {
      _pauseForModal();
    }
    showCreateHighlightPopup(
      context: context,
      selectedStories: [story],
      onCreate: ({
        required String title,
        required String coverStoryId,
        required bool isPublic,
      }) async {
        await getIt<HighlightRepository>().createHighlight(
          title,
          [story.id],
          coverStoryId: coverStoryId.isNotEmpty ? coverStoryId : story.id,
          isPublic: isPublic,
        );
        ProfileBloc.clearCache();
        if (context.mounted) {
          try {
            context.read<ProfileBloc>().add(
              FetchProfileData(forceRefresh: true),
            );
          } catch (_) {}
        }
        Fluttertoast.showToast(msg: "Highlight '$title' created!");
      },
    ).then((_) => _resumeFromModal());
  }

  /// Returns `true` if the highlight no longer exists (404) and should be removed locally.
  Future<bool> _addStoryToExistingHighlight(
    BuildContext context,
    HighlightData highlight,
    StoryModel story,
  ) async {
    try {
      final details = await getIt<HighlightRepository>().fetchHighlightDetails(highlight.id);
      final storyIds = details.stories.map((s) => s.id).toList();

      if (storyIds.contains(story.id)) {
        Fluttertoast.showToast(msg: "Story is already in this highlight!");
        return false;
      }

      storyIds.add(story.id);

      await getIt<HighlightRepository>().updateHighlight(
        highlight.id,
        highlight.title,
        storyIds,
      );
      ProfileBloc.clearCache();
      if (context.mounted) {
        try {
          context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
        } catch (_) {}
      }
      Fluttertoast.showToast(msg: "Added to highlight '${highlight.title}'!");
      return false;
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        ProfileBloc.clearCache();
        if (context.mounted) {
          try {
            context.read<ProfileBloc>().add(RemoveProfileHighlight(highlight.id));
            context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
          } catch (_) {}
        }
        Fluttertoast.showToast(msg: "Highlight was already deleted");
        return true;
      } else if (e.statusCode == 403) {
        Fluttertoast.showToast(
          msg: "You do not have permission to edit this highlight",
        );
        return false;
      }
      Fluttertoast.showToast(msg: e.message);
      return false;
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to update highlight");
      return false;
    }
  }

  void _showCommentSheet(BuildContext context, String storyId) {
    _pauseForModal();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: CommentBottomSheet(
          postId: storyId,
          postOwnerId: widget.group.user.id,
          isStory: true,
          onTotalCommentsFetched: (totalCount) {
            if (mounted && _currentIndex < widget.stories.length && widget.stories[_currentIndex].id == storyId) {
              setState(() {
                widget.stories[_currentIndex] =
                    widget.stories[_currentIndex].copyWith(totalComments: totalCount);
              });
            }
          },
        ),
      ),
    ).then((_) => _resumeFromModal());
  }
}