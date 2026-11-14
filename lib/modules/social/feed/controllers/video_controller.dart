import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

class VideoController extends GetxController {
  final videos = <String, VideoPlayerController>{}.obs;
  final isInitializing = <String, bool>{}.obs;

  @override
  void onClose() {
    disposeAll();
    super.onClose();
  }

  void onVideoVisible(String url) async {
    if (url.isEmpty) return;

    // If it's already there and initialized
    if (videos.containsKey(url)) {
      final ctrl = videos[url]!;
      if (ctrl.value.isInitialized && !ctrl.value.isPlaying) {
        pauseOthers(url);
        ctrl.play();
      }
      return;
    }

    if (isInitializing[url] == true) return;
    isInitializing[url] = true;

    // Cleanup distant videos to save memory (keep max 4)
    if (videos.length >= 4) {
      final toRemove = videos.keys.first;
      final oldCtrl = videos.remove(toRemove);
      oldCtrl?.pause();
      oldCtrl?.dispose();
    }

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    videos[url] = controller;

    try {
      await controller.initialize();
      controller.setVolume(0.0);
      controller.setLooping(true);

      pauseOthers(url);
      controller.play();
    } catch (_) {
      videos.remove(url);
    } finally {
      isInitializing[url] = false;
      // trigger update
      videos.refresh();
    }
  }

  void onVideoHidden(String url) {
    if (videos.containsKey(url)) {
      final ctrl = videos[url]!;
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      }
    }
  }

  void pauseOthers(String activeUrl) {
    for (final key in videos.keys) {
      if (key != activeUrl) {
        videos[key]?.pause();
      }
    }
  }

  void togglePlayPause(String url) {
    if (videos.containsKey(url)) {
      final ctrl = videos[url]!;
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      } else {
        pauseOthers(url);
        ctrl.play();
      }
    }
  }

  void disposeAll() {
    for (final controller in videos.values) {
      controller.pause();
      controller.dispose();
    }
    videos.clear();
    isInitializing.clear();
  }
}
