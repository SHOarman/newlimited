import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class PostReactionButton extends StatelessWidget {
  final PostModel post;
  final Color textColor;
  final bool showCount;
  final double iconSize;
  final bool isVertical;
  final void Function(String reaction, bool isRemoving)? onReactionChanged;

  static OverlayEntry? _overlayEntry;
  static Timer? _hideTimer;
  static Timer? _showTimer;

  const PostReactionButton({
    super.key,
    required this.post,
    required this.textColor,
    this.showCount = true,
    this.iconSize = 28,
    this.isVertical = false,
    this.onReactionChanged,
  });

  void _showPopover(BuildContext context) {
    if (_overlayEntry != null) return;

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final buttonOffset = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;

    final screenWidth = MediaQuery.of(context).size.width;
    const popoverWidth = 220.0;
    double left = buttonOffset.dx + (buttonSize.width / 2) - (popoverWidth / 2);
    if (left < 16) {
      left = 16;
    } else if (left + popoverWidth > screenWidth - 16) {
      left = screenWidth - 16 - popoverWidth;
    }

    final top = buttonOffset.dy - 130;

    _overlayEntry = OverlayEntry(
      builder: (popContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _hidePopover,
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              top: top,
              left: left,
              child: MouseRegion(
                onEnter: (_) {
                  _hideTimer?.cancel();
                },
                onExit: (_) {
                  _hideTimer = Timer(const Duration(milliseconds: 800), () {
                    _hidePopover();
                  });
                },
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 20), // Invisible gap filler
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        )
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ReactionItem(
                              reaction: 'Learned',
                              imagePath: 'assets/images/Leanred.png',
                              onTap: () => _onReactionSelected(context, 'learned'),
                            ),
                            _ReactionItem(
                              reaction: 'Insightful',
                              imagePath: 'assets/images/Insightful.webp',
                              onTap: () => _onReactionSelected(context, 'insightful'),
                            ),
                            _ReactionItem(
                              reaction: 'Appreciate',
                              imagePath: 'assets/images/Appreciate.webp',
                              onTap: () => _onReactionSelected(context, 'appreciate'),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ReactionItem(
                              reaction: 'Congratulations',
                              imagePath: 'assets/images/Congratulations.webp',
                              onTap: () => _onReactionSelected(context, 'congratulations'),
                            ),
                            _ReactionItem(
                              reaction: 'Wow',
                              imagePath: 'assets/images/Wow.webp',
                              onTap: () => _onReactionSelected(context, 'wow'),
                            ),
                            _ReactionItem(
                              reaction: 'Disagree',
                              imagePath: 'assets/images/Disagree.webp',
                              onTap: () => _onReactionSelected(context, 'disagree'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  String _toBackendReaction(String uiReaction) {
    switch (uiReaction.toLowerCase()) {
      case 'love':
      case 'like':
        return 'love';
      case 'disagree':
        return 'disagree';
      case 'congratulations':
        return 'congratulations';
      case 'learned':
        return 'learned';
      case 'wow':
        return 'wow';
      case 'appreciate':
        return 'appreciate';
      case 'insightful':
        return 'insightful';
      default:
        return 'love';
    }
  }

  String _toUiReaction(String backendReaction) {
    switch (backendReaction.toLowerCase()) {
      case 'love':
      case 'like':
        return 'love';
      case 'disagree':
        return 'disagree';
      case 'congratulations':
        return 'congratulations';
      case 'learned':
        return 'learned';
      case 'wow':
        return 'wow';
      case 'appreciate':
        return 'appreciate';
      case 'insightful':
        return 'insightful';
      default:
        return backendReaction.toLowerCase();
    }
  }

  static void _hidePopover() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _onReactionSelected(BuildContext context, String reaction) {
    _hidePopover();
    final currentBackendReaction = post.userReaction;
    final targetBackendReaction = _toBackendReaction(reaction);
    final isRemoving = currentBackendReaction.toLowerCase() == targetBackendReaction.toLowerCase();

    if (onReactionChanged != null) {
      onReactionChanged!(targetBackendReaction, isRemoving);
      return;
    }

    context.read<FeedBloc>().add(
      PostReactionToggled(
        postId: post.id,
        reaction: targetBackendReaction,
        isRemoving: isRemoving,
      ),
    );
  }

  void _onTap(BuildContext context) {
    final currentBackendReaction = post.userReaction;
    if (onReactionChanged != null) {
      if (currentBackendReaction.isNotEmpty) {
        onReactionChanged!(currentBackendReaction, true);
      } else {
        onReactionChanged!('love', false);
      }
      return;
    }

    if (currentBackendReaction.isNotEmpty) {
      context.read<FeedBloc>().add(
        PostReactionToggled(
          postId: post.id,
          reaction: currentBackendReaction,
          isRemoving: true,
        ),
      );
    } else {
      context.read<FeedBloc>().add(
        PostReactionToggled(
          postId: post.id,
          reaction: 'love',
          isRemoving: false,
        ),
      );
    }
  }

  Widget _buildReactionWidget() {
    final currentBackendReaction = post.userReaction;
    final currentUiReaction = _toUiReaction(currentBackendReaction);

    if (currentUiReaction.isEmpty || currentUiReaction.toLowerCase() == 'love') {
      final isReacted = currentUiReaction.isNotEmpty;
      return isReacted
          ? Icon(
              Icons.favorite,
              color: const Color(0xfff50083),
              size: iconSize,
            )
          : Image.asset(
              'assets/images/reacticon.png',
              width: iconSize,
              height: iconSize,
              color: const Color(0xfff50083),
            );
    }

    final reactionImages = {
      'helpful': 'assets/images/Helpful.png',
      'learned': 'assets/images/Leanred.png',
      'insightful': 'assets/images/Insightful.webp',
      'appreciate': 'assets/images/Appreciate.webp',
      'congratulations': 'assets/images/Congratulations.webp',
      'wow': 'assets/images/Wow.webp',
      'disagree': 'assets/images/Disagree.webp',
    };

    final path = reactionImages[currentUiReaction.toLowerCase()];
    if (path != null) {
      return Image.asset(
        path,
        width: iconSize,
        height: iconSize,
        fit: BoxFit.contain,
      );
    }

    return Icon(
      Icons.favorite_border,
      color: const Color(0xfff50083),
      size: iconSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reactionWidget = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
      child: _buildReactionWidget(),
    );

    final countWidget = showCount
        ? Text(
            formatCompactCount(post.totalLikeCount),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: textColor,
            ),
          )
        : const SizedBox.shrink();

    return MouseRegion(
      onEnter: (_) {
        _hideTimer?.cancel();
        _showTimer = Timer(const Duration(milliseconds: 800), () {
          _showPopover(context);
        });
      },
      onExit: (_) {
        _showTimer?.cancel();
        _hideTimer = Timer(const Duration(milliseconds: 800), () {
          _hidePopover();
        });
      },
      child: GestureDetector(
        onTap: () => _onTap(context),
        onLongPress: () => _showPopover(context),
        behavior: HitTestBehavior.opaque,
        child: isVertical
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  reactionWidget,
                  const SizedBox(height: 4),
                  countWidget,
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  reactionWidget,
                  if (showCount) countWidget,
                ],
              ),
      ),
    );
  }
}

class _ReactionItem extends StatelessWidget {
  final String reaction;
  final String imagePath;
  final VoidCallback onTap;

  final ValueNotifier<bool> _isHoveredNotifier = ValueNotifier<bool>(false);

  _ReactionItem({
    required this.reaction,
    required this.imagePath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (event) {
        if (event.kind == PointerDeviceKind.mouse) {
          _isHoveredNotifier.value = true;
        }
      },
      onExit: (event) {
        if (event.kind == PointerDeviceKind.mouse) {
          _isHoveredNotifier.value = false;
        }
      },
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: _isHoveredNotifier,
                builder: (context, isHovered, _) {
                  return AnimatedScale(
                    scale: isHovered ? 1.25 : 1.0,
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOutBack,
                    child: Image.asset(
                      imagePath,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                reaction,
                style: TextStyle(
                  color: Colors.grey[800],
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ExplosionPainter extends CustomPainter {
  final double progress;
  ExplosionPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0.0 || progress == 1.0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..style = PaintingStyle.fill;

    // Define beautiful colors for the particles
    final colors = [
      const Color(0xfff50083),  // Pink brand color
      Colors.amber,             // Gold/Yellow
      Colors.orangeAccent,      // Orange
      Colors.cyan,              // Cyan
      Colors.lightGreenAccent,  // Green
      Colors.purpleAccent,      // Purple
      const Color(0xffe91e63),  // Rose
      Colors.blueAccent,        // Blue
    ];

    const int count = 8;
    const double maxRadius = 32.0;

    for (int i = 0; i < count; i++) {
      final double angle = i * (2 * math.pi / count);

      // 1. Primary dot (explodes outwards further)
      final double dist1 = progress * maxRadius;
      final double x1 = center.dx + dist1 * math.cos(angle);
      final double y1 = center.dy + dist1 * math.sin(angle);
      
      double dotRadius1 = 0.0;
      if (progress < 0.2) {
        dotRadius1 = (progress / 0.2) * 3.5;
      } else {
        dotRadius1 = ((1.0 - progress) / 0.8) * 3.5;
      }

      paint.color = colors[i % colors.length];
      canvas.drawCircle(Offset(x1, y1), dotRadius1, paint);

      // 2. Secondary dot (slightly offset angle, closer distance, smaller size)
      final double angle2 = angle + 0.25;
      final double dist2 = progress * (maxRadius * 0.75);
      final double x2 = center.dx + dist2 * math.cos(angle2);
      final double y2 = center.dy + dist2 * math.sin(angle2);

      double dotRadius2 = 0.0;
      if (progress < 0.35) {
        dotRadius2 = (progress / 0.35) * 2.2;
      } else {
        dotRadius2 = ((1.0 - progress) / 0.65) * 2.2;
      }

      paint.color = colors[(i + 2) % colors.length];
      canvas.drawCircle(Offset(x2, y2), dotRadius2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ExplosionPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
