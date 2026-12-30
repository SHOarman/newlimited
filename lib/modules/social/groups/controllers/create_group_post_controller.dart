import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_detail_controller.dart';
import 'package:limlit_new/modules/social/groups/data/group_posts_storage.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';

class CreateGroupPostController extends GetxController {
  final GroupModel group;
  final String initialUserName;
  final String? initialAvatarUrl;

  final HashtagTextEditingController textController =
      HashtagTextEditingController();
  final ImagePicker _picker = ImagePicker();

  final RxString text = ''.obs;
  final Rxn<XFile> pickedImage = Rxn<XFile>();
  final Rxn<XFile> pickedVideo = Rxn<XFile>();
  final RxBool isSubmitting = false.obs;
  final RxString displayName = ''.obs;
  final RxString avatarUrl = ''.obs;

  bool _disposed = false;

  CreateGroupPostController({
    required this.group,
    required this.initialUserName,
    this.initialAvatarUrl,
  });

  bool get canSubmit =>
      text.value.trim().isNotEmpty ||
      pickedImage.value != null ||
      pickedVideo.value != null;

  @override
  void onInit() {
    super.onInit();
    displayName.value = initialUserName.isNotEmpty && initialUserName != 'User'
        ? initialUserName
        : (GroupDetailController.cachedCurrentUser?.fullName.isNotEmpty == true
            ? GroupDetailController.cachedCurrentUser!.fullName
            : initialUserName);
    avatarUrl.value = initialAvatarUrl?.isNotEmpty == true
        ? initialAvatarUrl!
        : (GroupDetailController.cachedCurrentUser?.profilePicture ?? '');
    _loadUserDetails();
  }

  @override
  void onClose() {
    _disposed = true;
    textController.dispose();
    super.onClose();
  }

  Future<void> _loadUserDetails() async {
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token != null) {
        final details = await getIt<ApiClient>().getMyDetails(token);
        if (_disposed) return;
        if (details.fullName.isNotEmpty) displayName.value = details.fullName;
        if (details.profilePicture.isNotEmpty) avatarUrl.value = details.profilePicture;
      }
    } catch (e) {
      debugPrint("Failed to load user details: $e");
    }
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null && !_disposed) {
        final safePath = await ensureJpegPath(picked.path);
        if (_disposed) return;
        pickedImage.value = XFile(safePath);
        pickedVideo.value = null;
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
    }
  }

  Future<void> pickVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked != null && !_disposed) {
        pickedVideo.value = picked;
        pickedImage.value = null;
      }
    } catch (e) {
      debugPrint("Error picking video: $e");
    }
  }

  Future<void> submitPost(BuildContext context) async {
    if (!canSubmit || isSubmitting.value) return;
    isSubmitting.value = true;

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication error. Please login again.")),
          );
        }
        isSubmitting.value = false;
        return;
      }

      final content = textController.text.trim();
      final title = content.isNotEmpty
          ? (content.split('\n').first.length > 50
              ? content.split('\n').first.substring(0, 50)
              : content.split('\n').first)
          : "Group Post";

      final img = pickedImage.value;
      final vid = pickedVideo.value;
      final postType = vid != null ? 'video' : (img != null ? 'image' : 'text');

      final request = CreatePostRequest(
        title: title,
        content: content,
        hashtags: extractInlineHashtags(content),
        type: postType,
        audience: 'group',
        visibilityIds: [group.id],
        images: img != null ? [img] : null,
        video: vid,
        thumbnail: vid != null ? img : null,
      );

      final response = await getIt<ApiClient>().createPost(request, token);

      PostModel? newPost;
      String approvalStatus = 'approved';
      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final body = jsonDecode(response.body);
          if (body['data'] is Map<String, dynamic>) {
            final dataMap = Map<String, dynamic>.from(body['data']);
            approvalStatus = (dataMap['approval_status'] ?? 'approved').toString().toLowerCase();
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

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMsg)));
        }
        if (!_disposed) isSubmitting.value = false;
        return;
      }

      if (approvalStatus == 'pending') {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Your post has been submitted for admin approval"),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.pop(context, {'post': newPost, 'pending': true});
        }
        return;
      }

      await GroupPostsStorage.savePost(group.id, newPost);
      if (context.mounted) {
        Navigator.pop(context, newPost);
      }
    } catch (e) {
      debugPrint("Submit group post error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to post: $e")));
      }
      if (!_disposed) isSubmitting.value = false;
    }
  }
}
