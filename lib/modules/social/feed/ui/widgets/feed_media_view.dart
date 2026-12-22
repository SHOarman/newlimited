import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:get/get.dart';
import 'package:limlit_new/core/utils/media_cache_manager.dart';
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
        cacheManager: MediaCacheManager.imageCacheManager,
        fit: BoxFit.cover,
        width: double.infinity,
        memCacheWidth: 800,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        useOldImageOnUrlChange: true,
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
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleTap(context),
        child: CachedNetworkImage(
          imageUrl: url!,
          cacheManager: MediaCacheManager.imageCacheManager,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.25),
          width: double.infinity,
          memCacheWidth: 800,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          useOldImageOnUrlChange: true,
          placeholder: (context, url) => Container(
            color: Colors.grey[200],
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

    final videoController = Get.isRegistered<VideoController>()
        ? Get.find<VideoController>()
        : Get.put(VideoController(), permanent: true);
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

class FullScreenImageViewer extends StatefulWidget {
  final String imageUrl;
  final List<String>? imageUrls;
  final int initialIndex;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    this.imageUrls,
    this.initialIndex = 0,
    required this.title,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late final List<String> _urls;
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _urls = (widget.imageUrls != null && widget.imageUrls!.isNotEmpty)
        ? widget.imageUrls!
        : [widget.imageUrl];
    _currentIndex = widget.initialIndex.clamp(0, _urls.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _urls.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isMulti = _urls.length > 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          isMulti ? '${_currentIndex + 1} / ${_urls.length}' : widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: _urls.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              return Center(
                child: CachedNetworkImage(
                  imageUrl: _urls[index],
                  cacheManager: MediaCacheManager.imageCacheManager,
                  memCacheWidth: 1080,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  fadeInDuration: Duration.zero,
                  fadeOutDuration: Duration.zero,
                  useOldImageOnUrlChange: true,
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(color: Color(0xfff50083)),
                  ),
                  errorWidget: (context, url, error) => const Icon(
                    Icons.broken_image,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
              );
            },
          ),
          if (isMulti && _currentIndex > 0)
            Positioned(
              left: 12,
              child: GestureDetector(
                onTap: () => _goToPage(_currentIndex - 1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_left,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          if (isMulti && _currentIndex < _urls.length - 1)
            Positioned(
              right: 12,
              child: GestureDetector(
                onTap: () => _goToPage(_currentIndex + 1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          if (isMulti)
            Positioned(
              bottom: 24,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(_urls.length, (i) {
                  final active = i == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xfff50083) : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
