import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class SplashLocalDataSource {
  Future<String?> getToken();
}

class SplashLocalDataSourceImpl implements SplashLocalDataSource {
  final FlutterSecureStorage storage;

  SplashLocalDataSourceImpl(this.storage);
  static const _tokenKey = "auth_token";

  @override
  Future<String?> getToken() async {
    try {
      return await storage.read(key: _tokenKey);
    } catch (e) {
      print("Secure storage read error during splash: $e");
      return null;
    }
  }
}
