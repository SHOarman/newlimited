import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';
import 'package:limlit_new/core/utils/media_cache_manager.dart';

class VideoPreloader {
  static final Map<String, VideoPlayerController> _controllers = {};
  static final Map<String, Future<void>> _initFutures = {};
  static final List<String> _keys = [];
  static final Set<String> _activeUrls = {}; // Currently in-use on-screen, never evict
  static const int _maxCacheSize = 1;

  static void markActive(String url) => _activeUrls.add(url);
  static void unmarkActive(String url) => _activeUrls.remove(url);

  static void _safeDispose(VideoPlayerController? controller) {
    if (controller == null) return;
    try {
      controller.pause();
    } catch (_) {}
    final scheduler = WidgetsBinding.instance.schedulerPhase;
    if (scheduler == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          controller.dispose();
        } catch (_) {}
      });
    } else {
      try {
        controller.dispose();
      } catch (_) {}
    }
  }

  static VideoPlayerController? getController(String url) {
    if (_controllers.containsKey(url)) {
      _keys.remove(url);
      _keys.add(url);
      return _controllers[url];
    }
    return null;
  }

  static VideoPlayerController? retrieveController(String url) {
    if (_controllers.containsKey(url)) {
      _keys.remove(url);
      return _controllers.remove(url);
    }
    return null;
  }

  static Future<void>? retrieveInitFuture(String url) {
    return _initFutures.remove(url);
  }

  static void preload(String url) {
    if (_controllers.containsKey(url)) return;

    if (_keys.length >= _maxCacheSize) {
      // Find the oldest key that is NOT currently active on screen
      final evictableKey = _keys.firstWhere(
        (k) => !_activeUrls.contains(k),
        orElse: () => '',
      );
      if (evictableKey.isNotEmpty) {
        _keys.remove(evictableKey);
        final oldController = _controllers.remove(evictableKey);
        _initFutures.remove(evictableKey);
        _safeDispose(oldController);
        print("Preloader: Disposed oldest non-active video: $evictableKey");
      }
    }

    print("Preloader: Preloading video: $url");
    _preloadAsync(url);
  }

  static Future<void> _preloadAsync(String url) async {
    try {
      final cachedFile = await MediaCacheManager.getCachedVideo(url);
      if (_controllers.containsKey(url)) return;

      final VideoPlayerController controller;
      if (cachedFile != null) {
        controller = VideoPlayerController.file(cachedFile);
      } else {
        controller = VideoPlayerController.networkUrl(Uri.parse(url));
        MediaCacheManager.cacheVideoInBackground(url);
      }

      _controllers[url] = controller;
      _keys.add(url);

      final Future<void> initFuture = controller.initialize().then((_) {
        // NOTE: retrieveController() may have already taken ownership by now —
        // that's fine, the caller (ReelItem) owns disposal from here on.
        try {
          controller.setLooping(true);
          print("Preloader: Successfully initialized: $url");
        } catch (_) {
          // controller was disposed via eviction mid-init — safe no-op
        }
      }).catchError((error) {
        print("Preloader: Failed to initialize video $url: $error");
        _keys.remove(url);
        _controllers.remove(url);
        _initFutures.remove(url);
        _safeDispose(controller);
      });
      _initFutures[url] = initFuture;
    } catch (e) {
      print("Preloader: Error setting up video URL $url: $e");
    }
  }

  static void disposeAll() {
    for (final controller in _controllers.values) {
      _safeDispose(controller);
    }
    _controllers.clear();
    _keys.clear();
    _initFutures.clear();
    _activeUrls.clear();
    print("Preloader: Disposed all cached video controllers.");
  }
}
