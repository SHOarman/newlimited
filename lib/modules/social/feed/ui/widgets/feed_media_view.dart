import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:get/get.dart';
import 'package:limlit_new/modules/social/feed/controllers/video_controller.dart';

class FeedMediaView extends StatelessWidget {
  final String? url;
  final bool isVideo;
  final String? thumbnailUrl;
  final VoidCallback? onTap;
  final bool autoPlay;

  const FeedMediaView({
    super.key,
    required this.url,
    required this.isVideo,
    this.thumbnailUrl,
    this.onTap,
    this.autoPlay = false,
  });

  static void pauseAll() {
    try {
      if (Get.isRegistered<VideoController>()) {
        Get.find<VideoController>().pauseOthers('');
      }
    } catch (_) {}
  }

  static void disposeAllCached() {
    try {
      if (Get.isRegistered<VideoController>()) {
        Get.find<VideoController>().disposeAll();
      }
    } catch (_) {}
  }

  bool get _isValidUrl =>
      url != null &&
      url!.isNotEmpty &&
      Uri.tryParse(url!)?.hasAbsolutePath == true;

  bool get _isReallyVideo {
    final lowerUrl = url?.toLowerCase() ?? '';
    return isVideo &&
        !lowerUrl.endsWith('.webp') &&
        !lowerUrl.endsWith('.jpg') &&
        !lowerUrl.endsWith('.jpeg') &&
        !lowerUrl.endsWith('.png') &&
        !lowerUrl.endsWith('.gif') &&
        !lowerUrl.endsWith('.heic') &&
        !lowerUrl.endsWith('.heif');
  }

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenImageViewer(
            imageUrl: url!,
            title: "View Photo",
          ),
        ),
      );
    }
  }

  Widget _buildThumbnail() {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: thumbnailUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        memCacheWidth: 800,
        fadeInDuration: const Duration(milliseconds: 120),
        errorWidget: (context, _, __) => Container(color: Colors.black),
      );
    }
    return Container(color: Colors.black);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isValidUrl) {
      return Container(
        color: Colors.grey[300],
        child: const Center(child: Icon(Icons.broken_image, size: 40)),
      );
    }

    if (!_isReallyVideo) {
      return GestureDetector(
        onTap: () => _handleTap(context),
        child: CachedNetworkImage(
          imageUrl: url!,
          fit: BoxFit.cover,
          width: double.infinity,
          memCacheWidth: 800,
          fadeInDuration: const Duration(milliseconds: 120),
          placeholder: (context, url) => Container(
            color: Colors.grey[900],
            child: const Center(child: CircularProgressIndicator(color: Color(0xFFE0316E))),
          ),
          errorWidget: (context, url, error) => Container(
            color: Colors.grey[900],
            child: const Center(
              child: Icon(Icons.image_not_supported, color: Colors.white54, size: 50),
            ),
          ),
        ),
      );
    }

    final videoController = Get.put(VideoController(), permanent: true);
    final videoUrl = url!;

    return VisibilityDetector(
      key: Key(videoUrl),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0.5) {
          videoController.onVideoVisible(videoUrl);
        } else if (info.visibleFraction == 0.0) {
          videoController.onVideoHidden(videoUrl);
        }
      },
      child: Obx(() {
        final controller = videoController.videos[videoUrl];
        final isInitializing = videoController.isInitializing[videoUrl] == true;

        if (controller == null || !controller.value.isInitialized) {
          return Container(
            color: Colors.black,
            child: Stack(
              alignment: Alignment.center,
              children: [
                _buildThumbnail(),
                if (onTap != null)
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(onTap: onTap),
                    ),
                  ),
                if (isInitializing)
                  const CircularProgressIndicator(color: Colors.white)
                else
                  Positioned(
                    child: GestureDetector(
                      onTap: onTap ?? () => videoController.onVideoVisible(videoUrl),
                      child: const CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.play_arrow, color: Colors.white, size: 36),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }

        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: controller.value.size.width > 0 ? controller.value.size.width : 360,
                  height: controller.value.size.height > 0 ? controller.value.size.height : 360,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
            if (!controller.value.isPlaying && controller.value.position.inMilliseconds == 0)
              Positioned.fill(child: _buildThumbnail()),
            if (onTap == null)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  if (value.isPlaying) return const SizedBox.shrink();
                  return const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.black45,
                    child: Icon(Icons.play_arrow, color: Colors.white, size: 32),
                  );
                },
              ),
            Positioned.fill(
              child: PointerInterceptor(
                child: GestureDetector(
                  onTap: onTap ?? () => videoController.togglePlayPause(videoUrl),
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: GestureDetector(
                onTap: videoController.toggleMute,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Obx(
                    () => Icon(
                      videoController.isMuted.value
                          ? Icons.volume_off
                          : Icons.volume_up,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(color: Color(0xfff50083)),
            ),
            errorWidget: (context, url, error) => const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 50,
            ),
          ),
        ),
      ),
    );
  }
}
