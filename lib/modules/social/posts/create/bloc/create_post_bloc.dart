import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/modules/social/posts/create/domain/create_post_repository.dart';

import 'package:limlit_new/modules/social/posts/create/bloc/create_post_event.dart';
import 'package:limlit_new/modules/social/posts/create/bloc/create_post_state.dart';

class CreatePostBloc extends Bloc<CreatePostEvent, CreatePostState> {
  final CreatePostRepository repository;

  CreatePostBloc(this.repository) : super(CreatePostState()) {
    on<LoadUserDetails>((event, emit) async {
      try {
        UserDetails details = await repository.getAuthUserDetails();
        emit(state.copyWith(userDetails: details));
      } catch (e) {
        print(e);
      }
    });

    on<LoadTrendingHashtags>((event, emit) async {
      try {
        final hashtags = await repository.getTrendingHashtags();
        emit(state.copyWith(trendingHashtags: hashtags));
      } catch (e) {
        print("Failed to load trending hashtags: $e");
      }
    });

    add(LoadUserDetails());

    on<ContentChanged>((event, emit) {
      final hashtagRegex = RegExp(r'#([a-zA-Z0-9_]+)');
      final matches = hashtagRegex.allMatches(event.content);
      final hashtags = matches.map((m) => m.group(1)!).toList();

      String title = state.title;
      if (event.content.trim().isNotEmpty) {
        final lines = event.content.trim().split('\n');
        if (lines.isNotEmpty) {
          title = lines.first;
          if (title.length > 50) {
            title = title.substring(0, 50);
          }
        }
      }

      bool showTrending = false;
      if (event.content.isNotEmpty) {
        final lastWord = event.content.split(RegExp(r'\s')).last;
        if (lastWord.startsWith('#')) {
          showTrending = true;
        }
      }

      emit(
        state.copyWith(
          content: event.content,
          title: title,
          hashtags: hashtags,
          showTrendingHashtags: showTrending,
        ),
      );

      if (showTrending && state.trendingHashtags.isEmpty) {
        add(LoadTrendingHashtags());
      }
    });

    on<VideoPicked>(
      (event, emit) => emit(state.copyWith(videoFile: event.file)),
    );

    on<VideoRemoved>((event, emit) => emit(state.copyWith(removeVideo: true)));

    on<ThumbnailPicked>(
      (event, emit) async {
        final compressed = await _compressXFile(event.file);
        emit(
          state.copyWith(
            thumbnailFile: compressed,
            imageFiles: [...state.imageFiles, compressed],
          ),
        );
      },
    );

    on<MultipleImagesPicked>(
      (event, emit) async {
        final List<XFile> compressedList = [];
        for (var file in event.files) {
          compressedList.add(await _compressXFile(file));
        }
        emit(
          state.copyWith(imageFiles: [...state.imageFiles, ...compressedList]),
        );
      },
    );

    on<ImageRemoved>((event, emit) {
      final updated = List<XFile>.from(state.imageFiles)..removeAt(event.index);
      emit(
        state.copyWith(
          imageFiles: updated,
          thumbnailFile: updated.isNotEmpty ? updated.first : null,
          removeThumbnail: updated.isEmpty,
        ),
      );
    });

    on<ThumbnailRemoved>(
      (event, emit) =>
          emit(state.copyWith(removeThumbnail: true, imageFiles: const [])),
    );

    on<ToggleBottomSheet>(
      (event, emit) => emit(state.copyWith(isBottomSheetOpen: event.isOpen)),
    );

    on<PollAttachedChanged>((event, emit) {
      emit(state.copyWith(hasPoll: event.hasPoll));
    });

    on<SubmitPost>((event, emit) async {
      emit(state.copyWith(isSubmitting: true));

      SharedPreferences pref = await SharedPreferences.getInstance();
      final poll = pref.getString("last_poll_payload");
      print("Poll data from SharedPreferences: $poll");

      final hasVideo = state.videoFile != null;
      XFile? preparedVideo = state.videoFile;
      if (hasVideo && !kIsWeb) {
        preparedVideo = await _compressVideoXFile(state.videoFile!);
      }

      final thumbFile =
          state.thumbnailFile ??
          (state.imageFiles.isNotEmpty ? state.imageFiles.first : null);
      final hasImage =
          state.videoFile == null &&
          (thumbFile != null || state.imageFiles.isNotEmpty);

      CreatePostRequest request = CreatePostRequest(
        title: state.title.isEmpty ? "Post" : state.title,
        content: state.content,
        hashtags: state.hashtags,
        type: hasVideo
            ? "video"
            : (hasImage ? "image" : (poll != null ? "poll" : "text")),
        audience: state.audienceType.toLowerCase().replaceAll(' ', '_'),
        video: hasVideo ? preparedVideo : null,
        thumbnail: (hasVideo && thumbFile != null)
            ? thumbFile
            : (hasImage ? thumbFile : null),
        images: state.imageFiles.isNotEmpty ? state.imageFiles : null,
        album: state.selectedAlbum != "Album" ? state.selectedAlbum : null,
        poll: poll,
        productOverlays: state.productOverlays,
        productId: state.productId,
        visibilityIds: state.visibilityIds,
      );

      final success = await repository.createPost(request);
      if (success) {
        await pref.remove("last_poll_payload");
      }
      print("Post creation success: $success");
      emit(state.copyWith(
        isSubmitting: false,
        isSuccess: success,
        createdPost: success ? repository.lastCreatedPost : null,
        hasPoll: success ? false : state.hasPoll,
      ));
    });

    on<AudienceTypeChanged>((event, emit) {
      emit(state.copyWith(audienceType: event.type));
    });

    on<AlbumChanged>((event, emit) {
      emit(state.copyWith(selectedAlbum: event.album));
    });

    on<CreateAlbum>((event, emit) {
      if (event.albumName.trim().isEmpty) return;
      final updatedAlbums = List<String>.from(state.albums);
      if (!updatedAlbums.contains(event.albumName.trim())) {
        updatedAlbums.add(event.albumName.trim());
      }
      emit(
        state.copyWith(
          albums: updatedAlbums,
          selectedAlbum: event.albumName.trim(),
        ),
      );
    });

    on<ProductOverlaysChanged>((event, emit) {
      emit(state.copyWith(productOverlays: event.overlays));
    });

    on<ProductIdChanged>((event, emit) {
      emit(state.copyWith(productId: event.id));
    });

    on<VisibilityIdsChanged>((event, emit) {
      emit(state.copyWith(visibilityIds: event.ids));
    });
  }

