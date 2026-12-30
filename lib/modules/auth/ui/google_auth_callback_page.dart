import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/google_auth_helper.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';

/// Handles Web Google OAuth redirect callback (`/auth/google/callback?code=...`),
/// exchanges the authorization `code` with `POST /api/auth/google`, and routes
/// either to Two-Step Verification (2FA OTP) or directly to `/home`.
class GoogleAuthCallbackPage extends StatefulWidget {
  final String code;
  final String? error;

  const GoogleAuthCallbackPage({
    super.key,
    required this.code,
    this.error,
  });

  static final Set<String> _handledCodes = {};

  static bool hasHandledCode(String code) => _handledCodes.contains(code);

  @override
  State<GoogleAuthCallbackPage> createState() => _GoogleAuthCallbackPageState();
}

class _GoogleAuthCallbackPageState extends State<GoogleAuthCallbackPage> {
  static const Color _primaryColor = Color(0xFFF50083);

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _exchangeCode();
    });
  }

  Future<void> _exchangeCode() async {
    final err = widget.error?.trim() ?? '';
    if (err.isNotEmpty) {
      setState(() {
        _errorMessage = 'Google sign-in was cancelled or denied ($err).';
      });
      return;
    }

    final code = widget.code.trim();
    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Missing Google authorization code.';
      });
      return;
    }

    if (GoogleAuthCallbackPage._handledCodes.contains(code)) {
      if (mounted) context.go(AppRoutes.login);
      return;
    }
    GoogleAuthCallbackPage._handledCodes.add(code);

    try {
      final redirectUri = SocialAuthHelper.resolveWebGoogleRedirectUri();
      final result = await getIt<AuthRepository>().loginWithGoogle(
        code: code,
        redirectUri: redirectUri,
      );
      if (!mounted) return;
      if (result.requires2fa && result.challenge != null) {
        context.go(AppRoutes.loginTwoFactor, extra: result.challenge);
      } else {
        resetUserSessionState(context, loadFreshData: true);
        Fluttertoast.showToast(msg: 'Login successful');
        context.go(AppRoutes.home);
      }
    } on AccountSuspendedException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.reason.isNotEmpty
            ? 'Account suspended: ${e.reason}'
            : e.message;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message.isNotEmpty
            ? e.message
            : 'Google login failed. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not complete Google login. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6F9),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: _errorMessage == null
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 38,
                      height: 38,
                      child: CircularProgressIndicator(
                        color: _primaryColor,
                        strokeWidth: 3,
                      ),
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Signing you in with Google...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Please wait while we verify your account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF2F2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Google Sign-In Failed',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF4B5563),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => context.go(AppRoutes.login),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Back to Login',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
