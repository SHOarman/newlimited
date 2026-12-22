import 'package:limlit_new/core/network/api_client.dart';

class AuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSource(this.apiClient);

  Future<Map<String, dynamic>> login(String email, String password) async {
    return apiClient.login(identifier: email, password: password);
  }

  Future<void> logout({
    required String accessToken,
    String? refreshToken,
  }) async {
    return apiClient.logout(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<Map<String, dynamic>> registerUser({
    required String username,
    required String email,
    required String password,
    required String? fullName,
    required String? confirmPassword,
    required String? phoneNumber,
    required String? countryCode,
  }) async {
    return apiClient.registerUser(
      username: username,
      email: email,
      password: password,
      fullName: fullName ?? '',
      confirmPassword: confirmPassword ?? '',
      phone: phoneNumber ?? '',
    );
  }

  Future<int> sendEmailVerification({
    required String email,
    required String verificationCode,
    String? registrationToken,
  }) async {
    return apiClient.verifyEmail(
      email: email,
      verificationCode: verificationCode,
      registrationToken: registrationToken,
    );
  }

  Future<int> resendRegistrationOtp({
    required String email,
  }) async {
    return apiClient.resendRegistrationOtp(email: email);
  }

  Future<int> forgotPassword({
    required String email,
  }) async {
    return apiClient.forgotPassword(email: email);
  }

  Future<int> resetPassword({
    required String email,
    required String verificationCode,
    required String password,
    required String confirmPassword,
  }) async {
    return apiClient.resetPassword(
      email: email,
      verificationCode: verificationCode,
      password: password,
      confirmPassword: confirmPassword,
    );
  }

  Future<List<String>> getUserSuggestion(String userName) async {
    return await apiClient.getUsernameSuggestions(userName);
  }
}
