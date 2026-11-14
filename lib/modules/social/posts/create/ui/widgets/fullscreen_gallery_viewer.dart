import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void showFullScreenGallery(BuildContext context, List<XFile> images, int initialIndex) {
  showDialog(
    context: context,
    barrierColor: Colors.black,
    builder: (context) => _GalleryDialog(images: images, initialIndex: initialIndex),
  );
}

class _GalleryDialog extends StatelessWidget {
  final List<XFile> images;
  final int initialIndex;

  late final PageController _controller;
  late final ValueNotifier<int> _currentPageNotifier;

  _GalleryDialog({required this.images, required this.initialIndex}) {
    _controller = PageController(initialPage: initialIndex);
    _currentPageNotifier = ValueNotifier<int>(initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _currentPageNotifier,
      builder: (context, currentPage, _) {
        return Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: images.length,
              onPageChanged: (index) {
                _currentPageNotifier.value = index;
              },
              itemBuilder: (context, index) {
                final file = images[index];
                return InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4,
                  child: Center(
                    child: kIsWeb
                        ? Image.network(file.path, fit: BoxFit.contain)
                        : Image.file(File(file.path), fit: BoxFit.contain),
                  ),
                );
              },
            ),

            if (currentPage > 0)
              Positioned(
                left: 15,
                top: 0,
                bottom: 0,
                child: Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.black45,
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white, size: 24),
                      onPressed: () {
                        _controller.previousPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),
              ),

            if (currentPage < images.length - 1)
              Positioned(
                right: 15,
                top: 0,
                bottom: 0,
                child: Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.black45,
                    radius: 22,
                    child: IconButton(
                      icon: const Icon(Icons.chevron_right, color: Colors.white, size: 24),
                      onPressed: () {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),
              ),

            Positioned(
              top: 40,
              right: 20,
              child: CircleAvatar(
                backgroundColor: Colors.black45,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),

            Positioned(
              top: 50,
              left: 20,
              child: Text(
                '${currentPage + 1}/${images.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
