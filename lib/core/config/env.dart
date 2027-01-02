/// Single source of truth for backend environment URLs.
/// Change [baseOrigin] here to switch the entire app between servers.
class Env {
  Env._();

  static const String baseOrigin = 'http://localhost:8080';

  static const String apiBaseUrl = '$baseOrigin/api';
}
