import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:limlit_new/modules/social/groups/controllers/group_detail_controller.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

/// Returns `true` if [token] is a 3-part JWT whose `exp` claim is already past
/// or within [skew] of expiring. Returns `false` for non-JWT tokens or tokens
/// without an `exp` claim so callers can still present them to the backend.
bool isJwtExpired(
  String token, {
  Duration skew = const Duration(seconds: 60),
  DateTime? now,
}) {
  final parts = token.trim().split('.');
  if (parts.length != 3) return false;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final payloadStr = utf8.decode(base64Url.decode(normalized));
    final payload = jsonDecode(payloadStr);
    if (payload is! Map) return false;
    final exp = payload['exp'];
    if (exp is! num) return false;
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      exp.toInt() * 1000,
      isUtc: true,
    );
    final reference = (now ?? DateTime.now()).toUtc().add(skew);
    return !reference.isBefore(expiresAt);
  } catch (_) {
    return false;
  }
}

class AuthLocalDataSource {
  final FlutterSecureStorage storage;

  AuthLocalDataSource(this.storage);

  static const _tokenKey = 'auth_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userIdKey = 'user_id';
  static const _usernameKey = 'username';
  static const _roleKey = 'user_role';
  static const _isAdminKey = 'is_admin';

  String? cachedToken;
  String? cachedRefreshToken;
  String? cachedRole;
  bool? cachedIsAdmin;
  String? cachedUserId;

  Future<void> initCache() async {
    cachedToken = await getToken();
    cachedRefreshToken = await getRefreshToken();
    cachedRole = await getRole();
    cachedIsAdmin = await isAdmin();
    cachedUserId = await getUserId();
    print("🔑 Cache initialized - Token: ${cachedToken != null}, RefreshToken: ${cachedRefreshToken != null}, Role: $cachedRole, IsAdmin: $cachedIsAdmin, UserId: $cachedUserId");
  }

  Future<void> saveToken(String token) async {
    cachedToken = token;
    await storage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    if (cachedToken != null) return cachedToken;
    try {
      final token = await storage.read(key: _tokenKey);
      if (token == null || token.isEmpty) {
        cachedToken = null;
        return null;
      }
      cachedToken = token;
      return token;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearToken() async {
    cachedToken = null;
    await storage.delete(key: _tokenKey);
  }

  Future<void> saveRefreshToken(String token) async {
    cachedRefreshToken = token;
    await storage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> getRefreshToken() async {
    if (cachedRefreshToken != null && cachedRefreshToken!.isNotEmpty) {
      return cachedRefreshToken;
    }
    try {
      final token = await storage.read(key: _refreshTokenKey);
      if (token == null || token.isEmpty) {
        cachedRefreshToken = null;
        return null;
      }
      cachedRefreshToken = token;
      return token;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearRefreshToken() async {
    cachedRefreshToken = null;
    await storage.delete(key: _refreshTokenKey);
  }

  Future<void> saveUserId(String userId) async {
    if (cachedUserId != null && cachedUserId != userId) {
      ProfileBloc.clearCache();
      GroupDetailController.cachedCurrentUser = null;
      GroupModel.knownMemberCounts.clear();
    }
    cachedUserId = userId;
    await storage.write(key: _userIdKey, value: userId);
  }

  Future<String?> getUserId() async {
    if (cachedUserId != null) return cachedUserId;
    try {
      final id = await storage.read(key: _userIdKey);
      cachedUserId = id;
      return id;
    } catch (_) {
      return null;
    }
  }

  String? getUserIdSyncValue() => cachedUserId;
  String? getUserIdSync() => cachedUserId;

  String? cachedUsername;

  Future<void> saveUsername(String username) async {
    cachedUsername = username;
    await storage.write(key: _usernameKey, value: username);
  }

  Future<String?> getUsername() async {
    if (cachedUsername != null) return cachedUsername;
    try {
      final username = await storage.read(key: _usernameKey);
      cachedUsername = username;
      return username;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveRole(String role) async {
    cachedRole = role;
    await storage.write(key: _roleKey, value: role);
  }

  Future<String?> getRole() async {
    if (cachedRole != null) return cachedRole;
    try {
      final role = await storage.read(key: _roleKey);
      cachedRole = role;
      return role;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveIsAdmin(bool isAdmin) async {
    cachedIsAdmin = isAdmin;
    await storage.write(key: _isAdminKey, value: isAdmin.toString());
  }

  Future<bool> isAdmin() async {
    if (cachedIsAdmin != null) return cachedIsAdmin!;
    try {
      final value = await storage.read(key: _isAdminKey);
      final isAdm = value == 'true';
      cachedIsAdmin = isAdm;
      return isAdm;
    } catch (_) {
      return false;
    }
  }

  static const _verificationPendingKey = 'verification_pending';

  Future<void> saveVerificationPending(bool pending) {
    return storage.write(key: _verificationPendingKey, value: pending.toString());
  }

  Future<bool> isVerificationPending() async {
    try {
      final value = await storage.read(key: _verificationPendingKey);
      return value == 'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> clearAll() async {
    cachedToken = null;
    cachedRefreshToken = null;
    cachedRole = null;
    cachedIsAdmin = null;
    cachedUserId = null;
    cachedUsername = null;
    ProfileBloc.clearCache();
    GroupDetailController.cachedCurrentUser = null;
    GroupModel.knownMemberCounts.clear();
    await storage.deleteAll();
  }
}
