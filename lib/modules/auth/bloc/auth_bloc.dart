import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/error_handler.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository repository;

  AuthBloc(this.repository) : super(AuthInitial()) {
    on<LoginRequested>(_onLogin);
    on<GoogleLoginRequested>(_onGoogleLogin);
    on<LogoutRequested>(_onLogout);
    on<RegistrationRequested>(_onRegistration);
    on<SendEmailVerificationRequest>(_onSendEmailVerification);
    on<ForgotPasswordRequested>(_onForgotPasswordRequested);

    on<UsernameSuggestionRequested>(_onUsernameSuggestionRequested);
    on<ResendRegistrationOtpRequested>(_onResendRegistrationOtp);
    on<ResetPasswordRequested>(_onResetPasswordRequested);
    on<ResetAuthStatus>((event, emit) => emit(AuthInitial()));
  }

  Future<void> _onUsernameSuggestionRequested(
    UsernameSuggestionRequested event,
    Emitter<AuthState> emit,
  ) async {

    await repository.getUserSuggestion(event.username);
    try {
      final List<String> suggestions = await repository.getUserSuggestion(
        event.username,
      );
      emit(UsernameSuggestionsLoaded(suggestions));
    } catch (e) {
      // For suggestions, we usually don't want to break the UI with a full AuthFailure
      print("Suggestion error: $e");
    }
  }

  Future<void> _onLogin(LoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());

    try {
      final result = await repository.login(
        email: event.email,
        password: event.password,
      );
      if (result.requires2fa && result.challenge != null) {
        emit(AuthTwoFactorRequired(result.challenge!));
      } else {
        emit(AuthSuccess());
      }
    } on AccountSuspendedException catch (e) {
      emit(
        AuthFailure(
          e.message,
          isSuspended: true,
          suspendedReason: e.reason,
          suspendedUntil: e.suspendedUntil,
        ),
      );
    } catch (e) {
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onGoogleLogin(
    GoogleLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final result = await repository.loginWithGoogle(
        idToken: event.idToken,
        code: event.code,
        accessToken: event.accessToken,
        redirectUri: event.redirectUri,
      );
      if (result.requires2fa && result.challenge != null) {
        emit(AuthTwoFactorRequired(result.challenge!));
      } else {
        emit(AuthSuccess());
      }
    } on AccountSuspendedException catch (e) {
      emit(
        AuthFailure(
          e.message,
          isSuspended: true,
          suspendedReason: e.reason,
          suspendedUntil: e.suspendedUntil,
        ),
      );
    } catch (e) {
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onLogout(LogoutRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());

    try {
      await repository.logout();
      ProfileBloc.clearCache();
      emit(AuthInitial());
    } catch (e) {
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onRegistration(
    RegistrationRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      final token = await repository.registration(
        username: event.username,
        email: event.email,
        password: event.password,
        fullName: event.fullName,
        confirmPassword: event.confirmPassword,
        phoneNumber: event.phoneNumber,
        countryCode: event.countryCode,
      );
      print("Registration successful, token: $token");
      // emit(AuthRegistrationSuccess(email: event.email, token: token));
      emit(AuthRegistrationSuccess(email: event.email, token: token));
    } catch (e) {
      print("Registration error: $e");
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onSendEmailVerification(
    SendEmailVerificationRequest event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      print("Sending email verification for: ${event.email} with token: ${event.registrationToken}");
      await repository.sendEmailVerification(
        email: event.email,
        verificationCode: event.verificationCode,
        registrationToken: event.registrationToken,
      );
      emit(AuthSuccess(verificationCode: event.verificationCode));
    } catch (e) {
      print("Email verification error: $e");
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onForgotPasswordRequested(
    ForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    try {
      print("Sending password reset for: ${event.email}");
      await repository.forgotPassword(email: event.email);
      emit(AuthForgotPasswordSuccess());
    } catch (e) {
      print("Forgot password error: $e");
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }
  Future<void> _onResendRegistrationOtp(
    ResendRegistrationOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await repository.resendRegistrationOtp(email: event.email);
      emit(AuthResendOtpSuccess());
    } catch (e) {
      print('Resend OTP error: $e');
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }

  Future<void> _onResetPasswordRequested(
    ResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await repository.resetPassword(
        email: event.email,
        verificationCode: event.verificationCode,
        password: event.password,
        confirmPassword: event.confirmPassword,
      );
      emit(AuthResetPasswordSuccess());
    } catch (e) {
      print("Reset password error: $e");
      emit(AuthFailure(getCleanErrorMessage(e)));
    }
  }
}
