import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shared helper for Apple Sign-In policy notice and Google OAuth (Web + Mobile)
/// without Firebase Auth.
class SocialAuthHelper {
  SocialAuthHelper._();

  static const Color _primaryColor = Color(0xFFF50083);

  /// Shows the exact unauthorized notice for Login with Apple without calling
  /// any Apple SDK or API.
  static Future<void> showAppleNotAuthorizedDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F4F6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.apple,
                    size: 30,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Apple Sign-In Unavailable',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  AuthConfig.appleNotAuthorizedMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.8,
                    height: 1.45,
                    color: Color(0xFF4B5563),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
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
                      'OK',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Resolves the callback redirect_uri to send to `POST /api/auth/google` on Web.
  static String resolveWebGoogleRedirectUri() {
    if (!kIsWeb) return AuthConfig.googleProdRedirectUri;
    final origin = Uri.base.origin;
    if (origin.contains('lms.limlat.com')) {
      return AuthConfig.googleProdRedirectUri;
    }
    return '$origin/auth/google/callback';
  }

  /// Initiates Google Login cleanly on both Web and Mobile (Android/iOS) without Firebase.
  static Future<void> signInWithGoogle(BuildContext context) async {
    if (kIsWeb) {
      await _signInWithGoogleWeb(context);
      return;
    }
    await _signInWithGoogleMobile(context);
  }

  /// Web flow: calls `GET /api/auth/google/login?mode=json` and redirects to `data.auth_url`.
  static Future<void> _signInWithGoogleWeb(BuildContext context) async {
    try {
      final authUrl = await getIt<ApiClient>().getGoogleAuthUrl();
      if (authUrl.isEmpty) {
        Fluttertoast.showToast(msg: 'Could not start Google login.');
        return;
      }
      final uri = Uri.tryParse(authUrl);
      if (uri == null) {
        Fluttertoast.showToast(msg: 'Invalid Google login URL.');
        return;
      }
      final launched = await launchUrl(
        uri,
        webOnlyWindowName: '_self',
      );
      if (!launched) {
        Fluttertoast.showToast(msg: 'Could not open Google sign-in page.');
      }
    } catch (e) {
      final msg = e is ApiException
          ? e.message
          : 'Failed to start Google login. Please try again.';
      Fluttertoast.showToast(msg: msg);
    }
  }

  /// Mobile (Android / iOS) flow: uses `google_sign_in` with `serverClientId`
  /// (NO Firebase, NO client_secret) and dispatches `GoogleLoginRequested`.
  static Future<void> _signInWithGoogleMobile(BuildContext context) async {
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId: AuthConfig.googleWebClientId,
        scopes: const ['email', 'profile', 'openid'],
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        // User cancelled the Google account picker
        return;
      }
      final auth = await account.authentication;
      final idToken = auth.idToken?.trim() ?? '';
      final accessToken = auth.accessToken?.trim() ?? '';
      final serverAuthCode = account.serverAuthCode?.trim() ?? '';

      if (idToken.isEmpty && serverAuthCode.isEmpty && accessToken.isEmpty) {
        Fluttertoast.showToast(
          msg: 'Google sign-in did not return valid credentials.',
        );
        return;
      }

      if (!context.mounted) return;
      context.read<AuthBloc>().add(
        GoogleLoginRequested(
          idToken: idToken.isNotEmpty ? idToken : null,
          code: idToken.isEmpty && serverAuthCode.isNotEmpty
              ? serverAuthCode
              : null,
          accessToken: idToken.isEmpty &&
                  serverAuthCode.isEmpty &&
                  accessToken.isNotEmpty
              ? accessToken
              : null,
        ),
      );
    } catch (e, st) {
      debugPrint('❌ Google Sign-In Mobile Error: $e\n$st');
      final raw = e.toString();
      if (raw.contains('ApiException: 10') || raw.contains('sign_in_failed')) {
        Fluttertoast.showToast(
          msg: 'Google Sign-In config error (code 10): Add Android OAuth Client ID + SHA-1 in Google Cloud Console.',
          toastLength: Toast.LENGTH_LONG,
        );
      } else {
        Fluttertoast.showToast(
          msg: 'Google sign-in failed: $raw',
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }
}
