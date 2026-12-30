
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';

abstract class AuthRepository {
  Future<LoginResult> login({required String email, required String password});
  Future<LoginResult> loginWithGoogle({
    String? idToken,
    String? code,
    String? accessToken,
    String? redirectUri,
  });
  Future<void> verifyLoginOtp({
    required String challengeToken,
    required String email,
    required String otp,
  });
  Future<TwoFactorResendResult> resendLoginOtp({
    required String challengeToken,
    required String email,
  });
  Future<void> logout();
  Future<String> registration({
    required String username,
    required String email,
    required String password,
    required String? fullName,
    required String? confirmPassword,
    required String? phoneNumber,
    required String? countryCode,
  });

  Future<void> sendEmailVerification({
    required String email,
    required String verificationCode,
    String? registrationToken,
  });

  Future<void> forgotPassword({required String email});
  Future<void> resetPassword({
    required String email,
    required String verificationCode,
    required String password,
    required String confirmPassword,
  });
  Future<void> resendRegistrationOtp({required String email});
  Future<List<String>> getUserSuggestion(String userName);
}
