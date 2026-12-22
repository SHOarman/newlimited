import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_event.dart';
import 'package:limlit_new/modules/social/stories/bloc/story_state.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/domain/story_repository.dart';

class StoryBloc extends Bloc<StoryEvent, StoryState> {
  final ImagePicker _picker = ImagePicker();
  final StoryRepository repository;
  StoryBloc(this.repository) : super(StoryInitial()) {
    on<LoadStories>((event, emit) async {
      emit(StoryLoading());
      // Mocking the API call with your data
      await Future.delayed(const Duration(seconds: 1));

      final mockData = [
        UserStoryGroup(
          latestStory: Story(
            id: "1",
            isViewed: false,
            thumbnailUrl: "",
            type: "text",
          ),
          user: StoryUser(
            id: "u1",
            username: "tanzin736",
            fullName: "md tanzin Islam",
            avatarUrl: "",
          ),
        ),
        // Add more mock users here...
      ];

      emit(StoryLoaded(mockData));
    });

    on<StoryViewChanged>(
      (event, emit) => emit(state.copyWith(viewType: event.viewType)),
    );

    on<StoryFilterChanged>(
      (event, emit) => emit(state.copyWith(selectedFilter: event.filter)),
    );

    on<StoryPickImageRequested>((event, emit) async {
      try {
        final List<XFile> images = await _picker.pickMultiImage();
        if (images.isNotEmpty) {
          final List<File> files = [];
          for (final img in images) {
            final safePath = await ensureJpegPath(img.path);
            files.add(File(safePath));
          }
          emit(
            state.copyWith(
              selectedImage: files.first,
              selectedImages: files,
              viewType: StoryViewType.imagePreview,
            ),
          );
        }
      } catch (e) {
        print("Error picking multiple images: $e");
      }
    });

    on<StoryCaptureImageRequested>((event, emit) async {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (file != null) {
        final safePath = await ensureJpegPath(file.path);
        final File capturedFile = File(safePath);
        emit(
          state.copyWith(
            selectedImage: capturedFile,
            selectedImages: [capturedFile],
            viewType: StoryViewType.imagePreview,
          ),
        );
      }
    });

    on<StoryGradientCycled>((event, emit) {
      final nextIndex = (state.gradientIndex + 1) % 5; // Assuming 5 gradients
      emit(state.copyWith(gradientIndex: nextIndex));
    });

    on<StoryPostSubmitted>((event, emit) async {
      emit(state.copyWith(isPosting: true));
      try {
        if (state.selectedImages.length > 1) {
          // Upload multiple photos in one multipart request under "media"
          await repository.createStory(
            filePath: '',
            filePaths: state.selectedImages.map((f) => f.path).toList(),
            textMetadata: event.text,
          );
        } else {
          await repository.createStory(
            filePath: event.filePath.isNotEmpty
                ? event.filePath
                : (state.selectedImages.isNotEmpty ? state.selectedImages.first.path : ''),
            textMetadata: event.text,
          );
        }
        emit(state.copyWith(isPosting: false));
        emit(StoryPostSuccess());
      } catch (e) {
        print("Error occurred while creating story: $e");
        emit(state.copyWith(isPosting: false));
        emit(StoryPostFailure(e.toString()));
      }
    });

    on<StoryDeleted>((event, emit) async {
      emit(state.copyWith(isDeleting: true));
      try {
        final dynamic response = await repository.deleteStory(event.storyId);
        print("Story deletion response: $response");
      } catch (e) {
        print("Error occurred while deleting story: $e");
      }
      emit(state.copyWith(isDeleting: false));
    });

    on<StoryReactionSent>((event, emit) async {
      emit(state.copyWith(isSendingReaction: true));
      print("""
      ====================================================
      🚀 SENDING STORY REACTION TO SERVER
      ----------------------------------------------------
      STORY ID : ${event.storyId}
      REACTION : ${event.reaction}
      ====================================================
      """);
      try {
        final dynamic response = await repository.sendReaction(
          event.storyId,
          event.reaction,
        );
        if (response is Map &&
            response['status'] is num &&
            (response['status'] as num) >= 400) {
          emit(StoryReactionFailure(event.storyId, event.reaction));
        } else {
          final bool wasRemoved = response is Map &&
              response.containsKey('data') &&
              response['data'] == null;
          emit(StoryReactionSuccess(
            event.storyId,
            wasRemoved ? '' : event.reaction,
          ));
        }
      } catch (e) {
        print("""
        ====================================================
        ❌ STORY REACTION SEND FAILED!
        ----------------------------------------------------
        ERROR : $e
        ====================================================
        """);
        emit(StoryReactionFailure(event.storyId, event.reaction));
      }
      emit(state.copyWith(isSendingReaction: false));
    });

    on<StoryReactionDeleted>((event, emit) async {
      emit(state.copyWith(isSendingReaction: true));
      try {
        final dynamic response = await repository.deleteStoryReaction(
          event.storyId,
        );
        print("Story reaction deletion response: $response");
        emit(StoryReactionSuccess(event.storyId, ""));
      } catch (e) {
        print("Error occurred while deleting story reaction: $e");
        emit(StoryReactionFailure(event.storyId, ""));
      }
      emit(state.copyWith(isSendingReaction: false));
    });

    on<FollowRequestSent>((event, emit) async {
      try {
        final dynamic response = await repository.sendFollowRequest(
          event.userId,
        );
        print("Follow request response: $response");
        emit(FollowRequestSentSuccess(event.userId));
      } catch (e) {
        print("Error occurred while sending follow request: $e");
        emit(FollowRequestSentFailure(event.userId));
      }
    });

    on<UnfollowRequestSent>((event, emit) async {
      try {
        final dynamic response = await repository.sendUnfollowRequest(
          event.userId,
        );
        print("Unfollow request response: $response");
        emit(UnfollowRequestSentSuccess(event.userId));
      } catch (e) {
        print("Error occurred while sending unfollow request: $e");
        emit(UnfollowRequestSentFailure(event.userId));
      }
    });

    on<StoryShared>((event, emit) async {
      try {
        final dynamic response = await repository.sharePost(event.storyId);
        print("Share post response: $response");
      } catch (e) {
        print("Error occurred while sharing post: $e");
      }
    });

    on<FetchFriendsData>((event, emit) async {
      emit(FriendsLoading());
      try {
        List<Friend>? friends = await repository.getFriendList();
        emit(
          FriendsLoaded(
            friends: friends ?? [],
          ),
        );
      } catch (e) {
        print('Error fetching friends data: $e'); // Debug print
        emit(FriendsError(e.toString()));
      }
    });

    // Mark a story as viewed (best-effort, no state change needed)
    on<MarkStoryViewed>((event, emit) async {
      try {
        await repository.markStoryViewed(event.storyId, event.viewerId);
        print("✅ Story ${event.storyId} marked as viewed by ${event.viewerId}");
      } catch (e) {
        print("⚠️ Could not mark story as viewed: $e");
      }
    });

    on<FetchStoryViewers>((event, emit) async {
      emit(StoryViewersLoading());
      try {
        final List<dynamic> viewersList = await repository.getStoryViewers(event.storyId);
        final List<StoryViewerModel> parsedViewers = viewersList
            .map((e) => StoryViewerModel.fromJson(Map<String, dynamic>.from(e), event.storyId))
            .toList();
        emit(StoryViewersLoaded(viewers: parsedViewers));
      } catch (e) {
        print("Error fetching story viewers: $e");
        emit(StoryViewersError(e.toString()));
      }
    });

    on<FetchStoryReactions>((event, emit) async {
      try {
        final reactions = await repository.getStoryReactions(event.storyId);
        emit(StoryReactionsLoaded(storyId: event.storyId, reactions: reactions));
      } catch (e) {
        emit(StoryReactionsError(e.toString()));
      }
    });
  }
}
