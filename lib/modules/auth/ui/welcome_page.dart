import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';
import 'package:limlit_new/modules/auth/data/google_auth_helper.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/login');
      });
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xfff50083),
          ),
        ),
      );
    }
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthTwoFactorRequired) {
          context.read<AuthBloc>().add(ResetAuthStatus());
          context.push(AppRoutes.loginTwoFactor, extra: state.challenge);
        } else if (state is AuthSuccess) {
          resetUserSessionState(context, loadFreshData: true);
          Fluttertoast.showToast(msg: 'Login successful');
          context.go(AppRoutes.home);
        } else if (state is AuthFailure) {
          Fluttertoast.showToast(msg: state.message);
        }
      },
      child: Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF6F9),
              Color(0xFFFFE3EE),
              Color(0xFFFFCCD9),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 15.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 6),
                  // Logo
                  Image.asset(
                    'assets/images/Logo.png',
                    height: 56,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Text(
                        'Limlat',
                        style: GoogleFonts.playball(
                          fontSize: 38,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xfff50083),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  // Tagline
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5C5C5C),
                        fontFamily: 'Inter',
                      ),
                      children: [
                        TextSpan(text: 'Your '),
                        TextSpan(
                          text: 'AI-powered',
                          style: TextStyle(
                            color: Color(0xfff50083),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(text: ' academic ecosystem'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Illustration
                  Image.asset(
                    'assets/images/welcome_logo.webp',
                    height: 180,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.menu_book_rounded,
                        size: 90,
                        color: Color(0xfff50083),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildButton(
                    onPressed: () {
                      context.push('/register');
                    },
                    label: 'Create Account',
                    icon: const Icon(
                      Icons.person_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    isGradient: true,
                  ),
                  _buildButton(
                    onPressed: () {
                      Fluttertoast.showToast(msg: "Join Your School clicked");
                    },
                    label: 'Join Your School',
                    icon: const Icon(
                      Icons.school_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    isGradient: true,
                  ),
                  _buildButton(
                    onPressed: () {
                      SocialAuthHelper.showAppleNotAuthorizedDialog(context);
                    },
                    label: 'Continue with Apple',
                    icon: SvgPicture.asset(
                      'assets/icons/Apple_Inc.-Logo.wine.svg',
                      width: 18,
                      height: 18,
                    ),
                    isGradient: false,
                  ),
                  _buildButton(
                    onPressed: () {
                      SocialAuthHelper.signInWithGoogle(context);
                    },
                    label: 'Continue with Google',
                    icon: SvgPicture.asset(
                      'assets/icons/google-icon-logo.svg',
                      width: 18,
                      height: 18,
                    ),
                    isGradient: false,
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      context.push('/login');
                    },
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                          fontFamily: 'Inter',
                        ),
                        children: [
                          TextSpan(text: 'Already have an account? '),
                          TextSpan(
                            text: 'Sign In',
                            style: TextStyle(
                              color: Color(0xfff50083),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SizedBox.shrink(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildButton({
    required VoidCallback onPressed,
    required String label,
    Widget? icon,
    required bool isGradient,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      width: double.infinity,
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: isGradient
            ? const LinearGradient(
                colors: [
                  Color(0xfff50083),
                  Color(0xffd40071),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : null,
        color: isGradient ? null : Colors.white,
        border: Border.all(
          color: isGradient
              ? Colors.white.withValues(alpha: 0.3)
              : Colors.grey.shade300,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isGradient
                ? const Color(0xfff50083).withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              icon,
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: isGradient ? Colors.white : Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
