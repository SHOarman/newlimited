import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/posts/create/bloc/create_post_bloc.dart';
import 'package:limlit_new/modules/social/posts/create/bloc/create_post_event.dart';
import 'package:limlit_new/modules/social/posts/create/bloc/create_post_state.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'widgets/option_chip.dart';
import 'widgets/static_bottom_sheet.dart';
import 'widgets/facebook_grid_preview.dart';

const Color primaryColor = Color(0xfff50083);

class CreatePostPage extends StatefulWidget {
  final String userName;
  final String? userAvatarUrl;
  final String? initialAudience;
  final List<String>? initialVisibilityIds;
  final String? groupName;
  final String? groupPrivacy;

  const CreatePostPage({
    super.key,
    required this.userName,
    this.userAvatarUrl,
    this.initialAudience,
    this.initialVisibilityIds,
    this.groupName,
    this.groupPrivacy,
  });

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  late final HashtagTextEditingController _textController;

  String get userName => widget.userName;
  String? get userAvatarUrl => widget.userAvatarUrl;
  String? get initialAudience => widget.initialAudience;
  List<String>? get initialVisibilityIds => widget.initialVisibilityIds;
  String? get groupName => widget.groupName;
  String? get groupPrivacy => widget.groupPrivacy;

  @override
  void initState() {
    super.initState();
    _textController = HashtagTextEditingController();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final bloc = getIt<CreatePostBloc>();
        if (initialAudience != null && initialAudience!.isNotEmpty) {
          bloc.add(AudienceTypeChanged(initialAudience!));
        }
        if (initialVisibilityIds != null && initialVisibilityIds!.isNotEmpty) {
          bloc.add(VisibilityIdsChanged(initialVisibilityIds!));
        }
        return bloc;
      },
      child: Builder(
        builder: (context) {
          final bool isWide = MediaQuery.of(context).size.width > 600;

          return BlocConsumer<CreatePostBloc, CreatePostState>(
            listener: (context, state) {
              if (state.isSuccess) {
                final created = state.createdPost;
                final isPending = created != null &&
                    created.approvalStatus.toLowerCase() == 'pending';
                if (isPending) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Your post has been submitted for admin approval"),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  Navigator.pop(context, {'post': created, 'pending': true});
                } else {
                  Navigator.pop(context, created ?? true);
                }
              }
            },
            builder: (context, state) {
              final content = Stack(
          children: [
            Scaffold(
              backgroundColor: Colors.white,
              appBar: _buildAppBar(context, state, isWide),
              body: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildUserInfoSection(context, state),
                          _buildInputArea(context, isWide),
                          if (state.showTrendingHashtags == true && state.trendingHashtags.isNotEmpty)
                            _buildTrendingHashtags(context, state, isWide),
                          if (state.hasPoll)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Chip(
                                avatar: const Icon(Icons.poll, color: primaryColor, size: 18),
                                label: const Text(
                                  'Poll attached',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: primaryColor),
                                ),
                                backgroundColor: primaryColor.withValues(alpha: 0.08),
                                deleteIcon: const Icon(Icons.close, size: 18, color: primaryColor),
                                onDeleted: () => context.read<CreatePostBloc>().add(PollAttachedChanged(false)),
                              ),
                            ),
                          _buildMediaPreview(context, state),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomToggle(context, state),
                ],
              ),
            ),
            if (state.isSubmitting)
              Positioned.fill(
                child: Material(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius:
                      isWide ? BorderRadius.circular(12) : BorderRadius.zero,
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              color: primaryColor,
                              strokeWidth: 3,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            state.videoFile != null
                                ? 'Optimizing & uploading video...'
                                : 'Creating post...',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          if (state.videoFile != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Please wait a moment',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );

        if (isWide) {
          return Center(
            child: Container(
              width: 500,
              height: 600,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: content,
              ),
            ),
          );
        }

        return PopScope(
          canPop: !state.isSubmitting,
          child: content,
        );
      },
    );
        },
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, CreatePostState state, bool isWide) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      leading: IconButton(
        icon: Icon(
          isWide ? Icons.close : Icons.arrow_back_ios_new,
          color: primaryColor,
          size: 28,
        ),
        onPressed: state.isSubmitting ? null : () => Navigator.pop(context),
      ),
      title: const Text(
        'Create post',
        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: TextButton(
            onPressed: (state.isPostEnabled && !state.isSubmitting)
                ? () => context.read<CreatePostBloc>().add(SubmitPost())
                : null,
            style: TextButton.styleFrom(
              backgroundColor: state.isPostEnabled ? primaryColor : Colors.grey[200],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              state.isSubmitting ? 'Posting...' : 'Post',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfoSection(BuildContext context, CreatePostState state) {
    final displayFullName = state.userDetails?.fullName.isNotEmpty == true
        ? state.userDetails!.fullName
        : userName;
    final displayUsername = state.userDetails?.username;
    final effectiveAvatar = (userAvatarUrl != null && userAvatarUrl!.isNotEmpty)
        ? userAvatarUrl!
        : (state.userDetails?.profilePicture ?? '');
    final isGroupPost = groupName != null && groupName!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey[200],
                backgroundImage: effectiveAvatar.isNotEmpty
                    ? CachedNetworkImageProvider(effectiveAvatar, maxWidth: 160)
                    : null,
                child: effectiveAvatar.isEmpty
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayFullName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    if (isGroupPost) ...[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!, width: 0.6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.group, size: 13, color: Colors.grey[700]),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                groupName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ),
                            if (groupPrivacy != null && groupPrivacy!.isNotEmpty)
                              Text(
                                " • ${groupPrivacy!.toUpperCase() == 'PUBLIC' ? 'Public' : 'Private'} group",
                                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                              ),
                          ],
                        ),
                      ),
                    ] else if (displayUsername != null && displayUsername.isNotEmpty)
                      Text(
                        '@$displayUsername',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (!isGroupPost) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                OptionChip(
                  text: state.audienceType,
                  icon: _getAudienceIcon(state.audienceType),
                  onTap: () => _showAudiencePicker(context),
                ),
                const SizedBox(width: 8),
                OptionChip(
                  text: state.selectedAlbum,
                  icon: Icons.add_photo_alternate_outlined,
                  onTap: () => _showAlbumPicker(context, state),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInputArea(BuildContext context, bool isWide) {
    final hint = (groupName != null && groupName!.isNotEmpty)
        ? "Write something to $groupName..."
        : "What's on your mind?";
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15.0),
      constraints: BoxConstraints(minHeight: isWide ? 140 : 100),
      child: TextField(
        controller: _textController,
        onTap: () => context.read<CreatePostBloc>().add(ToggleBottomSheet(false)),
        onChanged: (val) => context.read<CreatePostBloc>().add(ContentChanged(val, null)),
        maxLines: null,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          hintStyle: TextStyle(fontSize: isWide ? 19 : 18, color: Colors.grey),
        ),
        style: TextStyle(fontSize: isWide ? 19.0 : 18.0),
      ),
    );
  }

  Widget _buildTrendingHashtags(BuildContext context, CreatePostState state, bool isWide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 5.0),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 4.0,
        children: state.trendingHashtags.map((tag) {
          final displayText = tag.startsWith('#') ? tag : '#$tag';
          return ActionChip(
            label: Text(
              displayText,
              style: const TextStyle(color: primaryColor, fontSize: 13, fontWeight: FontWeight.bold),
            ),
            backgroundColor: primaryColor.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Colors.transparent),
            ),
            onPressed: () {
              final text = _textController.text;
              final words = text.split(RegExp(r'\s+'));
              if (words.isNotEmpty && words.last.startsWith('#')) {
                words.removeLast();
              }
              final newText = [if (words.isNotEmpty) words.join(' '), displayText, ''].join(' ');
              _textController.value = TextEditingValue(
                text: newText,
                selection: TextSelection.collapsed(offset: newText.length),
              );
              context.read<CreatePostBloc>().add(ContentChanged(newText, null));
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMediaPreview(BuildContext context, CreatePostState state) {
    if (state.videoFile != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        child: VideoPreview(
          file: state.videoFile!,
          isPaused: state.isSubmitting,
          onRemove: () => context.read<CreatePostBloc>().add(VideoRemoved()),
        ),
      );
    }

    if (state.imageFiles.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FacebookGridPreview(images: state.imageFiles),
          ),
        ),

        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: TextButton.icon(
            onPressed: () async {
              final bloc = context.read<CreatePostBloc>();
              try {
                final files = await ImagePicker().pickMultiImage();
                if (files.isNotEmpty) {
                  bloc.add(MultipleImagesPicked(files));
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to pick images: $e")),
                  );
                }
              }
            },
            icon: const Icon(Icons.add_photo_alternate_outlined, color: primaryColor, size: 20),
            label: const Text(
              "Add more photos",
              style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            style: TextButton.styleFrom(
              backgroundColor: primaryColor.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomToggle(BuildContext context, CreatePostState state) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: state.isBottomSheetOpen
          ? StaticBottomSheet(userName: userName, userProfilePic: userAvatarUrl)
          : GestureDetector(
              onTap: () => context.read<CreatePostBloc>().add(ToggleBottomSheet(true)),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey[200]!)),
                ),
                child: SafeArea(
                  top: false,
                  bottom: true,
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Add to your post",
                        style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  IconData _getAudienceIcon(String audienceType) {
    switch (audienceType.toLowerCase()) {
      case 'public':
        return Icons.public;
      case 'friends':
        return Icons.people;
      case 'only me':
      case 'only_me':
        return Icons.lock;
      case 'group':
        return Icons.group;
      default:
        return Icons.public;
    }
  }

  void _showAudiencePicker(BuildContext context) {
    final bloc = context.read<CreatePostBloc>();
    final options = (groupName != null || initialVisibilityIds != null)
        ? ['Group', 'Public', 'Friends', 'Only Me']
        : ['Public', 'Friends', 'Only Me'];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options
                .map(
                  (e) => ListTile(
                    leading: Icon(_getAudienceIcon(e)),
                    title: Text(e == 'Group' && groupName != null ? 'Group ($groupName)' : e),
                    onTap: () {
                      bloc.add(AudienceTypeChanged(e));
                      if (e.toLowerCase() == 'group' && initialVisibilityIds != null) {
                        bloc.add(VisibilityIdsChanged(initialVisibilityIds!));
                      } else {
                        bloc.add(VisibilityIdsChanged([]));
                      }
                      Navigator.pop(context);
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  void _showAlbumPicker(BuildContext context, CreatePostState state) {
    final bloc = context.read<CreatePostBloc>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add, color: primaryColor),
                title: const Text(
                  "Create New Album",
                  style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
                ),
                onTap: () {
                  Navigator.pop(modalContext);
                  _showCreateAlbumDialog(context);
                },
              ),
              const Divider(),
              ...state.albums.map(
                (e) => ListTile(
                  leading: const Icon(Icons.folder_open, color: Colors.grey),
                  title: Text(e),
                  trailing: state.selectedAlbum == e ? const Icon(Icons.check, color: primaryColor) : null,
                  onTap: () {
                    bloc.add(AlbumChanged(e));
                    Navigator.pop(modalContext);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateAlbumDialog(BuildContext context) {
    final bloc = context.read<CreatePostBloc>();
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Create Album"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter album name",
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryColor)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                bloc.add(CreateAlbum(controller.text.trim()));
              }
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: const Text("Create", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class VideoPreview extends StatefulWidget {
  final XFile file;
  final bool isPaused;
  final VoidCallback onRemove;

  const VideoPreview({
    super.key,
    required this.file,
    this.isPaused = false,
    required this.onRemove,
  });

  @override
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  @override
  void didUpdateWidget(covariant VideoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _disposeController();
      _initializePlayer();
    } else if (widget.isPaused && !oldWidget.isPaused) {
      try {
        _controller?.pause();
      } catch (_) {}
    }
  }

  Future<void> _initializePlayer() async {
    try {
      final controller = kIsWeb
          ? VideoPlayerController.networkUrl(Uri.parse(widget.file.path))
          : VideoPlayerController.file(File(widget.file.path));
      _controller = controller;
      await controller.initialize();
      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.play();
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      print("Error initializing video preview: $e");
    }
  }

  void _disposeController() {
    final ctrl = _controller;
    _controller = null;
    _isInitialized = false;
    if (ctrl != null) {
      try {
        ctrl.pause();
      } catch (_) {}
      try {
        ctrl.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !_isInitialized || !controller.value.isInitialized) {
      return Container(
        height: 200,
        width: double.infinity,
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: Colors.black,
            constraints: const BoxConstraints(maxHeight: 350),
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (!value.isInitialized) {
                  return const SizedBox.shrink();
                }
                return AspectRatio(
                  aspectRatio: value.aspectRatio,
                  child: VideoPlayer(
                    controller,
                    key: ValueKey(widget.file.path),
                  ),
                );
              },
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            if (controller.value.isPlaying) {
              controller.pause();
            } else {
              controller.play();
            }
          },
          child: ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              return CircleAvatar(
                radius: 24,
                backgroundColor: Colors.black38,
                child: Icon(
                  value.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                  size: 28,
                ),
              );
            },
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: () {
              _disposeController();
              widget.onRemove();
            },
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
}
