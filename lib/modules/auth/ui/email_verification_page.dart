import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';

class EmailVerificationPage extends StatelessWidget {
  final String email;
  final String? registrationToken;

  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final ValueNotifier<int> _secondsRemainingNotifier = ValueNotifier<int>(60);
  static Timer? _timer;

  EmailVerificationPage({
    super.key,
    required this.email,
    this.registrationToken,
  }) {
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsRemainingNotifier.value = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemainingNotifier.value > 0) {
        _secondsRemainingNotifier.value--;
      } else {
        _timer?.cancel();
      }
    });
  }

  void _resendCode(BuildContext context) {
    final isForgotPassword =
        registrationToken == null || registrationToken!.isEmpty;
    if (isForgotPassword) {
      context.read<AuthBloc>().add(
        ForgotPasswordRequested(email: email),
      );
    } else {
      context.read<AuthBloc>().add(
        ResendRegistrationOtpRequested(email: email),
      );
    }
    _startTimer();
  }

  void _submitWithContext(BuildContext context) {
    final otp = _otpController.text.replaceAll(RegExp(r'\D'), '');
    if (otp.length < 6) {
      Fluttertoast.showToast(msg: "Please enter the full 6-digit code");
      return;
    }
    context.read<AuthBloc>().add(
      SendEmailVerificationRequest(
        email: email,
        verificationCode: otp.substring(0, 6),
        registrationToken: registrationToken,
      ),
    );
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;

            if (state is AuthSuccess) {
              Fluttertoast.showToast(msg: 'Verification successful');
              final isForgotPassword =
                  registrationToken == null || registrationToken!.isEmpty;
              if (isForgotPassword) {
                final fallbackOtp =
                    _otpController.text.replaceAll(RegExp(r'\D'), '');
                final otp = (state.verificationCode != null &&
                        state.verificationCode!.trim().isNotEmpty)
                    ? state.verificationCode!.trim()
                    : (fallbackOtp.length >= 6
                        ? fallbackOtp.substring(0, 6)
                        : fallbackOtp);
                context.read<AuthBloc>().add(ResetAuthStatus());
                context.pushReplacement(
                  '/reset_password',
                  extra: {
                    'email': email,
                    'verificationCode': otp,
                  },
                );
              } else {
                context.read<AuthBloc>().add(ResetAuthStatus());
                context.go('/login');
              }
            }
            if (state is AuthResendOtpSuccess) {
              Fluttertoast.showToast(msg: 'New OTP sent to your email!');
            }
            if (state is AuthForgotPasswordSuccess) {
              Fluttertoast.showToast(msg: "Verification code resent!");
            }
            if (state is AuthFailure) {
              _showErrorDialog(context, state.message);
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
            child: GestureDetector(
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),

                  // Cursive Logo Header
                  Center(
                    child: Image.asset(
                      'assets/images/Logo.png',
                      height: 60,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Verify Email',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Subtitle with Email colored in pink
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                      children: [
                        const TextSpan(text: 'Please enter the 6-digit code sent to\n'),
                        TextSpan(
                          text: email,
                          style: const TextStyle(
                            color: Color(0xfff50083),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 6-Digit OTP Input Row
                  _buildOtpInputRow(context),
                  const SizedBox(height: 20),

                  // Verify Button
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      bool isLoading = state is AuthLoading;
                      return ElevatedButton(
                        onPressed: isLoading ? null : () => _submitWithContext(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xfff50083),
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
                            : const Text(
                                'Verify Now',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Resend Code Link
                  Center(
                    child: ValueListenableBuilder<int>(
                      valueListenable: _secondsRemainingNotifier,
                      builder: (context, secondsRemaining, _) {
                        return RichText(
                          text: TextSpan(
                            text: "Didn't receive code? ",
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            children: [
                              TextSpan(
                                text: secondsRemaining > 0 ? 'Resend in ${secondsRemaining}s' : 'Resend',
                                style: TextStyle(
                                  color: secondsRemaining > 0 ? Colors.grey : const Color(0xfff50083),
                                  fontWeight: FontWeight.bold,
                                ),
                                recognizer: secondsRemaining > 0
                                    ? null
                                    : (TapGestureRecognizer()
                                      ..onTap = () {
                                        _resendCode(context);
                                      }),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Thin 'or' Divider
                  Row(
                    children: [
                      Expanded(child: Divider(color: Colors.grey.shade200, thickness: 1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text('or', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                      ),
                      Expanded(child: Divider(color: Colors.grey.shade200, thickness: 1)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Custom Warning Card Design
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xfffafafa),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.mail_outline_rounded,
                            color: Color(0xfff50083),
                            size: 36,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Haven't received the email?",
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey,
                                      height: 1.4,
                                      fontFamily: 'Inter',
                                    ),
                                    children: [
                                      TextSpan(text: 'Check your '),
                                      TextSpan(
                                        text: 'spam or junk folder',
                                        style: TextStyle(
                                          color: Color(0xfff50083),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      TextSpan(text: '.\nSometimes our emails land there.'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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

                // OTP envelope image
                Center(
                  child: Image.asset(
                    'assets/images/WhatsApp_Image_2026-06-07_at_9.19.22_PM-removebg-preview.png',
                    height: 180,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.mail_lock_outlined,
                      size: 100,
                      color: Color(0xfff50083),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Header
                const Text(
                  'Verify Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),

                // Email display text
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: Colors.grey,
                      height: 1.5,
                    ),
                    children: [
                      const TextSpan(text: 'Please enter the 6-digit code sent to\n'),
                      TextSpan(
                        text: email,
                        style: const TextStyle(
                          color: Color(0xfff50083),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // OTP digits input row
                _buildOtpInputRow(context),
                const SizedBox(height: 24),

                // Verify Button
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    bool isLoading = state is AuthLoading;
                    return ElevatedButton(
                      onPressed: isLoading ? null : () => _submitWithContext(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xfff50083),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Verify Now', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Resend section
                Center(
                  child: ValueListenableBuilder<int>(
                    valueListenable: _secondsRemainingNotifier,
                    builder: (context, secondsRemaining, _) {
                      return RichText(
                        text: TextSpan(
                          text: "Didn't receive code? ",
                          style: TextStyle(color: Colors.grey[600], fontSize: 14),
                          children: [
                            TextSpan(
                              text: secondsRemaining > 0 ? 'Resend in ${secondsRemaining}s' : 'Resend',
                              style: TextStyle(
                                color: secondsRemaining > 0 ? Colors.grey : const Color(0xfff50083),
                                fontWeight: FontWeight.bold,
                              ),
                              recognizer: secondsRemaining > 0
                                  ? null
                                  : (TapGestureRecognizer()
                                    ..onTap = () {
                                      _resendCode(context);
                                    }),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // or Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey.shade200, thickness: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('or', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                    ),
                    Expanded(child: Divider(color: Colors.grey.shade200, thickness: 1)),
                  ],
                ),
                const SizedBox(height: 24),

                // Warning spam card
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xfffafafa),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.mail_outline_rounded,
                          color: Color(0xfff50083),
                          size: 36,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Haven't received the email?",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              RichText(
                                text: const TextSpan(
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey,
                                    height: 1.4,
                                    fontFamily: 'Inter',
                                  ),
                                  children: [
                                    TextSpan(text: 'Check your '),
                                    TextSpan(
                                      text: 'spam or junk folder',
                                      style: TextStyle(
                                        color: Color(0xfff50083),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(text: '.\nSometimes our emails land there.'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildOtpInputRow(BuildContext context) {
    return AutofillGroup(
      child: SizedBox(
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Visual 6-digit boxes
            IgnorePointer(
              child: AnimatedBuilder(
                animation: Listenable.merge([_otpController, _otpFocusNode]),
                builder: (context, _) {
                  final digits = _otpController.text.replaceAll(RegExp(r'\D'), '');
                  final isFocused = _otpFocusNode.hasFocus;
                  final activeIndex = digits.length.clamp(0, 5);

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      final hasChar = index < digits.length;
                      final isActive = isFocused && index == activeIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: 45,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: hasChar
                              ? const Color(0xFFFFF5F9)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isActive
                                ? const Color(0xfff50083)
                                : (hasChar
                                    ? const Color(0xfff50083).withValues(alpha: 0.45)
                                    : Colors.grey.shade300),
                            width: isActive ? 2 : 1.2,
                          ),
                        ),
                        child: Text(
                          hasChar ? digits[index] : '',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            // Single real 6-digit TextField overlaid with real hit bounds so
            // Android/iOS/Web Autofill (oneTimeCode) & Paste work natively.
            Positioned.fill(
              child: TextField(
                controller: _otpController,
                focusNode: _otpFocusNode,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                showCursor: false,
                enableInteractiveSelection: true,
                style: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 24,
                  letterSpacing: 32,
                ),
                cursorColor: Colors.transparent,
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  fillColor: Colors.transparent,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (value) {
                  final digits = value.replaceAll(RegExp(r'\D'), '');
                  if (digits != value) {
                    _otpController.value = TextEditingValue(
                      text: digits,
                      selection: TextSelection.collapsed(offset: digits.length),
                    );
                  }
                  if (digits.length == 6) {
                    TextInput.finishAutofillContext(shouldSave: false);
                    _otpFocusNode.unfocus();
                    _submitWithContext(context);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
