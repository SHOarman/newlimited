import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:limlit_new/core/utils/media_cache_manager.dart';

class VideoController extends GetxController {
  final videos = <String, VideoPlayerController>{}.obs;
  final isInitializing = <String, bool>{}.obs;
  final isMuted = false.obs;
  String? _activeUrl;
  Timer? _debounceTimer;
  final Map<String, Timer> _disposeTimers = {};

  @override
  void onClose() {
    _debounceTimer?.cancel();
    for (final t in _disposeTimers.values) {
      t.cancel();
    }
    _disposeTimers.clear();
    disposeAll();
    super.onClose();
  }

  void toggleMute() {
    isMuted.value = !isMuted.value;
    final volume = isMuted.value ? 0.0 : 1.0;
    for (final ctrl in videos.values) {
      if (ctrl.value.isInitialized) {
        ctrl.setVolume(volume);
      }
    }
  }

  Future<void> _disposeUrl(String url) async {
    _disposeTimers.remove(url)?.cancel();
    final oldCtrl = videos.remove(url);
    isInitializing.remove(url);
    if (oldCtrl != null) {
      try {
        await oldCtrl.pause();
      } catch (_) {}
      try {
        await oldCtrl.dispose();
      } catch (_) {}
    }
  }

  void onVideoVisible(String url) {
    if (url.isEmpty) return;
    _activeUrl = url;
    _debounceTimer?.cancel();
    _disposeTimers.remove(url)?.cancel();

    // If it's already initialized, resume immediately
    if (videos.containsKey(url)) {
      final ctrl = videos[url]!;
      if (ctrl.value.isInitialized) {
        _disposeOthers(url);
        ctrl.setVolume(isMuted.value ? 0.0 : 1.0);
        if (!ctrl.value.isPlaying) {
          ctrl.play();
        }
      }
      return;
    }

    // Small debounce so fast scrolling doesn't thrash ExoPlayer decoders
    _debounceTimer = Timer(const Duration(milliseconds: 150), () {
      if (_activeUrl == url) {
        _initializeAndPlay(url);
      }
    });
  }

  Future<void> _initializeAndPlay(String url) async {
    if (isInitializing[url] == true) return;
    isInitializing[url] = true;

    // Release previous ExoPlayer instances first to prevent OOM & buffering
    await _disposeOthers(url);

    // If user already scrolled past this video while disposing others, abort
    if (_activeUrl != url) {
      isInitializing.remove(url);
      return;
    }

    // Play instantly from local disk cache if already downloaded; otherwise
    // stream over network and save to disk in the background for next time.
    final cachedFile = await MediaCacheManager.getCachedVideo(url);
    if (_activeUrl != url) {
      isInitializing.remove(url);
      return;
    }

    final VideoPlayerController controller;
    if (cachedFile != null) {
      controller = VideoPlayerController.file(cachedFile);
    } else {
      controller = VideoPlayerController.networkUrl(Uri.parse(url));
      MediaCacheManager.cacheVideoInBackground(url);
    }
    videos[url] = controller;

    try {
      await controller.initialize();

      // If another video became active while this one was initializing, dispose it
      if (_activeUrl != url) {
        await _disposeUrl(url);
        return;
      }

      // On web browsers, autoplay requires muted initially; on mobile play with sound
      final double volume = (kIsWeb && isMuted.value) ? 0.0 : (isMuted.value ? 0.0 : 1.0);
      await controller.setVolume(volume);
      await controller.setLooping(true);
      await controller.play();
    } catch (_) {
      videos.remove(url);
      try {
        await controller.dispose();
      } catch (_) {}
    } finally {
      isInitializing[url] = false;
      videos.refresh();
    }
  }

  void onVideoHidden(String url) {
    if (_activeUrl == url) {
      _activeUrl = null;
      _debounceTimer?.cancel();
    }
    // Pause immediately, then give a short grace period before disposing so
    // tiny scroll bounces back into view don't re-init ExoPlayer from scratch.
    videos[url]?.pause();
    _disposeTimers.remove(url)?.cancel();
    _disposeTimers[url] = Timer(const Duration(milliseconds: 1200), () {
      _disposeTimers.remove(url);
      if (_activeUrl != url) {
        _disposeUrl(url);
      }
    });
  }

  Future<void> _disposeOthers(String activeUrl) async {
    final otherKeys = videos.keys.where((k) => k != activeUrl).toList();
    for (final key in otherKeys) {
      await _disposeUrl(key);
    }
  }

  void pauseOthers(String activeUrl) {
    for (final key in videos.keys) {
      if (key != activeUrl) {
        videos[key]?.pause();
      }
    }
  }

  void pauseAll() {
    _activeUrl = null;
    _debounceTimer?.cancel();
    for (final ctrl in videos.values) {
      try {
        ctrl.pause();
      } catch (_) {}
    }
  }

  void togglePlayPause(String url) {
    if (videos.containsKey(url)) {
      final ctrl = videos[url]!;
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      } else {
        _activeUrl = url;
        pauseOthers(url);
        ctrl.setVolume(isMuted.value ? 0.0 : 1.0);
        ctrl.play();
      }
    } else {
      onVideoVisible(url);
    }
  }

  void disposeAll() {
    _debounceTimer?.cancel();
    for (final t in _disposeTimers.values) {
      t.cancel();
    }
    _disposeTimers.clear();
    _activeUrl = null;
    final allControllers = videos.values.toList();
    videos.clear();
    isInitializing.clear();
    for (final controller in allControllers) {
      try {
        controller.pause();
      } catch (_) {}
      try {
        controller.dispose();
      } catch (_) {}
    }
  }
}
