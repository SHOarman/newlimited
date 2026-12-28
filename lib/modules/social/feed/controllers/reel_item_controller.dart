import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:limlit_new/modules/social/feed/controllers/video_controller.dart';

class ReelItemController extends GetxController {
  late final VideoController videoController;

  String _videoUrl;
  bool _isActive;
  bool _isClosed = false;

  ReelItemController({
    required String initialVideoUrl,
    required bool initialIsActive,
  })  : _videoUrl = initialVideoUrl,
        _isActive = initialIsActive;

  @override
  void onInit() {
    super.onInit();
    videoController = Get.isRegistered<VideoController>()
        ? Get.find<VideoController>()
        : Get.put(VideoController(), permanent: true);

    if (_isActive && _videoUrl.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isClosed && _isActive) {
          videoController.onVideoVisible(_videoUrl);
        }
      });
    }
  }

  void syncState({
    required bool isActive,
    required String videoUrl,
  }) {
    final oldUrl = _videoUrl;
    final wasActive = _isActive;

    // Only react to actual active-state or video-URL changes.
    // Likes/comments/shares rebuild this widget with the same isActive & URL,
    // so we do NOT touch the video player and playback continues smoothly!
    if (wasActive != isActive || oldUrl != videoUrl) {
      _isActive = isActive;
      _videoUrl = videoUrl;

      if (isActive && videoUrl.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isClosed && _isActive && _videoUrl == videoUrl) {
            videoController.onVideoVisible(videoUrl);
          }
        });
      } else if (wasActive && !isActive && oldUrl.isNotEmpty) {
        videoController.onVideoHidden(oldUrl);
      }
    }
  }

  @override
  void onClose() {
    _isClosed = true;
    if (_isActive && _videoUrl.isNotEmpty) {
      videoController.onVideoHidden(_videoUrl);
    }
    super.onClose();
  }
}
