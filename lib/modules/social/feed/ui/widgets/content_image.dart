import 'package:flutter/material.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';

class ContentImage extends StatelessWidget {
  final PostModel post;
  const ContentImage({super.key, required this.post});

  Widget _buildMediaTile(MediaModel item) {
    return FeedMediaView(
      url: item.url,
      isVideo: item.mediaType == 'video',
      thumbnailUrl: item.thumbnailUrl,
      autoPlay: false,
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

    if (validMedia.length == 1) {
      return AspectRatio(
        aspectRatio: 1.1,
        child: _buildMediaTile(validMedia[0]),
      );
    }

    if (validMedia.length == 2) {
      return AspectRatio(
        aspectRatio: 1.5,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _buildMediaTile(validMedia[0])),
            const SizedBox(width: 3),
            Expanded(child: _buildMediaTile(validMedia[1])),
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
              child: _buildMediaTile(validMedia[0]),
            ),
            const SizedBox(width: 3),
            Expanded(
              flex: 2, // Right 40% width (stacked 2 items)
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildMediaTile(validMedia[1])),
                  const SizedBox(height: 3),
                  Expanded(child: _buildMediaTile(validMedia[2])),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 4 or more items in Facebook style 60/40 collage
    final remaining = validMedia.length - 3;
    return AspectRatio(
      aspectRatio: 0.95,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3, // Left 60% width
            child: _buildMediaTile(validMedia[0]),
          ),
          const SizedBox(width: 3),
          Expanded(
            flex: 2, // Right 40% width
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMediaTile(validMedia[1])),
                const SizedBox(height: 3),
                Expanded(child: _buildMediaTile(validMedia[2])),
                const SizedBox(height: 3),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildMediaTile(validMedia[3]),
                      if (remaining > 1)
                        Container(
                          color: Colors.black.withValues(alpha: 0.55),
                          child: Center(
                            child: Text(
                              "+${remaining - 1}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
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
