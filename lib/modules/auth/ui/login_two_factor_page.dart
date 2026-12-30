import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:limlit_new/modules/auth/domain/auth_repository.dart';

class LoginTwoFactorPage extends StatefulWidget {
  final TwoFactorChallenge challenge;

  const LoginTwoFactorPage({
    super.key,
    required this.challenge,
  });

  @override
  State<LoginTwoFactorPage> createState() => _LoginTwoFactorPageState();
}

class _LoginTwoFactorPageState extends State<LoginTwoFactorPage> {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _softPinkBg = Color(0xFFFFF0F6);

  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  late String _challengeToken;
  Timer? _resendTimer;
  int _resendSeconds = 30;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _inlineError;
  int? _attemptsRemaining;
  bool _mustResend = false;

  @override
  void initState() {
    super.initState();
    _challengeToken = widget.challenge.challengeToken;
    _startResendTimer(30);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _otpFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _startResendTimer(int seconds) {
    _resendTimer?.cancel();
    final initial = seconds > 0 ? seconds : 30;
    setState(() => _resendSeconds = initial);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds > 1) {
        setState(() => _resendSeconds -= 1);
      } else {
        setState(() => _resendSeconds = 0);
        timer.cancel();
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying) return;
    final otp = _otpController.text.replaceAll(RegExp(r'\D'), '');
    if (otp.length < 6) {
      setState(() {
        _inlineError = 'Please enter the full 6-digit verification code.';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _inlineError = null;
    });

    try {
      await getIt<AuthRepository>().verifyLoginOtp(
        challengeToken: _challengeToken,
        email: widget.challenge.email,
        otp: otp.substring(0, 6),
      );
      if (!mounted) return;
      TextInput.finishAutofillContext();
      try {
        context.read<AuthBloc>().add(ResetAuthStatus());
      } catch (_) {}
      resetUserSessionState(context, loadFreshData: true);
      Fluttertoast.showToast(msg: 'Login successful');
      context.go(AppRoutes.home);
    } on AccountSuspendedException catch (e) {
      if (!mounted) return;
      setState(() => _isVerifying = false);
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'Account Suspended',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(
            e.reason.isNotEmpty
                ? 'Reason: ${e.reason}'
                : 'Your account has been suspended by an administrator.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) context.go(AppRoutes.login);
    } on TwoFactorOtpException catch (e) {
      if (!mounted) return;
      _otpController.clear();
      final tooMany = e.isTooManyAttempts;
      setState(() {
        _isVerifying = false;
        _attemptsRemaining = e.attemptsRemaining;
        _mustResend = tooMany || (e.attemptsRemaining == 0);
        if (tooMany) {
          _inlineError = e.message.isNotEmpty
              ? e.message
              : 'Too many failed attempts. Please request a new code.';
          if (e.retryAfterSeconds != null && e.retryAfterSeconds! > 0) {
            _startResendTimer(e.retryAfterSeconds!);
          } else {
            _resendTimer?.cancel();
            _resendSeconds = 0;
          }
        } else {
          final suffix = e.attemptsRemaining != null
              ? ' (${e.attemptsRemaining} ${e.attemptsRemaining == 1 ? 'attempt' : 'attempts'} remaining)'
              : '';
          _inlineError = '${e.message}$suffix';
        }
      });
      if (!_mustResend && mounted) {
        _otpFocusNode.requestFocus();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _inlineError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _resendOtp() async {
    if (_isResending || _resendSeconds > 0) return;

    setState(() {
      _isResending = true;
      _inlineError = null;
    });

    try {
      final result = await getIt<AuthRepository>().resendLoginOtp(
        challengeToken: _challengeToken,
        email: widget.challenge.email,
      );
      if (!mounted) return;
      _otpController.clear();
      setState(() {
        _challengeToken = result.challengeToken;
        _isResending = false;
        _attemptsRemaining = null;
        _mustResend = false;
        _inlineError = null;
      });
      _startResendTimer(result.retryAfterSeconds);
      _otpFocusNode.requestFocus();
      Fluttertoast.showToast(
        msg: result.message.isNotEmpty
            ? result.message
            : 'A new verification code was sent to ${widget.challenge.displayEmail}',
      );
    } on TwoFactorOtpException catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _inlineError = e.message;
      });
      if (e.retryAfterSeconds != null && e.retryAfterSeconds! > 0) {
        _startResendTimer(e.retryAfterSeconds!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _inlineError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _buildOtpInputRow() {
    return AutofillGroup(
      child: SizedBox(
        height: 58,
        child: Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              child: AnimatedBuilder(
                animation: Listenable.merge([_otpController, _otpFocusNode]),
                builder: (context, _) {
                  final digits =
                      _otpController.text.replaceAll(RegExp(r'\D'), '');
                  final isFocused = _otpFocusNode.hasFocus;
                  final activeIndex = digits.length.clamp(0, 5);

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      final hasChar = index < digits.length;
                      final isActive = isFocused && index == activeIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: 46,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: hasChar ? _softPinkBg : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _inlineError != null && !hasChar
                                ? const Color(0xFFFCA5A5)
                                : (isActive
                                    ? _primaryColor
                                    : (hasChar
                                        ? _primaryColor.withValues(alpha: 0.45)
                                        : const Color(0xFFE5E7EB))),
                            width: isActive ? 2 : 1.3,
                          ),
                        ),
                        child: Text(
                          hasChar ? digits[index] : '',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: TextField(
                controller: _otpController,
                focusNode: _otpFocusNode,
                enabled: !_isVerifying,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                showCursor: false,
                enableInteractiveSelection: true,
                style: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 22,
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
                  if (_inlineError != null && digits.isNotEmpty) {
                    setState(() => _inlineError = null);
                  }
                  if (digits.length == 6 && !_mustResend) {
                    _otpFocusNode.unfocus();
                    _verifyOtp();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.sizeOf(context).width >= 760;
    final providerBadge = widget.challenge.provider.toUpperCase() == 'GOOGLE'
        ? 'Google Login Security'
        : 'Two-Step Verification';

    final cardContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _primaryColor,
                size: 21,
              ),
              onPressed: () {
                try {
                  context.read<AuthBloc>().add(ResetAuthStatus());
                } catch (_) {}
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.login);
                }
              },
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _softPinkBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                providerBadge,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: _softPinkBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 34,
              color: _primaryColor,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Two-Step Verification',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 8),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF6B7280),
            ),
            children: [
              const TextSpan(text: 'Enter the 6-digit code sent to '),
              TextSpan(
                text: widget.challenge.displayEmail,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _primaryColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),

        _buildOtpInputRow(),

        if (_inlineError != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _inlineError!,
                    style: const TextStyle(
                      fontSize: 12.8,
                      color: Color(0xFF991B1B),
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_attemptsRemaining != null &&
            _attemptsRemaining! > 0 &&
            _inlineError == null) ...[
          const SizedBox(height: 10),
          Text(
            '$_attemptsRemaining ${_attemptsRemaining == 1 ? 'attempt' : 'attempts'} remaining',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFFD97706),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 22),

        AnimatedBuilder(
          animation: _otpController,
          builder: (context, _) {
            final digitCount =
                _otpController.text.replaceAll(RegExp(r'\D'), '').length;
            final canVerify = !_isVerifying && !_mustResend && digitCount == 6;
            return ElevatedButton(
              onPressed: canVerify ? _verifyOtp : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                disabledBackgroundColor: const Color(0xFFE5E7EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isVerifying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Verify & Sign In',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            );
          },
        ),

        const SizedBox(height: 18),

        // Resend Code with 30s countdown
        Center(
          child: _resendSeconds > 0
              ? Text(
                  'Resend code in ${_resendSeconds}s',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w600,
                  ),
                )
              : TextButton.icon(
                  onPressed: _isResending ? null : _resendOtp,
                  icon: _isResending
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _primaryColor,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    _isResending ? 'Sending new code...' : 'Resend Code',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  style: TextButton.styleFrom(foregroundColor: _primaryColor),
                ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.mark_email_unread_outlined,
                color: _primaryColor,
                size: 19,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Didn't receive the code? Check your spam or junk folder.",
                  style: TextStyle(
                    fontSize: 12.2,
                    color: Color(0xFF6B7280),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: isWeb ? null : Colors.white,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: isWeb
              ? const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFF0F5), Color(0xFFFFF9FB)],
                  ),
                )
              : null,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWeb ? 24 : 24,
                  vertical: 24,
                ),
                child: isWeb
                    ? Container(
                        constraints: const BoxConstraints(maxWidth: 440),
                        padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: cardContent,
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: cardContent,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
