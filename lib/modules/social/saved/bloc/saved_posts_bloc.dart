import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/saved/domain/saved_repository.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_event.dart';
import 'package:limlit_new/modules/social/saved/bloc/saved_posts_state.dart';

class SavedPostsBloc extends Bloc<SavedPostsEvent, SavedPostsState> {
  final SavedPostsRepository repository;

  SavedPostsBloc(this.repository) : super(SavedPostsInitial()) {
    on<FetchSavedPostsRequested>((event, emit) async {
      emit(SavedPostsLoading());
      try {
        final posts = await repository.fetchSavedPosts(event.userId);
        emit(SavedPostsLoaded(posts));
      } catch (e) {
        emit(SavedPostsFailure(e.toString()));
      }
    });

    on<UnsaveSavedPostRequested>((event, emit) async {
      final List<PostModel>? previousPosts =
          state is SavedPostsLoaded ? List<PostModel>.from((state as SavedPostsLoaded).posts) : null;

      if (previousPosts != null) {
        emit(SavedPostsLoaded(
          previousPosts.where((p) => p.id != event.postId).toList(),
        ));
      }

      try {
        final response = await repository.unsavePost(event.postId);
        bool finalSaved = false;
        if (response is Map) {
          final data = response['data'];
          if (data is Map) {
            if (data['is_saved'] is bool) {
              finalSaved = data['is_saved'] as bool;
            } else if (data['action']?.toString().toLowerCase() == 'unsaved') {
              finalSaved = false;
            }
          } else if (response['is_saved'] is bool) {
            finalSaved = response['is_saved'] as bool;
          }
        }

        if (finalSaved && previousPosts != null) {
          emit(SavedPostsLoaded(previousPosts));
        }
        event.onCompleted?.call(finalSaved);
        Fluttertoast.showToast(
          msg: finalSaved ? "Post saved" : "Removed from saved posts",
        );
      } catch (e) {
        if (previousPosts != null) {
          emit(SavedPostsLoaded(previousPosts));
        }
        Fluttertoast.showToast(msg: "Failed to remove saved post");
      }
    });

    on<SyncSavedPostStatus>((event, emit) {
      if (state is! SavedPostsLoaded) return;
      final currentPosts = List<PostModel>.from((state as SavedPostsLoaded).posts);
      if (event.isSaved) {
        final exists = currentPosts.any((p) => p.id == event.postId);
        if (!exists && event.post != null) {
          currentPosts.insert(0, event.post!.copyWith(isSaved: true));
          emit(SavedPostsLoaded(currentPosts));
        }
      } else {
        final filtered = currentPosts.where((p) => p.id != event.postId).toList();
        if (filtered.length != currentPosts.length) {
          emit(SavedPostsLoaded(filtered));
        }
      }
    });
  }
}
