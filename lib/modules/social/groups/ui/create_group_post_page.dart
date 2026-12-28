import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/modules/social/groups/controllers/create_group_post_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class CreateGroupPostPage extends StatelessWidget {
  final GroupModel group;
  final String userName;
  final String? userAvatarUrl;

  static const Color primaryColor = Color(0xfff50083);

  const CreateGroupPostPage({
    super.key,
    required this.group,
    required this.userName,
    this.userAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    return GetX<CreateGroupPostController>(
      tag: 'create_post_${group.id}',
      autoRemove: true,
      init: CreateGroupPostController(
        group: group,
        initialUserName: userName,
        initialAvatarUrl: userAvatarUrl,
      ),
      builder: (controller) {
        final canSubmit = controller.canSubmit;
        final isSubmitting = controller.isSubmitting.value;
        final avatarUrl = controller.avatarUrl.value;
        final displayName = controller.displayName.value;
        final pickedImage = controller.pickedImage.value;
        final pickedVideo = controller.pickedVideo.value;

        return WebPageFrame(
          maxWidth: 700,
          child: Scaffold(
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
                    onPressed: canSubmit && !isSubmitting
                        ? () => controller.submitPost(context)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      disabledBackgroundColor: Colors.grey[300],
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: isSubmitting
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
                      _buildAuthorHeader(avatarUrl, displayName),
                      const SizedBox(height: 16),
                      TextField(
                        controller: controller.textController,
                        maxLines: null,
                        minLines: 4,
                        autofocus: true,
                        onChanged: (v) => controller.text.value = v,
                        style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.4),
                        decoration: InputDecoration(
                          hintText: "Write something to ${group.name}...",
                          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                          border: InputBorder.none,
                        ),
                      ),
                      if (pickedImage != null) ...[
                        const SizedBox(height: 16),
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(pickedImage.path),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: 250,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: () => controller.pickedImage.value = null,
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
                      if (pickedVideo != null) ...[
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
                                  pickedVideo.name,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.grey),
                                onPressed: () => controller.pickedVideo.value = null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _buildBottomToolbar(controller),
            ],
          ),
        ),
        );
      },
    );
  }

  Widget _buildAuthorHeader(String avatarUrl, String displayName) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipOval(
          child: avatarUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: avatarUrl,
                  width: 44,
                  height: 44,
                  memCacheWidth: 160,
                  fadeInDuration: Duration.zero,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => _fallbackAvatar(),
                )
              : _fallbackAvatar(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
              ),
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
                        group.name,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey[800]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (group.privacyLevel.toUpperCase() == 'PUBLIC')
                      Text(" • Public group", style: TextStyle(fontSize: 10, color: Colors.grey[600])),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fallbackAvatar() => Container(
        width: 44,
        height: 44,
        color: Colors.grey[200],
        child: const Icon(Icons.person, color: Colors.grey, size: 24),
      );

  Widget _buildBottomToolbar(CreateGroupPostController controller) {
    return Container(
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
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.grey[800]),
          ),
          const Spacer(),
          IconButton(
            tooltip: "Photo",
            icon: const Icon(Icons.photo_library, color: Colors.green, size: 24),
            onPressed: () => controller.pickImage(ImageSource.gallery),
          ),
          IconButton(
            tooltip: "Camera",
            icon: const Icon(Icons.camera_alt, color: Colors.blue, size: 24),
            onPressed: () => controller.pickImage(ImageSource.camera),
          ),
          IconButton(
            tooltip: "Video",
            icon: const Icon(Icons.videocam, color: Colors.redAccent, size: 24),
            onPressed: controller.pickVideo,
          ),
        ],
      ),
    );
  }
}
