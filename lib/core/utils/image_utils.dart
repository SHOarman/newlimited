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

String _toJpegFilename(String rawName) {
  final trimmed = rawName.trim();
  if (trimmed.isEmpty) {
    return 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
  }
  final dotIdx = trimmed.lastIndexOf('.');
  if (dotIdx <= 0) return '$trimmed.jpg';
  final ext = trimmed.substring(dotIdx).toLowerCase();
  if (ext == '.jpg' || ext == '.jpeg') return trimmed;
  return '${trimmed.substring(0, dotIdx)}.jpg';
}

/// Silently compresses an [XFile] into a compact JPEG byte buffer
/// (default target <= [maxBytes], 240 KB) for fast, low-load server uploads
/// on both Mobile (native background thread) and Web, without showing any UI
/// interruption or throwing if compression is unavailable.
Future<({String filename, Uint8List bytes})> compressXFileForUpload(
  XFile file, {
  int maxDimension = 1280,
  int initialQuality = 72,
  int maxBytes = 240 * 1024,
}) async {
  final fallbackName = file.name.trim().isNotEmpty
      ? file.name.trim()
      : 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';

  if (!kIsWeb && file.path.isNotEmpty) {
    try {
      final compressedFile = await compressImageForUpload(
        file.path,
        maxDimension: maxDimension,
        initialQuality: initialQuality,
        maxBytes: maxBytes,
      );
      if (await compressedFile.exists()) {
        final outBytes = await compressedFile.readAsBytes();
        final wasTempFile = compressedFile.path != file.path;
        if (wasTempFile) {
          try {
            await compressedFile.delete();
          } catch (_) {}
        }
        if (outBytes.isNotEmpty) {
          return (
            filename: wasTempFile ? _toJpegFilename(fallbackName) : fallbackName,
            bytes: outBytes,
          );
        }
      }
    } catch (e) {
      debugPrint('Silent mobile image compression fallback: $e');
    }
  }

  final originalBytes = await file.readAsBytes();
  if (originalBytes.isEmpty) {
    return (filename: fallbackName, bytes: originalBytes);
  }

  final lower = fallbackName.toLowerCase();
  final isAlreadyJpg = lower.endsWith('.jpg') || lower.endsWith('.jpeg');
  if (isAlreadyJpg && originalBytes.length <= maxBytes) {
    return (filename: fallbackName, bytes: originalBytes);
  }

  Uint8List bestBytes = originalBytes;
  bool convertedToJpeg = isAlreadyJpg;
  final passes = <({int dim, int quality})>[
    (dim: maxDimension, quality: initialQuality),
    (dim: 960, quality: 58),
    (dim: 800, quality: 46),
  ];

  for (final pass in passes) {
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        bestBytes,
        minWidth: pass.dim,
        minHeight: pass.dim,
        quality: pass.quality,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (compressed.isNotEmpty &&
          (compressed.length < bestBytes.length || !convertedToJpeg)) {
        bestBytes = compressed;
        convertedToJpeg = true;
        if (bestBytes.length <= maxBytes) break;
      }
    } catch (e) {
      debugPrint('Silent byte image compression pass skipped: $e');
      break;
    }
  }

  return (
    filename: convertedToJpeg ? _toJpegFilename(fallbackName) : fallbackName,
    bytes: bestBytes,
  );
}
