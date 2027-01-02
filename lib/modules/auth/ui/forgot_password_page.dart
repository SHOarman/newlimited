import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';

import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';

class ForgotPasswordPage extends StatelessWidget {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final ValueNotifier<bool> _isEmailValid = ValueNotifier<bool>(false);

  ForgotPasswordPage({super.key}) {
    _emailCtrl.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final value = _emailCtrl.text.trim();
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    _isEmailValid.value = emailRegex.hasMatch(value);
  }

  void _submit(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      final email = _emailCtrl.text.trim();
      context.read<AuthBloc>().add(ForgotPasswordRequested(email: email));
      print("Sending reset link to: $email");
    }
  }

  void _showErrorDialog(BuildContext context, String message, {VoidCallback? onConfirm}) {
    final messageParts = message.split('. ');
    final titleText = messageParts.isNotEmpty ? messageParts.first + (messageParts.length > 1 ? '.' : '') : message;
    final bodyText = messageParts.length > 1 ? messageParts.sublist(1).join('. ') : '';
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          contentPadding: const EdgeInsets.all(20),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xfff50083),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.priority_high,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                titleText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black,
                ),
              ),
              if (bodyText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    bodyText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    if (onConfirm != null) {
                      onConfirm();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xfff50083),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('OK', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is AuthFailure) {
              _showErrorDialog(context, state.message);
            }

            if (state is AuthForgotPasswordSuccess) {
              Fluttertoast.showToast(
                msg: "Verification code sent! Please check your email.",
              );
              context.push(
                '/email_verification',
                extra: {'email': _emailCtrl.text.trim()},
              );
            }
          },
          child: SafeArea(
            child: screenWidth > 900
                ? _buildWebLayout(context)
                : _buildMobileLayout(context),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 15.0, top: 10.0),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Color(0xfff50083),
              size: 28,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/login');
              }
            },
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 30.0,
              vertical: 10.0,
            ),
            child: Form(
              key: _formKey,
              child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),

                    // Branding cursive header logo
                    Center(
                      child: Image.asset(
                        'assets/images/Logo.png',
                        height: 60,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 5),

                    Center(
                      child: Image.asset(
                        'assets/images/WhatsApp_Image_2026-06-07_at_9.19.22_PM-removebg-preview.png',
                        height: 120,
                        fit: BoxFit.fitHeight,
                      ),
                    ),
                    const SizedBox(height: 10),

                    const Text(
                      'Forgot Password?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),

                    RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: Colors.grey,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: "Enter your email address and we'll send you\na "),
                          TextSpan(
                            text: '6-digit OTP',
                            style: TextStyle(
                              color: Color(0xfff50083),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: ' to reset your password.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Email Field
                    ValueListenableBuilder<bool>(
                      valueListenable: _isEmailValid,
                      builder: (context, isValid, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.email],
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Email is required';
                                  }
                                  if (!value.contains('@')) {
                                    return 'Enter a valid email';
                                  }
                                  return null;
                                },
                                style: const TextStyle(fontSize: 14),
                                decoration: InputDecoration(
                                  labelText: 'Email address',
                                  labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: Color(0xfff50083),
                                    size: 20,
                                  ),
                                  suffixIcon: isValid
                                      ? const Icon(
                                          Icons.check_circle,
                                          color: Colors.green,
                                          size: 18,
                                        )
                                      : null,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Color(0xfff50083),
                                      width: 1.5,
                                    ),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Colors.red, width: 1),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Colors.red, width: 1.5),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Submit Button
                            BlocBuilder<AuthBloc, AuthState>(
                              builder: (context, state) {
                                bool isLoading = state is AuthLoading;
                                bool isEnabled = isValid && !isLoading;
                                return ElevatedButton(
                                  onPressed: isEnabled ? () => _submit(context) : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isEnabled ? const Color(0xfff50083) : Colors.grey[300],
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  child: isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.send_rounded,
                                              color: isEnabled ? Colors.white : Colors.grey[600],
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Send OTP',
                                              style: TextStyle(
                                                color: isEnabled ? Colors.white : Colors.grey[600],
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                );
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Back to Login Link
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                          child: RichText(
                            text: TextSpan(
                              text: 'Remember your password? ',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              children: [
                                TextSpan(
                                  text: 'Login',
                                  style: TextStyle(
                                    color: Color(0xfff50083),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWebLayout(BuildContext context) {
    return Container(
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
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 30.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 450),
            padding: const EdgeInsets.all(40.0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Back button
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 22),
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/login');
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Calligraphy Title "Limlat"
                  Text(
                    'Limlat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 36,
                      color: const Color(0xfff50083),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Envelope illustration
                  Center(
                    child: Image.asset(
                      'assets/images/WhatsApp_Image_2026-06-07_at_9.19.22_PM-removebg-preview.png',
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.mail_outline,
                        size: 100,
                        color: Color(0xfff50083),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Forgot Password title
                  const Text(
                    'Forgot Password?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Description
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(text: "Enter your email address and we'll send you\na "),
                        TextSpan(
                          text: '6-digit OTP',
                          style: TextStyle(
                            color: Color(0xfff50083),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(text: ' to reset your password.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Email Input
                  ValueListenableBuilder<bool>(
                    valueListenable: _isEmailValid,
                    builder: (context, isValid, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.email],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Email is required';
                              }
                              if (!value.contains('@')) {
                                return 'Enter a valid email';
                              }
                              return null;
                            },
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Email address',
                              prefixIcon: const Icon(Icons.mail_outline, color: Color(0xfff50083)),
                              suffixIcon: isValid
                                  ? const Icon(Icons.check_circle, color: Colors.green, size: 18)
                                  : null,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xfff50083)),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Colors.red),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Send OTP Button
                          BlocBuilder<AuthBloc, AuthState>(
                            builder: (context, state) {
                              bool isLoading = state is AuthLoading;
                              bool isEnabled = isValid && !isLoading;
                              return ElevatedButton.icon(
                                onPressed: isEnabled ? () => _submit(context) : null,
                                icon: Icon(
                                  Icons.send_rounded,
                                  color: isEnabled ? Colors.white : Colors.grey[600],
                                  size: 18,
                                ),
                                label: Text(
                                  'Send OTP',
                                  style: TextStyle(
                                    color: isEnabled ? Colors.white : Colors.grey[600],
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isEnabled ? const Color(0xfff50083) : Colors.grey[300],
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Remember Password Login toggle
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Remember your password?', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'Login',
                            style: TextStyle(color: Color(0xfff50083), fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
