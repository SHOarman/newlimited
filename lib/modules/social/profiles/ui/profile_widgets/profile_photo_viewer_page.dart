import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/comments/ui/comment_bottom_sheet.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/domain/feed_repository.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_bloc.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';

/// Facebook-style full-screen dark photo lightbox viewer.
///
/// Opens directly on the tapped photo (no collage or white PostDetails sheet),
/// supports pinch-to-zoom, swipe left/right across all profile photos, tap to
/// toggle overlays, and clean dark bottom actions (Like, Comment, Save).
class ProfilePhotoViewerPage extends StatefulWidget {
  final List<ProfilePhotoItem> photos;
  final int initialIndex;
  final ProfileModel owner;
  final ProfileBloc? profileBloc;

  const ProfilePhotoViewerPage({
    super.key,
    required this.photos,
    required this.initialIndex,
    required this.owner,
    this.profileBloc,
  });

  @override
  State<ProfilePhotoViewerPage> createState() => _ProfilePhotoViewerPageState();
}

class _ProfilePhotoViewerPageState extends State<ProfilePhotoViewerPage> {
  static const Color _primaryColor = Color(0xFFF50083);

  late final PageController _pageController;
  late List<ProfilePhotoItem> _photos;
  late int _currentIndex;
  bool _showChrome = true;
  bool _isCaptionExpanded = false;
  bool _isZoomed = false;
  final Map<int, TransformationController> _zoomControllers = {};

