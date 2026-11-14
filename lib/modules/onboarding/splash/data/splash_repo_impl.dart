// data/splash_repo_impl.dart
import 'package:limlit_new/modules/onboarding/splash/data/splash_local_ds.dart';
import 'package:limlit_new/modules/onboarding/splash/domain/splash_repository.dart';

class SplashRepositoryImpl implements SplashRepository {
  final SplashLocalDataSource local;

  SplashRepositoryImpl(this.local);

  @override
  Future<bool> isLoggedIn() async {
    final token = await local.getToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<bool> isAppVersionSupported() async {
    // You can replace with backend version check
    return true;
  }
}
