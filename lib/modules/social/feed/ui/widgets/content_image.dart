import 'package:flutter/material.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';

class ContentImage extends StatelessWidget {
  final PostModel post;
  const ContentImage({super.key, required this.post});

  bool _isImageItem(MediaModel item) {
    final lower = item.url.toLowerCase();
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.heic') ||
        lower.endsWith('.heif')) {
      return true;
    }
    return item.mediaType != 'video';
  }

  void _openGallery(BuildContext context, List<String> imageUrls, int index) {
    if (imageUrls.isEmpty) return;
    final safeIndex = index.clamp(0, imageUrls.length - 1);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenImageViewer(
          imageUrl: imageUrls[safeIndex],
          imageUrls: imageUrls,
          initialIndex: safeIndex,
          title: 'View Photo',
        ),
      ),
    );
  }

  Widget _buildMediaTile(
    BuildContext context,
    MediaModel item,
    List<String> allImageUrls,
  ) {
    final isImg = _isImageItem(item);
    final imgIndex = isImg ? allImageUrls.indexOf(item.url) : -1;

    return FeedMediaView(
      url: item.url,
      isVideo: !isImg,
      thumbnailUrl: item.thumbnailUrl,
      autoPlay: false,
      onTap: isImg && imgIndex >= 0
          ? () => _openGallery(context, allImageUrls, imgIndex)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<MediaModel> mediaList = post.media;

    final validMedia = mediaList
        .where((m) => m.url.isNotEmpty)
        .toList();

    if (validMedia.isEmpty) {
      return const SizedBox.shrink();
    }

    final List<String> allImageUrls = validMedia
        .where(_isImageItem)
        .map((m) => m.url)
        .toList();

    if (validMedia.length == 1) {
      return AspectRatio(
        aspectRatio: 1.1,
        child: _buildMediaTile(context, validMedia[0], allImageUrls),
      );
    }

    if (validMedia.length == 2) {
      return AspectRatio(
        aspectRatio: 1.5,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildMediaTile(context, validMedia[0], allImageUrls)),
            const SizedBox(width: 3),
            Expanded(child: _buildMediaTile(context, validMedia[1], allImageUrls)),
          ],
        ),
      );
    }

    if (validMedia.length == 3) {
      return AspectRatio(
        aspectRatio: 0.95,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3, // Left 60% width
              child: _buildMediaTile(context, validMedia[0], allImageUrls),
            ),
            const SizedBox(width: 3),
            Expanded(
              flex: 2, // Right 40% width (stacked 2 items)
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMediaTile(context, validMedia[1], allImageUrls)),
                  const SizedBox(height: 3),
                  Expanded(child: _buildMediaTile(context, validMedia[2], allImageUrls)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 4 or more items in 2x2 equal square grid
    final extraCount = validMedia.length - 4;
    return AspectRatio(
      aspectRatio: 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMediaTile(context, validMedia[0], allImageUrls)),
                const SizedBox(width: 3),
                Expanded(child: _buildMediaTile(context, validMedia[1], allImageUrls)),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMediaTile(context, validMedia[2], allImageUrls)),
                const SizedBox(width: 3),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildMediaTile(context, validMedia[3], allImageUrls),
                      if (extraCount > 0)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final idx = allImageUrls.indexOf(validMedia[3].url);
                            _openGallery(context, allImageUrls, idx >= 0 ? idx : 0);
                          },
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.55),
                            child: Center(
                              child: Text(
                                "+$extraCount",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
