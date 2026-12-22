import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Converts `.heic` / `.heif` local image files to standard `.jpg` before upload
/// so Android devices (especially Android 11/MediaTek) never stall on slow
/// `IMediaMetadataRetriever` HEIF decoding when rendering feeds/profiles/stories.
Future<String> ensureJpegPath(
  String path, {
  int maxDimension = 1280,
  int quality = 82,
}) async {
  if (kIsWeb || path.isEmpty) return path;
  final lower = path.toLowerCase();
  if (!lower.endsWith('.heic') && !lower.endsWith('.heif')) {
    return path;
  }

  try {
    final targetPath =
        '${Directory.systemTemp.path}/img_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final XFile? converted = await FlutterImageCompress.compressAndGetFile(
      path,
      targetPath,
      format: CompressFormat.jpeg,
      quality: quality,
      minWidth: maxDimension,
      minHeight: maxDimension,
    );
    if (converted != null && await File(converted.path).exists()) {
      return converted.path;
    }
  } catch (e) {
    debugPrint('HEIC->JPG conversion fallback for $path: $e');
  }
  return path;
}
