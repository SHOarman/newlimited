import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';
import 'package:limlit_new/modules/social/sound/ui/sound_picker_sheet.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_block.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_event.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_state.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CreateStoryPage extends StatefulWidget {
  const CreateStoryPage({super.key});

  @override
  State<CreateStoryPage> createState() => _CreateStoryPageState();
}

class _CreateStoryPageState extends State<CreateStoryPage> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final GlobalKey _boundaryKey = GlobalKey();

  SoundModel? _selectedSound; // 🔹 To store picked music

  final List<List<Color>> _gradients = [
    [const Color(0xFF4CAF50), const Color(0xFF2196F3)],
    [const Color(0xFFf093fb), const Color(0xFFf5576c)],
    [const Color(0xFF84fab0), const Color(0xFF8fd3f4)],
    [const Color(0xFFfa709a), const Color(0xFFfee140)],
    [Colors.black, Colors.grey.shade900],
  ];

  Future<String> _capturePng(GlobalKey key) async {
    try {
      final RenderRepaintBoundary? boundary =
      key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return "";

      final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return "";
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      if (kIsWeb) {
        final xFile = XFile.fromData(pngBytes, mimeType: 'image/png');
        return xFile.path;
      } else {
        final tempDir = Directory.systemTemp;
        final file = File('${tempDir.path}/story_${DateTime.now().millisecondsSinceEpoch}.png');
        await file.writeAsBytes(pngBytes);
        return file.path;
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error capturing cropped image: $e");
      }
      return "";
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openMusicPicker() async {
    final SoundModel? picked = await showModalBottomSheet<SoundModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>  MusicPickerSheet(),
    );

    if (picked != null) {
      setState(() => _selectedSound = picked);
      Fluttertoast.showToast(msg: "Music added: ${picked.title}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => StoryBloc(getIt())..add(LoadStories()),
      child: Builder(
        builder: (context) => BlocConsumer<StoryBloc, StoryState>(
          listener: (context, state) {
            if (state.viewType == StoryViewType.textEditor) {
              _focusNode.requestFocus();
            }
            if (state is StoryPostSuccess) {
              Fluttertoast.showToast(msg: "Story posted successfully!");
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            }
            if (state is StoryPostFailure) {
              Fluttertoast.showToast(msg: "Failed to post story. Please try again.");
            }
          },
          builder: (context, state) {
            return PopScope(
              canPop: state.viewType == StoryViewType.gallery && !state.isPosting,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && !state.isPosting) {
                  context.read<StoryBloc>().add(
                    StoryViewChanged(StoryViewType.gallery),
                  );
                }
              },
              child: Scaffold(
                backgroundColor: Colors.black,
                resizeToAvoidBottomInset: false,
                body: Stack(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _buildCurrentScreen(context, state),
                    ),
                    if (state.isPosting)
                      Container(
                        color: Colors.black54,
                        child: const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCurrentScreen(BuildContext context, StoryState state) {
    if (state.viewType == StoryViewType.gallery) {
      return _buildGalleryView(context, state);
    }
    final bool isWide = kIsWeb && MediaQuery.of(context).size.width > 600;
    final editorView = _buildEditorView(context, state);

    if (isWide) {
      return Container(
        color: const Color(0xFF18191A),
        child: Center(
          child: Container(
            width: 420,
            height: 740,
            margin: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: editorView,
          ),
        ),
      );
    }

    return editorView;
  }

  Widget _buildGalleryView(BuildContext context, StoryState state) {
    final bool isWide = kIsWeb && MediaQuery.of(context).size.width > 600;
    if (isWide) {
      return _buildGalleryViewWeb(context, state);
    } else {
      return _buildGalleryViewMobile(context, state);
    }
  }

  Widget _buildGalleryViewWeb(BuildContext context, StoryState state) {
    return Column(
      key: const ValueKey('gallery_web'),
      children: [
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                const Text(
                  "Create Story",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white, size: 24),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _FbStoryCard(
                    title: "Create a photo story",
                    gradient: const [
                      Color(0xFFE91E63),
                      Color(0xFFF06292),
                    ],
                    icon: Icons.photo_library,
                    onTap: () {
                      context.read<StoryBloc>().add(StoryPickImageRequested());
                    },
                  ),
                  const SizedBox(width: 24),
                  _FbStoryCard(
                    title: "Create a text story",
                    gradient: const [
                      Color(0xFFf5576c),
                      Color(0xFFf093fb),
                    ],
                    isTextIcon: true,
                    onTap: () {
                      context.read<StoryBloc>().add(
                        StoryViewChanged(StoryViewType.textEditor),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGalleryViewMobile(BuildContext context, StoryState state) {
    return Column(
      key: const ValueKey('gallery_mobile'),
      children: [
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                const Text(
                  "STORY",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.settings, color: Colors.white),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Gallery",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: () => context.read<StoryBloc>().add(
                  StoryViewChanged(StoryViewType.textEditor),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "Aa Text story",
                    style: TextStyle(
                      color: Colors.pinkAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 2,
              mainAxisSpacing: 2,
              childAspectRatio: 0.8,
            ),
            itemCount: 15,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _actionTile(
                  Icons.camera_alt,
                  "Camera",
                      () => context.read<StoryBloc>().add(
                    StoryCaptureImageRequested(),
                  ),
                );
              }
              if (index == 1) {
                return _actionTile(
                  Icons.photo_library,
                  "Gallery",
                      () =>
                      context.read<StoryBloc>().add(StoryPickImageRequested()),
                );
              }
              return Container(color: Colors.grey.shade900);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEditorView(BuildContext context, StoryState state) {
    bool isText = state.viewType == StoryViewType.textEditor;

    return Container(
      key: const ValueKey('editor'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isText
              ? _gradients[state.gradientIndex]
              : [Colors.black, Colors.black],
        ),
      ),
      child: Stack(
        children: [
          // Swipeable & Zoom-able support for multiple selected images
          if (!isText && (state.selectedImages.isNotEmpty || state.selectedImage != null))
            Positioned.fill(
              child: RepaintBoundary(
                key: _boundaryKey,
                child: PageView.builder(
                  itemCount: state.selectedImages.isNotEmpty ? state.selectedImages.length : 1,
                  itemBuilder: (context, index) {
                    final file = state.selectedImages.isNotEmpty ? state.selectedImages[index] : state.selectedImage!;
                    return InteractiveViewer(
                      minScale: 0.1,
                      maxScale: 6.0,
                      boundaryMargin: const EdgeInsets.all(500),
                      child: Center(
                        child: kIsWeb
                            ? Image.network(
                          file.path,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => const Center(
                            child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
                          ),
                        )
                            : Image.file(
                          file,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circleIcon(
                    Icons.chevron_left,
                        () => context.read<StoryBloc>().add(
                      StoryViewChanged(StoryViewType.gallery),
                    ),
                  ),
                  Row(
                    children: [
                      // 🔹 Music Button
                      _circleIcon(
                        _selectedSound != null
                            ? Icons.music_note
                            : Icons.music_off,
                        _openMusicPicker,
                      ),
                      const SizedBox(width: 10),
                      if (isText)
                        _circleIcon(
                          Icons.color_lens,
                              () => context.read<StoryBloc>().add(
                            StoryGradientCycled(),
                          ),
                        ),
                      const SizedBox(width: 10),
                      _circleIcon(
                        Icons.text_fields,
                            () => _focusNode.requestFocus(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                textAlign: TextAlign.center,
                maxLines: null,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  hintText: isText ? "Type something..." : "",
                  hintStyle: const TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          if (!isText && state.selectedImages.length > 1)
            Positioned(
              bottom: 95,
              left: 15,
              right: 15,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${state.selectedImages.length} photos selected",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 30,
            left: 15,
            right: 15,
            child: Row(
              children: [
                _sharePill("Share Story", () async {
                  if (state.isPosting) return;
                  String path = state.selectedImage?.path ??
                      (state.selectedImages.isNotEmpty ? state.selectedImages.first.path : "");
                  // Only capture cropped preview for single image; multi-image uploads all raw files together
                  if (!isText && state.selectedImages.length <= 1 && _boundaryKey.currentContext != null) {
                    Fluttertoast.showToast(msg: "Preparing story...");
                    final croppedPath = await _capturePng(_boundaryKey);
                    if (croppedPath.isNotEmpty) {
                      path = croppedPath;
                    }
                  }
                  if (context.mounted) {
                    context.read<StoryBloc>().add(
                      StoryPostSubmitted(path, _textController.text),
                    );
                  }
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _sharePill(String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black38,
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _actionTile(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.white12,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            Text(label, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _FbStoryCard extends StatefulWidget {
  final String title;
  final List<Color> gradient;
  final IconData? icon;
  final bool isTextIcon;
  final VoidCallback onTap;

  const _FbStoryCard({
    required this.title,
    required this.gradient,
    this.icon,
    this.isTextIcon = false,
    required this.onTap,
  });

  @override
  State<_FbStoryCard> createState() => _FbStoryCardState();
}

class _FbStoryCardState extends State<_FbStoryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: Container(
            width: 220,
            height: 330,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: widget.gradient,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: widget.gradient.first.withValues(alpha: _isHovered ? 0.5 : 0.3),
                  blurRadius: _isHovered ? 20 : 12,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: widget.isTextIcon
                        ? Text(
                      "Aa",
                      style: TextStyle(
                        color: widget.gradient.first,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                        : Icon(
                      widget.icon,
                      color: widget.gradient.first,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}