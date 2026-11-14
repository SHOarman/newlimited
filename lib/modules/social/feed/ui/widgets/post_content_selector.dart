import 'package:flutter/material.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_image.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_text.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_video.dart';

class PostContentSelector extends StatelessWidget {
  final PostModel post;

  const PostContentSelector({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    if (post.media.isEmpty) {
      return const SizedBox.shrink(); // Show nothing for the image part
    }
    String type = post.type;
    if (post.media[0].mediaType != type) {
      type = post.media[0].mediaType;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Show Media based on FeedType
        _buildMainContent(type),
      ],
    );
  }

  Widget _buildMainContent(String type) {
    print('PostContentSelector: Building content for type: $type');
    if (post.media.isNotEmpty) {
      print('media[0] url: ${post.media[0].url}');
      print('media[0] mediaType: ${post.media[0].mediaType}');
    }
    switch (type) {
      case 'video':
        return ContentVideo(post: post);
      case 'image':
        return ContentImage(post: post);
      case 'text':
      default:
        return ContentText(post: post);
    }
  }
}
