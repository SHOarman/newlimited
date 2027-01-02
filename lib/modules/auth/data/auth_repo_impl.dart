import 'package:get/get.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/video_preloader.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/modules/auth/data/auth_remote_ds.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:limlit_new/modules/social/comments/domain/comment_repository.dart';
import 'package:limlit_new/modules/social/feed/controllers/video_controller.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final AuthLocalDataSource local;

  AuthRepositoryImpl(this.remote, this.local);

  @override
  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final response = await remote.login(email, password);
    return _handleAuthOrTwoFactorResponse(response);
  }

  @override
  Future<LoginResult> loginWithGoogle({
    String? idToken,
    String? code,
    String? accessToken,
    String? redirectUri,
  }) async {
    final response = await remote.loginWithGoogle(
      idToken: idToken,
      code: code,
      accessToken: accessToken,
      redirectUri: redirectUri,
    );
    return _handleAuthOrTwoFactorResponse(response);
  }

  @override
  Future<void> verifyLoginOtp({
    required String challengeToken,
    required String email,
    required String otp,
  }) async {
    final response = await remote.verifyLoginOtp(
      challengeToken: challengeToken,
      email: email,
      otp: otp,
    );
    await _persistSessionFromResponse(response);
  }

  @override
  Future<TwoFactorResendResult> resendLoginOtp({
    required String challengeToken,
    required String email,
  }) async {
    return remote.resendLoginOtp(
      challengeToken: challengeToken,
      email: email,
    );
  }

  Future<LoginResult> _handleAuthOrTwoFactorResponse(
    Map<String, dynamic> response,
  ) async {
    if (TwoFactorChallenge.isTwoFactorResponse(response)) {
      final challenge = TwoFactorChallenge.fromResponse(response);
      if (challenge.isValid) {
        return LoginResult.requiresTwoFactor(challenge);
      }
      throw Exception('Invalid two-factor challenge received from server');
    }
    await _persistSessionFromResponse(response);
    return const LoginResult.completed();
  }

  Future<void> _persistSessionFromResponse(
    Map<String, dynamic> response,
  ) async {
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final tokenMap = data['token'] as Map<String, dynamic>? ?? {};
    final token = (tokenMap['access_token'] ??
            tokenMap['accessToken'] ??
            data['access_token'] ??
            data['accessToken'] ??
            response['access_token'] ??
            response['accessToken'] ??
            '')
        .toString();
    final refreshToken = (tokenMap['refresh_token'] ??
            tokenMap['refreshToken'] ??
            data['refresh_token'] ??
            data['refreshToken'] ??
            response['refresh_token'] ??
            response['refreshToken'] ??
            '')
        .toString();

    final userMap = data['user'] as Map<String, dynamic>? ?? {};
    final userId = userMap['id'] ?? '';
    final username = userMap['username'] ?? '';
    final role = (userMap['role'] ?? userMap['Role'] ?? 'user').toString();
    final bool isAdmin = userMap['isAdmin'] == true ||
        userMap['is_admin'] == true ||
        role.toLowerCase() == 'admin' ||
        role.toLowerCase() == 'super_admin' ||
        role.toLowerCase() == 'superadmin';

    print('🔑 Extracted Token: $token');
    print('🔄 Extracted Refresh Token: $refreshToken');
    print(
        '👤 User ID: $userId, Username: $username, Role: $role, IsAdmin: $isAdmin');
    if (token.isEmpty) {
      throw Exception('Invalid credentials');
    }

    print('💾 Saving Access Token...');
    await local.saveToken(token);
    if (refreshToken.isNotEmpty) {
      print('💾 Saving Refresh Token...');
      await local.saveRefreshToken(refreshToken);
    } else {
      print('⚠️ Refresh Token is empty or null, NOT saving.');
    }
    await local.saveUserId(userId.toString());
    await local.saveUsername(username);
    await local.saveRole(role);
    await local.saveIsAdmin(isAdmin);

    // Ensure no previous account's in-memory caches remain after login
    _clearAllUserCaches();
  }

  void _clearAllUserCaches() {
    try {
      ProfileBloc.clearCache();
    } catch (_) {}
    try {
      if (getIt.isRegistered<CommentRepository>()) {
        getIt<CommentRepository>().clearCache();
      }
    } catch (_) {}
    try {
      localViewedStoryIds.clear();
    } catch (_) {}
    try {
      VideoPreloader.disposeAll();
    } catch (_) {}
    try {
      if (Get.isRegistered<VideoController>()) {
        Get.find<VideoController>().disposeAll();
      }
    } catch (_) {}
  }

  @override
  Future<void> logout() async {
    try {
      final token = await local.getToken();
      final refreshToken = await local.getRefreshToken();
      if (token != null && token.isNotEmpty) {
        await remote.logout(
          accessToken: token,
          refreshToken: refreshToken,
        );
      }
    } catch (_) {
      // Best-effort remote revoke; always clear local state
    } finally {
      await local.clearAll();
      _clearAllUserCaches();
    }
  }

  @override
  Future<String> registration({
    required String username,
    required String email,
    required String password,
    required String? fullName,
    required String? confirmPassword,
    required String? phoneNumber,
    required String? countryCode,
  }) async {
    final response = await remote.registerUser(
      username: username,
      email: email,
      password: password,
      fullName: fullName,
      confirmPassword: confirmPassword,
      phoneNumber: phoneNumber,
      countryCode: countryCode,
    );
    final token = response['token'] ?? '';
    print('');
    print('╔══════════════════════════════════════╗');
    print('║     ✅ REGISTRATION API RESPONSE      ║');
    print('╠══════════════════════════════════════╣');
    print('║  Status       : ${response['status']}');
    print('║  Token        : $token');
    print('║  Username     : $username');
    print('║  Email        : $email');
    print('║  Full Name    : $fullName');
    print('║  Phone        : $phoneNumber');
    print('╚══════════════════════════════════════╝');
    print('');

    return token; // return token to bloc
  }

  @override
  Future<void> sendEmailVerification({
    required String email,
    required String verificationCode,
    String? registrationToken,
  }) async {
    final response = await remote.sendEmailVerification(
      email: email,
      verificationCode: verificationCode,
      registrationToken: registrationToken,
    );
    if (response != 200 && response != 201) {
      throw Exception('Email verification failed');
    }
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    try {
      final response = await remote.forgotPassword(
        email: email,
      );
      print('Forgot password response: $response');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception('Forgot password failed: $e');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String verificationCode,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final response = await remote.resetPassword(
        email: email,
        verificationCode: verificationCode,
        password: password,
        confirmPassword: confirmPassword,
      );
      if (response != 200 && response != 201) {
        throw Exception('Reset password failed');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception('Reset password failed: $e');
    }
  }

  @override
  Future<void> resendRegistrationOtp({required String email}) async {
    try {
      final response = await remote.resendRegistrationOtp(email: email);
      print('Resend OTP response: $response');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception('Resend OTP failed: $e');
    }
  }

  @override
  Future<List<String>> getUserSuggestion(String userName) {
    // TODO: implement getUserSuggestion
    return remote.getUserSuggestion(userName);
  }
}
