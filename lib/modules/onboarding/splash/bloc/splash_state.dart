// splash_state.dart
abstract class SplashState {}

class SplashInitial extends SplashState {}

class SplashLoading extends SplashState {
  final int dotCount;
  SplashLoading(this.dotCount);
}

class SplashAuthenticated extends SplashState {}

class SplashUnauthenticated extends SplashState {}

class SplashUpdateRequired extends SplashState {}

class SplashBlocked extends SplashState {
  final String reason;
  SplashBlocked(this.reason);
}
