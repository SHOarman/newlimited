import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/groups/data/group_posts_storage.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/modules/social/groups/ui/group_detail_page.dart';

class CreateGroupPostPage extends StatefulWidget {
  final GroupModel group;
  final String userName;
  final String? userAvatarUrl;

  const CreateGroupPostPage({
    super.key,
    required this.group,
    required this.userName,
    this.userAvatarUrl,
  });

  @override
  State<CreateGroupPostPage> createState() => _CreateGroupPostPageState();
}

class _CreateGroupPostPageState extends State<CreateGroupPostPage> {
  final TextEditingController _textController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  XFile? _pickedImage;
  XFile? _pickedVideo;
  bool _isSubmitting = false;

  late String _displayName;
  late String _avatarUrl;

  static const Color primaryColor = Color(0xfff50083);

  @override
  void initState() {
    super.initState();
    _displayName = widget.userName.isNotEmpty && widget.userName != 'User'
        ? widget.userName
        : (GroupDetailPage.cachedCurrentUser?.fullName.isNotEmpty == true
            ? GroupDetailPage.cachedCurrentUser!.fullName
            : widget.userName);
    _avatarUrl = widget.userAvatarUrl?.isNotEmpty == true
        ? widget.userAvatarUrl!
        : (GroupDetailPage.cachedCurrentUser?.profilePicture ?? '');
    _loadUserDetails();
  }

  Future<void> _loadUserDetails() async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final details = await getIt<ApiClient>().getMyDetails(token);
        if (mounted) {
          setState(() {
            if (details.fullName.isNotEmpty) _displayName = details.fullName;
            if (details.profilePicture.isNotEmpty) _avatarUrl = details.profilePicture;
          });
        }
      }
    } catch (e) {
      debugPrint("Failed to load user details: $e");
    }
  }

  bool get _canSubmit {
    return _textController.text.trim().isNotEmpty || _pickedImage != null || _pickedVideo != null;
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _pickedImage = picked;
          _pickedVideo = null;
        });
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> _takePhoto() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _pickedImage = picked;
          _pickedVideo = null;
        });
      }
    } catch (e) {
      debugPrint("Error taking photo: $e");
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _pickedVideo = picked;
          _pickedImage = null;
        });
      }
    } catch (e) {
      debugPrint("Error picking video: $e");
    }
  }

  Future<void> _submitPost() async {
    if (!_canSubmit || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();

      if (token == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error. Please login again.")),
          );
        }
        setState(() => _isSubmitting = false);
        return;
      }

      final content = _textController.text.trim();
      final title = content.isNotEmpty
          ? (content.split('\n').first.length > 50 ? content.split('\n').first.substring(0, 50) : content.split('\n').first)
          : "Group Post";

      final postType = _pickedVideo != null ? 'video' : 'image';

      final request = CreatePostRequest(
        title: title,
        content: content,
        hashtags: [],
        type: postType,
        audience: 'group',
        visibilityIds: [widget.group.id],
        images: _pickedImage != null ? [_pickedImage!] : null,
        video: _pickedVideo ?? _pickedImage,
        thumbnail: _pickedImage,
      );

      final response = await getIt<ApiClient>().createPost(request, token);

      PostModel? newPost;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final body = jsonDecode(response.body);
          if (body['data'] != null && body['data'] is Map<String, dynamic>) {
            final dataMap = Map<String, dynamic>.from(body['data']);
            newPost = PostModel.fromJson(dataMap);
          }
        } catch (e) {
          debugPrint("Submit group post json parse error: $e");
        }
      }

      if (newPost == null) {
        String errorMsg = "Failed to create post";
        try {
          final body = jsonDecode(response.body);
          if (body['message'] != null) errorMsg = body['message'].toString();
        } catch (_) {}

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMsg)),
          );
          setState(() => _isSubmitting = false);
        }
        return;
      }

      // Persist post locally so it immediately shows up inside this group
      await GroupPostsStorage.savePost(widget.group.id, newPost);

      if (mounted) {
        Navigator.pop(context, newPost);
      }
    } catch (e) {
      debugPrint("Submit group post error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to post: $e")),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Create Post",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
            child: SizedBox(
              height: 36,
              child: ElevatedButton(
                onPressed: _canSubmit && !_isSubmitting ? _submitPost : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  disabledBackgroundColor: Colors.grey[300],
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        "POST",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author & Group Header Row (Facebook Style)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipOval(
                        child: _avatarUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: _avatarUrl,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  width: 44,
                                  height: 44,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.person, color: Colors.grey, size: 24),
                                ),
                                errorWidget: (_, __, ___) => Container(
                                  width: 44,
                                  height: 44,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.person, color: Colors.grey, size: 24),
                                ),
                              )
                            : Container(
                                width: 44,
                                height: 44,
                                color: Colors.grey[200],
                                child: const Icon(Icons.person, color: Colors.grey, size: 24),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                            ),
                            const SizedBox(height: 3),
                            // Facebook group posting badge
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
                                      widget.group.name,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[800],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.group.privacyLevel.toUpperCase() == 'PUBLIC') ...[
                                    Text(
                                      " • Public group",
                                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Text input
                  TextField(
                    controller: _textController,
                    maxLines: null,
                    minLines: 4,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.4),
                    decoration: InputDecoration(
                      hintText: "Write something to ${widget.group.name}...",
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                      border: InputBorder.none,
                    ),
                  ),

                  // Media preview
                  if (_pickedImage != null) ...[
                    const SizedBox(height: 16),
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_pickedImage!.path),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: 250,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setState(() => _pickedImage = null),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (_pickedVideo != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.video_file, color: Colors.red, size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _pickedVideo!.name,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.grey),
                            onPressed: () => setState(() => _pickedVideo = null),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Facebook Style Bottom Toolbar ("Add to your post")
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!, width: 1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  offset: const Offset(0, -2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  "Add to your post",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.grey[800],
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: "Photo",
                  icon: const Icon(Icons.photo_library, color: Colors.green, size: 24),
                  onPressed: _pickImage,
                ),
                IconButton(
                  tooltip: "Camera",
                  icon: const Icon(Icons.camera_alt, color: Colors.blue, size: 24),
                  onPressed: _takePhoto,
                ),
                IconButton(
                  tooltip: "Video",
                  icon: const Icon(Icons.videocam, color: Colors.redAccent, size: 24),
                  onPressed: _pickVideo,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
