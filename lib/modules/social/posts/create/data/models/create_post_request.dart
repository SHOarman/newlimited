import 'package:image_picker/image_picker.dart';

class CreatePostRequest {
  final String title;
  final String content;
  final List<String> hashtags;
  final String type;
  final String audience;

  final XFile? video;
  final XFile? thumbnail;
  final List<XFile>? images;
  final String? album;

  final String? poll;
  final String? productOverlays;
  final String? productId;

  final List<String>? visibilityIds;

  CreatePostRequest({
    required this.title,
    required this.content,
    required this.hashtags,
    required this.type,
    required this.audience,
    this.video,
    this.thumbnail,
    this.images,
    this.album,
    this.poll,
    this.productOverlays,
    this.productId,
    this.visibilityIds,
  });
}