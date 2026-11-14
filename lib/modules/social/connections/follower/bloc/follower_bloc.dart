import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_event.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_state.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';

class FollowerBloc extends Bloc<FollowerEvent, FollowerState> {
  final FollowerRepository repository;

  FollowerBloc(this.repository) : super(FollowerState()) {
    on<FetchFollowers>((event, emit) async {
      emit(state.copyWith(isLoadingFollowers: true));
      try {
        final data = await repository.getFollowersOfUser(event.userId);
        emit(state.copyWith(followers: data, isLoadingFollowers: false));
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
        emit(state.copyWith(followings: data, isLoadingFollowings: false));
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
}
