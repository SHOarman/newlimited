import 'package:flutter/material.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_image.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_text.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/content_video.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_poll.dart';

class PostContentSelector extends StatelessWidget {
  final PostModel post;

  const PostContentSelector({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    final bool hasMedia = post.media.isNotEmpty;
    final bool hasPoll = post.poll != null;

    if (!hasMedia && !hasPoll) {
      return const SizedBox.shrink();
    }

    String type = post.type.trim().toLowerCase();
    if (hasMedia) {
      final firstMediaType = post.media[0].mediaType.trim().toLowerCase();
      if (type == 'mixed' || post.media.length > 1) {
        type = 'image';
      } else if (firstMediaType == 'video' || firstMediaType == 'image' || firstMediaType == 'text') {
        type = firstMediaType;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasMedia) _buildMainContent(type),
        if (hasPoll) PostPoll(poll: post.poll!, postId: post.id),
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
