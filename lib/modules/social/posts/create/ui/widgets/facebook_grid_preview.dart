import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/create_post_bloc.dart';
import '../../bloc/create_post_event.dart';
import 'fullscreen_gallery_viewer.dart';

class FacebookGridPreview extends StatelessWidget {
  final List<XFile> images;
  const FacebookGridPreview({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    final count = images.length;
    final bloc = context.read<CreatePostBloc>();

    Widget buildImageWidget(XFile file, {BoxFit fit = BoxFit.cover, VoidCallback? onRemove}) {
      final index = images.indexOf(file);
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => showFullScreenGallery(context, images, index >= 0 ? index : 0),
              child: kIsWeb
                  ? WebPickedImagePreview(path: file.path, fit: fit)
                  : Image.file(
                      File(file.path),
                      fit: fit,
                      cacheWidth: 400,
                      cacheHeight: 400,
                    ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 6,
              right: 6,
              child: GestureDetector(
                onTap: onRemove,
                child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      );
    }

    Widget buildAddMediaBadge() {
      return Positioned(
        top: 10,
        left: 10,
        child: GestureDetector(
          onTap: () async {
            try {
              final files = await ImagePicker().pickMultiImage();
              if (files.isNotEmpty) {
                bloc.add(MultipleImagesPicked(files));
              }
            } catch (_) {}
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.add_photo_alternate, color: Colors.white, size: 16),
                SizedBox(width: 6),
                Text(
                  "Add media",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (count == 1) {
      final bool isWeb = MediaQuery.of(context).size.width > 600;
      final double containerHeight = isWeb ? 350.0 : 280.0;
      return Container(
        height: containerHeight,
        width: double.infinity,
        color: Colors.grey[100],
        child: SingleImagePreview(
          file: images[0],
          onRemove: () => bloc.add(ImageRemoved(0)),
        ),
      );
    }

    if (count == 2) {
      return AspectRatio(
        aspectRatio: 1.5,
        child: Container(
          color: Colors.grey[200],
          child: Row(
            children: [
              Expanded(
                child: buildImageWidget(
                  images[0],
                  onRemove: () => bloc.add(ImageRemoved(0)),
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: buildImageWidget(
                  images[1],
                  onRemove: () => bloc.add(ImageRemoved(1)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (count == 3) {
      return AspectRatio(
        aspectRatio: 0.95,
        child: Stack(
          children: [
            Container(
              color: Colors.grey[200],
              child: Row(
                children: [
                  Expanded(
                    flex: 3, // Left main image (60% width)
                    child: buildImageWidget(
                      images[0],
                      onRemove: () => bloc.add(ImageRemoved(0)),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: 2, // Right column: 2 stacked images (40% width)
                    child: Column(
                      children: [
                        Expanded(
                          child: buildImageWidget(
                            images[1],
                            onRemove: () => bloc.add(ImageRemoved(1)),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: buildImageWidget(
                            images[2],
                            onRemove: () => bloc.add(ImageRemoved(2)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            buildAddMediaBadge(),
          ],
        ),
      );
    }

    if (count == 4) {
      return AspectRatio(
        aspectRatio: 0.95,
        child: Stack(
          children: [
            Container(
              color: Colors.grey[200],
              child: Row(
                children: [
                  Expanded(
                    flex: 3, // Left main image (60% width)
                    child: buildImageWidget(
                      images[0],
                      onRemove: () => bloc.add(ImageRemoved(0)),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: 2, // Right column: 3 stacked images (40% width)
                    child: Column(
                      children: [
                        Expanded(
                          child: buildImageWidget(
                            images[1],
                            onRemove: () => bloc.add(ImageRemoved(1)),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: buildImageWidget(
                            images[2],
                            onRemove: () => bloc.add(ImageRemoved(2)),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: buildImageWidget(
                            images[3],
                            onRemove: () => bloc.add(ImageRemoved(3)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            buildAddMediaBadge(),
          ],
        ),
      );
    }

    // 5 or more images
    return AspectRatio(
      aspectRatio: 0.95,
      child: Stack(
        children: [
          Container(
            color: Colors.grey[200],
            child: Row(
              children: [
                Expanded(
                  flex: 3, // Left main image (60% width)
                  child: buildImageWidget(
                    images[0],
                    onRemove: () => bloc.add(ImageRemoved(0)),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  flex: 2, // Right column: 3 stacked images (40% width)
                  child: Column(
                    children: [
                      Expanded(
                        child: buildImageWidget(
                          images[1],
                          onRemove: () => bloc.add(ImageRemoved(1)),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Expanded(
                        child: buildImageWidget(
                          images[2],
                          onRemove: () => bloc.add(ImageRemoved(2)),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => showFullScreenGallery(context, images, 3),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: kIsWeb
                                    ? WebPickedImagePreview(path: images[3].path)
                                    : Image.file(
                                        File(images[3].path),
                                        fit: BoxFit.cover,
                                        cacheWidth: 400,
                                        cacheHeight: 400,
                                      ),
                              ),
                              Positioned.fill(
                                child: Container(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  child: Center(
                                    child: Text(
                                      "+${count - 3}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () => bloc.add(ImageRemoved(3)),
                                  child: const CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Colors.black54,
                                    child: Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          buildAddMediaBadge(),
        ],
      ),
    );
  }
}

class WebPickedImagePreview extends StatelessWidget {
  final String path;
  final BoxFit fit;

  const WebPickedImagePreview({super.key, required this.path, this.fit = BoxFit.cover});

  bool _isSvg(Uint8List bytes) {
    if (bytes.length < 4) return false;
    try {
      final checkLen = bytes.length > 100 ? 100 : bytes.length;
      final prefix = String.fromCharCodes(bytes.sublist(0, checkLen)).trim().toLowerCase();
      return prefix.startsWith('<?xml') || prefix.contains('<svg');
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: http.get(Uri.parse(path)).then((response) => response.bodyBytes),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
          final bytes = snapshot.data!;
          if (_isSvg(bytes)) {
            return SvgPicture.memory(
              bytes,
              fit: fit,
            );
          }
          return Image.memory(
            bytes,
            fit: fit,
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Icon(Icons.broken_image, color: Colors.red),
          );
        }
        return const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
          ),
        );
      },
    );
  }
}

class SingleImagePreview extends StatelessWidget {
  final XFile file;
  final VoidCallback onRemove;

  final ValueNotifier<bool> _isFullNotifier = ValueNotifier<bool>(true);

  SingleImagePreview({
    super.key,
    required this.file,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isFullNotifier,
      builder: (context, isFull, _) {
        final fit = isFull ? BoxFit.contain : BoxFit.cover;

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => showFullScreenGallery(context, [file], 0),
                child: kIsWeb
                    ? WebPickedImagePreview(path: file.path, fit: fit)
                    : Image.file(
                        File(file.path),
                        fit: fit,
                        cacheWidth: 400,
                        cacheHeight: 400,
                      ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 10,
              child: GestureDetector(
                onTap: () {
                  _isFullNotifier.value = !_isFullNotifier.value;
                },
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.black54,
                  child: Icon(
                    isFull ? Icons.crop : Icons.fullscreen,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: onRemove,
                child: const CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
