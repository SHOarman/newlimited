import 'package:flutter/material.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';

class ContentImage extends StatelessWidget {
  final PostModel post;
  const ContentImage({super.key, required this.post});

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
        child: FeedMediaView(
          url: validMedia[0].url,
          isVideo: false,
        ),
      );
    }

    if (validMedia.length == 2) {
      return AspectRatio(
        aspectRatio: 1.5,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FeedMediaView(
                url: validMedia[0].url,
                isVideo: false,
              ),
            ),
            const SizedBox(width: 3),
            Expanded(
              child: FeedMediaView(
                url: validMedia[1].url,
                isVideo: false,
              ),
            ),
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
              child: FeedMediaView(
                url: validMedia[0].url,
                isVideo: false,
              ),
            ),
            const SizedBox(width: 3),
            Expanded(
              flex: 2, // Right 40% width (stacked 2 images)
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: FeedMediaView(
                      url: validMedia[1].url,
                      isVideo: false,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Expanded(
                    child: FeedMediaView(
                      url: validMedia[2].url,
                      isVideo: false,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 4 or more images in Facebook style 60/40 collage
    final remaining = validMedia.length - 3;
    return AspectRatio(
      aspectRatio: 0.95,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3, // Left 60% width
            child: FeedMediaView(
              url: validMedia[0].url,
              isVideo: false,
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            flex: 2, // Right 40% width
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: FeedMediaView(
                    url: validMedia[1].url,
                    isVideo: false,
                  ),
                ),
                const SizedBox(height: 3),
                Expanded(
                  child: FeedMediaView(
                    url: validMedia[2].url,
                    isVideo: false,
                  ),
                ),
                const SizedBox(height: 3),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FeedMediaView(
                        url: validMedia[3].url,
                        isVideo: false,
                      ),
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
