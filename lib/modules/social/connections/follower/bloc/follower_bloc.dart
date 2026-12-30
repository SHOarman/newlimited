import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_event.dart';
import 'package:limlit_new/modules/social/connections/follower/bloc/follower_state.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/connections/follower/domain/follower_repository.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

class FollowerBloc extends Bloc<FollowerEvent, FollowerState> {
  final FollowerRepository repository;

  FollowerBloc(this.repository) : super(FollowerState()) {
    on<FetchFollowers>((event, emit) async {
      emit(
        state.copyWith(
          isLoadingFollowers: true,
          isProfileLocked: false,
          errorMessage: null,
        ),
      );
      try {
        final result = await repository.getFollowersSummary(
          event.userId,
          search: event.search,
        );
        final resolved = await _applyViewerFollowState(result.users);
        emit(
          state.copyWith(
            followers: resolved,
            otherFollowersCount: result.otherCount,
            isLoadingFollowers: false,
            isProfileLocked: false,
          ),
        );
      } on ApiException catch (e) {
        final locked = e.isProfileLocked || e.statusCode == 403;
        emit(
          state.copyWith(
            isLoadingFollowers: false,
            isProfileLocked: locked,
            errorMessage: locked
                ? (e.message.trim().isNotEmpty
                    ? e.message.trim()
                    : 'This profile is locked. Only friends can view this list.')
                : e.message,
          ),
        );
      } catch (e) {
        emit(
          state.copyWith(isLoadingFollowers: false, errorMessage: e.toString()),
        );
      }
    });

    on<FetchFollowings>((event, emit) async {
      emit(
        state.copyWith(
          isLoadingFollowings: true,
          isProfileLocked: false,
          errorMessage: null,
        ),
      );
      try {
        final data = await repository.getFollowingsOfUser(
          event.userId,
          search: event.search,
        );
        final currentUserId = await getIt<AuthLocalDataSource>().getUserId();
        final resolved = (currentUserId != null && currentUserId == event.userId)
            ? data
            : await _applyViewerFollowState(data);
        emit(
          state.copyWith(
            followings: resolved,
            isLoadingFollowings: false,
            isProfileLocked: false,
          ),
        );
      } on ApiException catch (e) {
        final locked = e.isProfileLocked || e.statusCode == 403;
        emit(
          state.copyWith(
            isLoadingFollowings: false,
            isProfileLocked: locked,
            errorMessage: locked
                ? (e.message.trim().isNotEmpty
                    ? e.message.trim()
                    : 'This profile is locked. Only friends can view this list.')
                : e.message,
          ),
        );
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
        ProfileBloc.clearCache();
        FeedBloc.syncUserFollow(
          event.userId,
          isFollowing: !event.isFollowing,
          invalidateRelationshipTabs: true,
        );
        // Refresh correct lists of the list owner
        add(FetchFollowers(event.listOwnerId, search: event.activeSearch));
        add(FetchFollowings(event.listOwnerId, search: event.activeSearch));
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
