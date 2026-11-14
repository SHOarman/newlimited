
abstract class AuthRepository {
  Future<void> login({required String email, required String password});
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
