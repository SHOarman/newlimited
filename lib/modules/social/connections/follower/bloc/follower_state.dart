import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';

class FollowerState {
  final List<Follower?> followers;
  final List<Follower?> followings;
  final int otherFollowersCount;
  final bool isLoadingFollowers;
  final bool isLoadingFollowings;
  final bool isProfileLocked;
  final String? errorMessage;

  FollowerState({
    this.followers = const [],
    this.followings = const [],
    this.otherFollowersCount = 0,
    this.isLoadingFollowers = false,
    this.isLoadingFollowings = false,
    this.isProfileLocked = false,
    this.errorMessage,
  });

  FollowerState copyWith({
    List<Follower?>? followers,
    List<Follower?>? followings,
    int? otherFollowersCount,
    bool? isLoadingFollowers,
    bool? isLoadingFollowings,
    bool? isProfileLocked,
    String? errorMessage,
  }) {
    return FollowerState(
      followers: followers ?? this.followers,
      followings: followings ?? this.followings,
      otherFollowersCount: otherFollowersCount ?? this.otherFollowersCount,
      isLoadingFollowers: isLoadingFollowers ?? this.isLoadingFollowers,
      isLoadingFollowings: isLoadingFollowings ?? this.isLoadingFollowings,
      isProfileLocked: isProfileLocked ?? this.isProfileLocked,
      errorMessage: errorMessage,
    );
  }
}
