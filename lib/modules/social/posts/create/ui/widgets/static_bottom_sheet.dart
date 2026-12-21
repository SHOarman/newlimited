import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../poll/ui/poll_create_page.dart';
import '../../bloc/create_post_bloc.dart';
import '../../bloc/create_post_event.dart';

class StaticBottomSheet extends StatelessWidget {
  final String? userName;
  final String? userProfilePic;
  final Color primaryColor;

  const StaticBottomSheet({
    super.key,
    this.userName,
    this.userProfilePic,
    this.primaryColor = const Color(0xfff50083),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          bottom: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              _ActionItem(
                icon: Icons.photo_library,
                text: 'Photo/video',
                color: primaryColor,
                onTap: () => _pickMedia(context),
              ),
              _ActionItem(
                icon: Icons.poll,
                text: 'Poll',
                color: primaryColor,
                onTap: () async {
                  final result = await Navigator.of(context).push<dynamic>(
                    MaterialPageRoute(
                      builder: (context) => PollCreatePage(
                        userName: userName,
                        userProfilePic: userProfilePic,
                      ),
                    ),
                  );
                  if (result != null && result != false && context.mounted) {
                    Navigator.of(context).pop(result);
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _pickMedia(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.image, color: primaryColor),
                title: const Text("Pick Images"),
                onTap: () async {
                  final bloc = context.read<CreatePostBloc>();
                  Navigator.pop(bottomSheetContext);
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
              ),
              ListTile(
                leading: Icon(Icons.videocam, color: primaryColor),
                title: const Text("Pick Video"),
                onTap: () async {
                  final bloc = context.read<CreatePostBloc>();
                  Navigator.pop(bottomSheetContext);
                  try {
                    final file = await ImagePicker().pickVideo(
                      source: ImageSource.gallery,
                    );
                    if (file != null) {
                      bloc.add(VideoPicked(file));
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Failed to pick video: $e")),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final VoidCallback onTap;
  const _ActionItem({
    required this.icon,
    required this.text,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }
}
