import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void showFullScreenGallery(
  BuildContext context,
  List<XFile> images,
  int initialIndex, {
  ValueChanged<int>? onRemove,
}) {
  showDialog(
    context: context,
    barrierColor: Colors.black,
    builder: (context) => _GalleryDialog(
      images: images,
      initialIndex: initialIndex,
      onRemove: onRemove,
    ),
  );
}

class _GalleryDialog extends StatefulWidget {
  final List<XFile> images;
  final int initialIndex;
  final ValueChanged<int>? onRemove;

  const _GalleryDialog({
    required this.images,
    required this.initialIndex,
    this.onRemove,
  });

  @override
  State<_GalleryDialog> createState() => _GalleryDialogState();
}

class _GalleryDialogState extends State<_GalleryDialog> {
  late List<XFile> _images;
  late PageController _controller;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _images = List<XFile>.from(widget.images);
    _currentPage = widget.initialIndex.clamp(0, _images.isEmpty ? 0 : _images.length - 1);
    _controller = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDeleteCurrent() {
    if (_images.isEmpty) return;
    final removeIndex = _currentPage;
    widget.onRemove?.call(removeIndex);
    setState(() {
      _images.removeAt(removeIndex);
      if (_images.isEmpty) {
        Navigator.pop(context);
        return;
      }
      if (_currentPage >= _images.length) {
        _currentPage = _images.length - 1;
        _controller.jumpToPage(_currentPage);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_images.isEmpty) return const SizedBox.shrink();

    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: _images.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final file = _images[index];
              return Center(
                child: kIsWeb
                    ? Image.network(file.path, fit: BoxFit.contain)
                    : Image.file(File(file.path), fit: BoxFit.contain),
              );
            },
          ),

          if (_currentPage > 0)
            Positioned(
              left: 15,
              top: 0,
              bottom: 0,
              child: Center(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  radius: 22,
                  child: IconButton(
                    icon: const Icon(Icons.chevron_left, color: Colors.white, size: 24),
                    onPressed: () {
                      _controller.previousPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInOut,
                      );
                    },
                  ),
                ),
              ),
            ),

          if (_currentPage < _images.length - 1)
            Positioned(
              right: 15,
              top: 0,
              bottom: 0,
              child: Center(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  radius: 22,
                  child: IconButton(
                    icon: const Icon(Icons.chevron_right, color: Colors.white, size: 24),
                    onPressed: () {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 280),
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onRemove != null) ...[
                  CircleAvatar(
                    backgroundColor: Colors.red.withValues(alpha: 0.8),
                    child: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
                      tooltip: 'Remove photo',
                      onPressed: _handleDeleteCurrent,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: 50,
            left: 20,
            child: Text(
              '${_currentPage + 1} / ${_images.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
