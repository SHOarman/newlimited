import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';
import 'package:limlit_new/modules/social/feed/ui/reels_page.dart';

class ContentVideo extends StatelessWidget {
  final PostModel post;
  const ContentVideo({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    // Accessing your specific Media list structure
    final media = (post.media as List).isNotEmpty ? post.media[0] : null;
    if (media == null) return const SizedBox.shrink();

    return AspectRatio(
      aspectRatio: 1.0,
      child: FeedMediaView(
        url: media.url,
        isVideo: true, // ContentVideo is always a video container
        thumbnailUrl: media.thumbnailUrl,
        autoPlay: false,
        onTap: () {
        FeedMediaView.pauseAll();
        final feedBloc = context.read<FeedBloc>();
        List<PostModel> videoPosts = [];
        int initialIndex = 0;

        if (feedBloc.state is FeedLoaded) {
          videoPosts = (feedBloc.state as FeedLoaded)
              .visiblePosts
              .where((p) =>
                  p.type == 'video' ||
                  (p.media.isNotEmpty && p.media[0].mediaType == 'video'))
              .toList();
          initialIndex = videoPosts.indexWhere((p) => p.id == post.id);
          if (initialIndex == -1) {
            videoPosts = [post];
            initialIndex = 0;
          }
        } else {
          videoPosts = [post];
          initialIndex = 0;
        }

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: feedBloc,
              child: ReelsPage(
                videoPosts: videoPosts,
                initialIndex: initialIndex,
              ),
            ),
          ),
        );
      },
    ),
  );
}
}
