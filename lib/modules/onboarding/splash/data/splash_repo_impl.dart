// data/splash_repo_impl.dart
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/onboarding/splash/data/splash_local_ds.dart';
import 'package:limlit_new/modules/onboarding/splash/domain/splash_repository.dart';

class SplashRepositoryImpl implements SplashRepository {
  final SplashLocalDataSource local;
  final ApiClient? apiClient;

  SplashRepositoryImpl(this.local, {this.apiClient});

  @override
  Future<bool> isLoggedIn() async {
    final token = await local.getToken();
    if (token == null || token.isEmpty) {
      return false;
    }

    // Proactively refresh an expired access token once during splash before
    // Home fires parallel requests, avoiding a 401 stampede on startup.
    if (apiClient != null && isJwtExpired(token)) {
      await apiClient!.refreshSessionIfExpired(token);
      final updated = await local.getToken();
      return updated != null && updated.isNotEmpty;
    }

    return true;
  }

  @override
  Future<bool> isAppVersionSupported() async {
    // You can replace with backend version check
    return true;
  }
}
