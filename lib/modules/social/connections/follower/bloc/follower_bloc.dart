import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_event.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_state.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';

class FollowerBloc extends Bloc<FollowerEvent, FollowerState> {
  final FollowerRepository repository;

  FollowerBloc(this.repository) : super(FollowerState()) {
    on<FetchFollowers>((event, emit) async {
      emit(state.copyWith(isLoadingFollowers: true));
      try {
        final data = await repository.getFollowersOfUser(event.userId);
        final resolved = await _applyViewerFollowState(data);
        emit(state.copyWith(followers: resolved, isLoadingFollowers: false));
      } catch (e) {
        emit(
          state.copyWith(isLoadingFollowers: false, errorMessage: e.toString()),
        );
      }
    });

    on<FetchFollowings>((event, emit) async {
      emit(state.copyWith(isLoadingFollowings: true));
      try {
        final data = await repository.getFollowingsOfUser(event.userId);
        final currentUserId = await getIt<AuthLocalDataSource>().getUserId();
        final resolved = (currentUserId != null && currentUserId == event.userId)
            ? data
            : await _applyViewerFollowState(data);
        emit(state.copyWith(followings: resolved, isLoadingFollowings: false));
      } catch (e) {
        emit(
          state.copyWith(
            isLoadingFollowings: false,
            errorMessage: e.toString(),
          ),
        );
      }
    });

    on<ToggleFollow>((event, emit) async {
      try {
        await repository.toggleFollowStatus(event.isFollowing, event.userId);
        // Refresh correct lists of the list owner
        add(FetchFollowers(event.listOwnerId));
        add(FetchFollowings(event.listOwnerId));
      } catch (e) {
        Fluttertoast.showToast(msg: "Error updating follow status");
      }
    });
  }

  /// Resolves each listed user's follow button against the logged-in viewer's
  /// actual following list because the backend `status` field reflects row activity.
  Future<List<Follower?>> _applyViewerFollowState(List<Follower?> items) async {
    try {
      final currentUserId = await getIt<AuthLocalDataSource>().getUserId();
      if (currentUserId == null || currentUserId.isEmpty) {
        return items;
      }
      final myFollowings = await repository.getFollowingsOfUser(currentUserId);
      final followingIds = myFollowings
          .whereType<Follower>()
          .map((f) => f.id)
          .where((id) => id.isNotEmpty)
          .toSet();
      return items
          .map(
            (item) => item?.copyWith(
              isFollowingBack: followingIds.contains(item.id),
            ),
          )
          .toList();
    } catch (_) {
      return items;
    }
  }
}
