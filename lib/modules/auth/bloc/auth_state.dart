import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';

abstract class AuthState {}

// this is for showing form
class AuthInitial extends AuthState {}

// this is for showing spinner
class AuthLoading extends AuthState {}

// this is for navigating to login / reset password (after verify)
class AuthSuccess extends AuthState {
  final String? verificationCode;
  AuthSuccess({this.verificationCode});
}

// Step 1 of 2FA login completed -> navigate to 2FA OTP screen
class AuthTwoFactorRequired extends AuthState {
  final TwoFactorChallenge challenge;
  AuthTwoFactorRequired(this.challenge);
}

// registration done — carry token to email verification page
class AuthRegistrationSuccess extends AuthState {
  final String email;
  final String token;
  AuthRegistrationSuccess({required this.email, required this.token});
}

// this is for successful forgot password request (OTP sent)
class AuthForgotPasswordSuccess extends AuthState {}

// this is for successful password reset
class AuthResetPasswordSuccess extends AuthState {}

// this is for successful registration OTP resend
class AuthResendOtpSuccess extends AuthState {}

// this is showing user already exists message
class AuthUserExists extends AuthState {
  final String message;
  AuthUserExists(this.message);
}

// this is showing error messge
class AuthFailure extends AuthState {
  final String message;
  final bool isSuspended;
  final String? suspendedReason;
  final String? suspendedUntil;

  AuthFailure(
    this.message, {
    this.isSuspended = false,
    this.suspendedReason,
    this.suspendedUntil,
  });
}

class UsernameSuggestionsLoaded extends AuthState {
  final List<String> suggestions;
  UsernameSuggestionsLoaded(this.suggestions);
}
