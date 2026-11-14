// domain/splash_repository.dart
abstract class SplashRepository {
  Future<bool> isLoggedIn();
  Future<bool> isAppVersionSupported();
}
