import 'package:flutter_bloc/flutter_bloc.dart';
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
  }
}
