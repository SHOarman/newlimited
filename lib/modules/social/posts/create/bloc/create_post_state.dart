import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';

class CreatePostState {
  final String title;
  final String content;
  final List<String> hashtags;

  final XFile? videoFile;
  final XFile? thumbnailFile;
  final List<XFile> imageFiles;

  final bool isBottomSheetOpen;
  final bool isSubmitting;
  final bool isSuccess;
  final PostModel? createdPost;
  final UserDetails? userDetails;

  final String audienceType;
  final String selectedAlbum;
  final List<String> albums;

  final String? productOverlays;
  final String? productId;
  final List<String>? visibilityIds;
  
  final List<String> trendingHashtags;
  final bool showTrendingHashtags;
  final bool hasPoll;

  const CreatePostState({
    this.userDetails,
    this.title = '',
    this.content = '',
    this.hashtags = const [],
    this.videoFile,
    this.thumbnailFile,
    this.imageFiles = const [],
    this.isBottomSheetOpen = true,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.createdPost,
    this.audienceType = "Public",
    this.selectedAlbum = "Album",
    this.albums = const ['Timeline', 'Camera', 'Downloads'],
    this.productOverlays,
    this.productId,
    this.visibilityIds,
    this.trendingHashtags = const [],
    this.showTrendingHashtags = false,
    this.hasPoll = false,
  });

  bool get isPostEnabled =>
      content.trim().isNotEmpty ||
      videoFile != null ||
      thumbnailFile != null ||
      imageFiles.isNotEmpty ||
      hasPoll;

  CreatePostState copyWith({
    UserDetails? userDetails,
    String? title,
    String? content,
    List<String>? hashtags,
    XFile? videoFile,
    XFile? thumbnailFile,
    List<XFile>? imageFiles,
    bool? isBottomSheetOpen,
    bool? isSubmitting,
    bool? isSuccess,
    PostModel? createdPost,
    bool removeVideo = false,
    bool removeThumbnail = false,
    String? audienceType,
    String? selectedAlbum,
    List<String>? albums,
    String? productOverlays,
    String? productId,
    List<String>? visibilityIds,
    List<String>? trendingHashtags,
    bool? showTrendingHashtags,
    bool? hasPoll,
  }) {
    return CreatePostState(
      userDetails: userDetails ?? this.userDetails,
      title: title ?? this.title,
      content: content ?? this.content,
      hashtags: hashtags ?? this.hashtags,
      videoFile: removeVideo ? null : (videoFile ?? this.videoFile),
      thumbnailFile: removeThumbnail
          ? null
          : (thumbnailFile ?? this.thumbnailFile),
      imageFiles: imageFiles ?? this.imageFiles,
      isBottomSheetOpen: isBottomSheetOpen ?? this.isBottomSheetOpen,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      createdPost: createdPost ?? this.createdPost,
      audienceType: audienceType ?? this.audienceType,
      selectedAlbum: selectedAlbum ?? this.selectedAlbum,
      albums: albums ?? this.albums,
      productOverlays: productOverlays ?? this.productOverlays,
      productId: productId ?? this.productId,
      visibilityIds: visibilityIds ?? this.visibilityIds,
      trendingHashtags: trendingHashtags ?? this.trendingHashtags,
      showTrendingHashtags: showTrendingHashtags ?? this.showTrendingHashtags,
      hasPoll: hasPoll ?? this.hasPoll,
    );
  }
}
