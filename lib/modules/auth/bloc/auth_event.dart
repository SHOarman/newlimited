abstract class AuthEvent {}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested({required this.email, required this.password});
}

class GoogleLoginRequested extends AuthEvent {
  final String? idToken;
  final String? code;
  final String? accessToken;
  final String? redirectUri;

  GoogleLoginRequested({
    this.idToken,
    this.code,
    this.accessToken,
    this.redirectUri,
  });
}

// now i need to add logout eventclass LogoutRequested extends AuthEvent {}
class LogoutRequested extends AuthEvent {}

// now i need to add registration event
class RegistrationRequested extends AuthEvent {
  final String username;
  final String email;
  final String password;
  final String? fullName;
  final String? confirmPassword;
  final String? phoneNumber;
  final String? countryCode;

  RegistrationRequested({
    required this.username,
    required this.email,
    required this.password,
    this.fullName,
    this.confirmPassword,
    this.phoneNumber,
    this.countryCode,
  });
}

class SendEmailVerificationRequest extends AuthEvent {
  final String email;
  final String verificationCode;
  final String? registrationToken;
  SendEmailVerificationRequest({
    required this.email,
    required this.verificationCode,
    this.registrationToken,
  });
}

class ForgotPasswordRequested extends AuthEvent {
  final String email;

  ForgotPasswordRequested({required this.email});
}

class ResetAuthStatus extends AuthEvent {}

class ResetPasswordRequested extends AuthEvent {
  final String email;
  final String verificationCode;
  final String password;
  final String confirmPassword;

  ResetPasswordRequested({
    required this.email,
    required this.verificationCode,
    required this.password,
    required this.confirmPassword,
  });
}

class ResendRegistrationOtpRequested extends AuthEvent {
  final String email;
  ResendRegistrationOtpRequested({required this.email});
}

class UsernameSuggestionRequested extends AuthEvent {
  final String username;
  UsernameSuggestionRequested(this.username);
}
