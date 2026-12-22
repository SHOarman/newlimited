import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Centralized disk cache managers for feed/profile images and videos.
/// Prevents repeated network downloads, video re-buffering, and expensive
/// re-decoding (e.g. Android IMediaMetadataRetriever on .heic images).
class MediaCacheManager {
  static final CacheManager videoCacheManager = CacheManager(
    Config(
      'limlat_video_cache',
      stalePeriod: const Duration(days: 2),
      maxNrOfCacheObjects: 12,
    ),
  );

  static final CacheManager imageCacheManager = CacheManager(
    Config(
      'limlat_image_cache',
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 200,
    ),
  );

  static final Set<String> _inFlightVideoDownloads = {};

  /// Returns the cached local [File] if the video is already stored on disk.
  static Future<File?> getCachedVideo(String url) async {
    if (kIsWeb || url.isEmpty) return null;
    try {
      final fileInfo = await videoCacheManager.getFileFromCache(url);
      if (fileInfo != null && await fileInfo.file.exists()) {
        return fileInfo.file;
      }
    } catch (_) {}
    return null;
  }

  /// Downloads and caches [url] in the background without blocking playback.
  static void cacheVideoInBackground(String url) {
    if (kIsWeb || url.isEmpty) return;
    if (_inFlightVideoDownloads.contains(url)) return;
    _inFlightVideoDownloads.add(url);

    () async {
      try {
        await videoCacheManager.downloadFile(url);
      } catch (_) {
        // Ignore background cache failures; network playback still works.
      } finally {
        _inFlightVideoDownloads.remove(url);
      }
    }();
  }
}
