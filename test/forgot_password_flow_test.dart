import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  bool failForgotWith404 = false;
  Map<String, String>? lastResetCall;

  @override
  Future<void> forgotPassword({required String email}) async {
    if (failForgotWith404) {
      throw ApiException(
        message: 'User with this email does not exist',
        statusCode: 404,
      );
    }
  }

  @override
  Future<void> sendEmailVerification({
    required String email,
    required String verificationCode,
    String? registrationToken,
  }) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String verificationCode,
    required String password,
    required String confirmPassword,
  }) async {
    lastResetCall = {
      'email': email,
      'verification_code': verificationCode,
      'new_password': password,
      'confirm_password': confirmPassword,
    };
  }

  @override
  Future<List<String>> getUserSuggestion(String userName) async => const [];

  @override
  Future<LoginResult> login({
    required String email,
    required String password,
  }) async =>
      const LoginResult.completed();

  @override
  Future<LoginResult> loginWithGoogle({
    String? idToken,
    String? code,
    String? accessToken,
    String? redirectUri,
  }) async =>
      const LoginResult.completed();

  @override
  Future<void> logout() async {}

  @override
  Future<String> registration({
    required String username,
    required String email,
    required String password,
    required String? fullName,
    required String? confirmPassword,
    required String? phoneNumber,
    required String? countryCode,
  }) async =>
      '';

  @override
  Future<TwoFactorResendResult> resendLoginOtp({
    required String challengeToken,
    required String email,
  }) async =>
      const TwoFactorResendResult(challengeToken: '');

  @override
  Future<void> resendRegistrationOtp({required String email}) async {}

  @override
  Future<void> verifyLoginOtp({
    required String challengeToken,
    required String email,
    required String otp,
  }) async {}
}

void main() {
  group('3-step Forgot Password flow (AuthBloc)', () {
    test('Step 1 surfaces exact 404 message when email does not exist', () async {
      final repo = _FakeAuthRepository()..failForgotWith404 = true;
      final bloc = AuthBloc(repo);
      addTearDown(bloc.close);

      final states = <AuthState>[];
      final sub = bloc.stream.listen(states.add);
      addTearDown(sub.cancel);

      bloc.add(ForgotPasswordRequested(email: 'nobody@example.com'));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(states.last, isA<AuthFailure>());
      expect(
        (states.last as AuthFailure).message,
        equals('User with this email does not exist'),
      );
    });

    test('Step 2 preserves verified OTP in AuthSuccess and Step 3 submits without current_password', () async {
      final repo = _FakeAuthRepository();
      final bloc = AuthBloc(repo);
      addTearDown(bloc.close);

      final states = <AuthState>[];
      final sub = bloc.stream.listen(states.add);
      addTearDown(sub.cancel);

      bloc.add(
        SendEmailVerificationRequest(
          email: 'user@example.com',
          verificationCode: '123456',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(states.last, isA<AuthSuccess>());
      final verifiedOtp = (states.last as AuthSuccess).verificationCode;
      expect(verifiedOtp, equals('123456'));

      bloc.add(
        ResetPasswordRequested(
          email: 'user@example.com',
          verificationCode: verifiedOtp!,
          password: 'newPassword123',
          confirmPassword: 'newPassword123',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(states.last, isA<AuthResetPasswordSuccess>());
      expect(
        repo.lastResetCall,
        equals({
          'email': 'user@example.com',
          'verification_code': '123456',
          'new_password': 'newPassword123',
          'confirm_password': 'newPassword123',
        }),
      );
    });
  });
}
