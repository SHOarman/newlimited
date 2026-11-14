import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/core/utils/base_event.dart';
import 'package:limlit_new/core/utils/base_state.dart';
import 'package:limlit_new/core/network/api_repsitory.dart';
import 'package:limlit_new/modules/social/comments/data/model/comment_model.dart';

class CommentInteractionBloc extends Bloc<CommentInteractionEvent, CommentInteractionState> {
  final ApiRepository repository;

  CommentInteractionBloc(this.repository) : super(CommentInteractionInitial()) {
    
    on<FetchReplies>((event, emit) async {
      emit(RepliesLoading());
      try {
        final data = await repository.getReplies(event.commentId);
        final List<CommentModel> replies = [];
        if (data['data'] != null && data['data'] is List) {
          replies.addAll(
            (data['data'] as List).map((e) => CommentModel.fromJson(e as Map<String, dynamic>)),
          );
        }
        emit(RepliesLoaded(replies));
      } catch (_) {
        emit(RepliesLoaded(const []));
      }
    });


    on<ToggleReaction>((event, emit) async {
      try {
        if (event.isCurrentlyLiked) {
          await repository.removeCommentReaction(event.commentId);
          emit(ReactionUpdated(event.commentId, false));
        } else {
          await repository.setCommentReaction(event.commentId);
          emit(ReactionUpdated(event.commentId, true));
        }
      } catch (_) {
        // Ignored
      }
    });
  }
}