  Future<XFile> _compressVideoXFile(XFile file) async {
    if (kIsWeb) return file;
    try {
      debugPrint("🎬 Compressing video to 720p: ${file.name}");
      final info = await VideoCompress.compressVideo(
        file.path,
        quality: VideoQuality.Res1280x720Quality,
        deleteOrigin: false,
        includeAudio: true,
      );
      if (info != null && info.file != null && await info.file!.exists()) {
        final origSize = await file.length();
        final compSize = await info.file!.length();
        debugPrint(
          "✅ Video compressed: ${(origSize / (1024 * 1024)).toStringAsFixed(1)}MB -> "
          "${(compSize / (1024 * 1024)).toStringAsFixed(1)}MB",
        );
        final mp4Name = file.name.replaceAll(RegExp(r'\.[^.]+$'), '.mp4');
        return XFile(info.file!.path, name: mp4Name);
      }
    } catch (e) {
      debugPrint("⚠️ Video compression failed, using original: $e");
    }
    return file;
  }

  Future<XFile> _compressXFile(XFile file) async {
    try {
      final lowerName = file.name.toLowerCase();
      final isHeic = lowerName.endsWith('.heic') || lowerName.endsWith('.heif');
      final Uint8List originalBytes = await file.readAsBytes();

      // Always convert HEIC/HEIF to JPEG for cross-platform (Web + Android) compatibility
      if (!isHeic && originalBytes.lengthInBytes < 1.0 * 1024 * 1024) {
        return file;
      }

      if (kIsWeb) {
        // Fallback for Web
        return file;
      } else {
        final tempDir = Directory.systemTemp;
        final newName = file.name.replaceAll(RegExp(r'\.[^.]+$'), '.jpg');
        final targetPath = '${tempDir.path}/comp_${DateTime.now().microsecondsSinceEpoch}_$newName';
        
        final result = await FlutterImageCompress.compressAndGetFile(
          file.path,
          targetPath,
          quality: 70,
          minWidth: 1080,
          minHeight: 1080,
          format: CompressFormat.jpeg,
        );
        
        return result ?? file;
      }
    } catch (e) {
      debugPrint("Compression failed: $e");
      return file;
    }
  }
}