  @override
  void initState() {
    super.initState();
    _photos = List<ProfilePhotoItem>.from(widget.photos);
    _currentIndex = widget.initialIndex.clamp(
      0,
      (_photos.length - 1).clamp(0, _photos.length),
    );
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _zoomControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TransformationController _controllerFor(int index) {
    return _zoomControllers.putIfAbsent(index, () {
      final c = TransformationController();
      c.addListener(() {
        if (!mounted) return;
        final scale = c.value.getMaxScaleOnAxis();
        final zoomed = scale > 1.05;
        if (zoomed != _isZoomed && index == _currentIndex) {
          setState(() => _isZoomed = zoomed);
        }
      });
      return c;
    });
  }

  void _resetZoom(int index) {
    final c = _zoomControllers[index];
    if (c != null) {
      c.value = Matrix4.identity();
    }
    if (_isZoomed) {
      setState(() => _isZoomed = false);
    }
  }

  void _handleDoubleTap(int index, TapDownDetails details) {
    final controller = _controllerFor(index);
    final currentScale = controller.value.getMaxScaleOnAxis();
    if (currentScale > 1.2) {
      controller.value = Matrix4.identity();
      setState(() => _isZoomed = false);
    } else {
      final pos = details.localPosition;
      const zoom = 2.4;
      controller.value = Matrix4.identity()
        ..translateByDouble(-pos.dx * (zoom - 1), -pos.dy * (zoom - 1), 0.0, 1.0)
        ..scaleByDouble(zoom, zoom, 1.0, 1.0);
      setState(() => _isZoomed = true);
    }
  }

  void _updateMatchingPostItems(
    String postId,
    ProfilePhotoItem Function(ProfilePhotoItem) transform,
  ) {
    setState(() {
      _photos = _photos
          .map((item) => item.postId == postId ? transform(item) : item)
          .toList();
    });
  }

  Future<void> _toggleLike(ProfilePhotoItem item) async {
    if (!item.hasParentPost) return;
    FeedBloc? feedBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}

    final wasReacted = item.isReacted;
    final oldCount = item.likeCount;
    final nextReacted = !wasReacted;
    final nextCount = nextReacted
        ? oldCount + 1
        : (oldCount > 0 ? oldCount - 1 : 0);

    _updateMatchingPostItems(
      item.postId,
      (p) => p.copyWith(
        isReacted: nextReacted,
        userReaction: nextReacted ? 'love' : '',
        likeCount: nextCount,
        parentPost: p.parentPost?.copyWith(
          isReacted: nextReacted,
          userReaction: nextReacted ? 'love' : '',
          totalLikeCount: nextCount,
        ),
      ),
    );

    try {
      final feedRepo = getIt<FeedRepository>();
      if (wasReacted) {
        await feedRepo.removePostReaction(item.postId);
      } else {
        await feedRepo.setPostReaction(postId: item.postId, reaction: 'love');
      }

      widget.profileBloc?.add(
        SyncProfilePostReaction(
          postId: item.postId,
          isReacted: nextReacted,
          userReaction: nextReacted ? 'love' : '',
          totalLikeCount: nextCount,
        ),
      );
      feedBloc?.add(
        SyncPostStatsInFeed(
          item.postId,
          isReacted: nextReacted,
          userReaction: nextReacted ? 'love' : '',
          totalLikeCount: nextCount,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _updateMatchingPostItems(
        item.postId,
        (p) => p.copyWith(
          isReacted: wasReacted,
          userReaction: item.userReaction,
          likeCount: oldCount,
        ),
      );
      Fluttertoast.showToast(msg: 'Failed to update reaction');
    }
  }

  Future<void> _toggleSave(ProfilePhotoItem item) async {
    if (!item.hasParentPost) return;
    FeedBloc? feedBloc;
    SavedPostsBloc? savedBloc;
    try {
      feedBloc = context.read<FeedBloc>();
    } catch (_) {}
    try {
      savedBloc = context.read<SavedPostsBloc>();
    } catch (_) {}

    final wasSaved = item.isSaved;
    final nextSaved = !wasSaved;
    final prevCount = item.parentPost?.totalSaveCount ?? 0;
    final optimisticCount =
        nextSaved ? prevCount + 1 : (prevCount > 0 ? prevCount - 1 : 0);

    _updateMatchingPostItems(
      item.postId,
      (p) => p.copyWith(
        isSaved: nextSaved,
        parentPost: p.parentPost?.copyWith(
          isSaved: nextSaved,
          totalSaveCount: optimisticCount,
        ),
      ),
    );

    try {
      final feedRepo = getIt<FeedRepository>();
      final response = wasSaved
          ? await feedRepo.unsavePostById(item.postId)
          : await feedRepo.savePostById(item.postId);
      final parsed = PostSaveResult.fromResponse(response);
      final finalSaved = parsed.isSaved ?? nextSaved;
      final finalCount = parsed.saveCount ?? optimisticCount;

      if (mounted) {
        _updateMatchingPostItems(
          item.postId,
          (p) => p.copyWith(
            isSaved: finalSaved,
            parentPost: p.parentPost?.copyWith(
              isSaved: finalSaved,
              totalSaveCount: finalCount,
            ),
          ),
        );
      }

      widget.profileBloc?.add(
        SyncProfilePostSaved(
          postId: item.postId,
          isSaved: finalSaved,
          totalSaveCount: finalCount,
        ),
      );
      feedBloc?.add(
        SyncPostStatsInFeed(
          item.postId,
          isSaved: finalSaved,
          totalSaveCount: finalCount,
        ),
      );
      savedBloc?.add(
        SyncSavedPostStatus(
          postId: item.postId,
          isSaved: finalSaved,
          post: item.parentPost?.copyWith(
            isSaved: finalSaved,
            totalSaveCount: finalCount,
          ),
        ),
      );

      Fluttertoast.showToast(
        msg: finalSaved ? 'Post saved' : 'Removed from saved posts',
      );
    } catch (_) {
      if (!mounted) return;
      _updateMatchingPostItems(
        item.postId,
        (p) => p.copyWith(
          isSaved: wasSaved,
          parentPost: p.parentPost?.copyWith(
            isSaved: wasSaved,
            totalSaveCount: prevCount,
          ),
        ),
      );
      Fluttertoast.showToast(msg: 'Failed to update saved status');
    }
  }

  void _openComments(ProfilePhotoItem item) {
    if (!item.hasParentPost) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: CommentBottomSheet(
          postId: item.postId,
          postOwnerId: widget.owner.id,
          onTotalCommentsFetched: (totalCount) {
            if (!mounted) return;
            _updateMatchingPostItems(
              item.postId,
              (p) => p.copyWith(
                commentCount: totalCount,
                parentPost: p.parentPost?.copyWith(
                  totalCommentCount: totalCount,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openFullPost(ProfilePhotoItem item) {
    if (!item.hasParentPost) return;
    final PostModel targetPost = item.parentPost ??
        PostModel(
          id: item.postId,
          userId: widget.owner.id,
          type: 'image',
          caption: item.caption,
          totalLikeCount: item.likeCount,
          totalCommentCount: item.commentCount,
          totalShareCount: item.shareCount,
          isReacted: item.isReacted,
          userReaction: item.userReaction,
          isSaved: item.isSaved,
          createdAt: item.createdAt,
          user: UserModel(
            id: widget.owner.id,
            username: widget.owner.username,
            fullName: widget.owner.fullName,
            profilePicture: widget.owner.profilePicture,
            isVerified: widget.owner.isVerified,
          ),
          media: [
            MediaModel(
              id: item.id,
              postId: item.postId,
              mediaType: 'image',
              url: item.url,
              thumbnailUrl: item.thumbnailUrl,
              provider: '',
              providerId: '',
            ),
          ],
        );

    context.push(
      AppRoutes.postPath(targetPost.id),
      extra: {
        'post': targetPost,
        'showCommentComposer': false,
      },
    );
  }

  void _showMoreMenu(ProfilePhotoItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    if (item.hasParentPost) ...[
                      ListTile(
                        leading: Icon(
                          item.isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: _primaryColor,
                        ),
                        title: Text(
                          item.isSaved ? 'Unsave Post' : 'Save Post',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _toggleSave(item);
                        },
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.article_outlined,
                          color: Colors.white70,
                        ),
                        title: const Text(
                          'View Full Post',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          _openFullPost(item);
                        },
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _sourceLabel(String source) {
    switch (source.toLowerCase()) {
      case 'album':
        return 'Album Photo';
      case 'profile_picture':
        return 'Profile Picture';
      case 'cover_photo':
        return 'Cover Photo';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'No photos available',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final current = _photos[_currentIndex];
    TapDownDetails? doubleTapDetails;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen swipeable photo gallery
            PageView.builder(
              controller: _pageController,
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: _photos.length,
              onPageChanged: (index) {
                _resetZoom(_currentIndex);
                setState(() {
                  _currentIndex = index;
                  _isCaptionExpanded = false;
                });
              },
              itemBuilder: (context, index) {
                final item = _photos[index];
                final controller = _controllerFor(index);

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _showChrome = !_showChrome),
                  onDoubleTapDown: (d) => doubleTapDetails = d,
                  onDoubleTap: () {
                    if (doubleTapDetails != null) {
                      _handleDoubleTap(index, doubleTapDetails!);
                    }
                  },
                  child: InteractiveViewer(
                    transformationController: controller,
                    minScale: 1.0,
                    maxScale: 4.0,
                    panEnabled: _isZoomed,
                    child: Center(
                      child: Hero(
                        tag: 'profile_photo_${item.id}_$index',
                        child: CachedNetworkImage(
                          imageUrl: item.url,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          placeholder: (_, __) => Stack(
                            alignment: Alignment.center,
                            children: [
                              if (item.thumbnailUrl.isNotEmpty)
                                CachedNetworkImage(
                                  imageUrl: item.thumbnailUrl,
                                  fit: BoxFit.contain,
                                ),
                              const CircularProgressIndicator(
                                color: _primaryColor,
                                strokeWidth: 2.4,
                              ),
                            ],
                          ),
                          errorWidget: (_, __, ___) => const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white38,
                                size: 48,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Could not load photo',
                                style: TextStyle(color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Top translucent bar (Author + Counter + Close/More)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_showChrome,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _showChrome ? 1.0 : 0.0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.78),
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 6, 8, 16),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: Colors.white24,
                              backgroundImage:
                                  widget.owner.profilePicture.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          widget.owner.profilePicture,
                                          maxWidth: 120,
                                        )
                                      : null,
                              child: widget.owner.profilePicture.isEmpty
                                  ? const Icon(
                                      Icons.person,
                                      color: Colors.white70,
                                      size: 18,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          widget.owner.fullName.isNotEmpty
                                              ? widget.owner.fullName
                                              : widget.owner.username,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                      ),
                                      if (widget.owner.isVerified) ...[
                                        const SizedBox(width: 4),
                                        const VerifiedBadge(size: 15),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    [
                                      if (_sourceLabel(current.source)
                                          .isNotEmpty)
                                        _sourceLabel(current.source),
                                      if (current.createdAt != null)
                                        timeAgo(current.createdAt!),
                                    ].join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_photos.length > 1)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${_currentIndex + 1} / ${_photos.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (current.hasParentPost)
                              IconButton(
                                onPressed: () => _showMoreMenu(current),
                                icon: const Icon(
                                  Icons.more_horiz_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom translucent overlay (Facebook-style compact caption + Like / Comment / Save)
            if (current.hasParentPost || current.caption.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  ignoring: !_showChrome,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _showChrome ? 1.0 : 0.0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.86),
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (current.caption.isNotEmpty) ...[
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _isCaptionExpanded =
                                        !_isCaptionExpanded,
                                  ),
                                  child: HashtagText(
                                    current.caption,
                                    maxLines: _isCaptionExpanded ? 8 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    hashtagColor: kDarkBgHashtagColor,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (current.hasParentPost) ...[
                                Row(
                                  children: [
                                    if (current.likeCount > 0) ...[
                                      const Icon(
                                        Icons.favorite_rounded,
                                        color: _primaryColor,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        formatCompactCount(current.likeCount),
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    if (current.commentCount > 0)
                                      Text(
                                        '${formatCompactCount(current.commentCount)} ${current.commentCount == 1 ? 'comment' : 'comments'}',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Divider(
                                  height: 1,
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildActionPill(
                                        icon: current.isReacted
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        label: current.isReacted
                                            ? 'Liked'
                                            : 'Like',
                                        isActive: current.isReacted,
                                        onTap: () => _toggleLike(current),
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildActionPill(
                                        icon: Icons.chat_bubble_outline_rounded,
                                        label: 'Comment',
                                        onTap: () => _openComments(current),
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildActionPill(
                                        icon: current.isSaved
                                            ? Icons.bookmark_rounded
                                            : Icons.bookmark_border_rounded,
                                        label: () {
                                          final count =
                                              current.parentPost?.totalSaveCount ??
                                                  0;
                                          final base = current.isSaved
                                              ? 'Saved'
                                              : 'Save';
                                          return count > 0
                                              ? '$base (${formatCompactCount(count)})'
                                              : base;
                                        }(),
                                        isActive: current.isSaved,
                                        onTap: () => _toggleSave(current),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    final color = isActive ? _primaryColor : Colors.white;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
