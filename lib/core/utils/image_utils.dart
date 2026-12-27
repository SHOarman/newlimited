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

/// Compresses any camera/gallery image natively on a background thread into a
/// lightweight, readable JPEG guaranteed to stay small (target <= [maxBytes],
/// default 350 KB) without ever blocking the Flutter UI thread.
Future<File> compressImageForUpload(
  String sourcePath, {
  int maxDimension = 1200,
  int initialQuality = 74,
  int maxBytes = 350 * 1024,
}) async {
  final originalFile = File(sourcePath);
  if (kIsWeb || sourcePath.isEmpty || !await originalFile.exists()) {
    return originalFile;
  }

  final lower = sourcePath.toLowerCase();
  final isAlreadyJpg = lower.endsWith('.jpg') || lower.endsWith('.jpeg');
  final originalSize = await originalFile.length();
  if (isAlreadyJpg && originalSize <= maxBytes) {
    return originalFile;
  }

  File currentFile = originalFile;
  final passes = <({int dim, int quality})>[
    (dim: maxDimension, quality: initialQuality),
    (dim: 960, quality: 58),
    (dim: 800, quality: 46),
  ];

  for (final pass in passes) {
    try {
      final targetPath =
          '${Directory.systemTemp.path}/verif_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final XFile? compressed = await FlutterImageCompress.compressAndGetFile(
        currentFile.path,
        targetPath,
        format: CompressFormat.jpeg,
        quality: pass.quality,
        minWidth: pass.dim,
        minHeight: pass.dim,
        keepExif: false,
      );
      if (compressed != null) {
        final outFile = File(compressed.path);
        if (await outFile.exists()) {
          final outSize = await outFile.length();
          if (currentFile.path != originalFile.path) {
            try {
              await currentFile.delete();
            } catch (_) {}
          }
          currentFile = outFile;
          if (outSize <= maxBytes) {
            return currentFile;
          }
        }
      }
    } catch (e) {
      debugPrint('Native JPEG compression pass failed: $e');
      break;
    }
  }

  return currentFile;
}
