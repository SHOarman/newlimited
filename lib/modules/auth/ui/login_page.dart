import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';
import 'package:limlit_new/modules/auth/data/google_auth_helper.dart';

class LoginPage extends StatelessWidget {
  LoginPage({super.key});

  // Controllers and Keys
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final ValueNotifier<bool> _isPasswordVisible = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _rememberMe = ValueNotifier<bool>(false);

  String? validateIdentifier(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your email';
    }
    if (value.contains('@')) {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
      );
      if (!emailRegex.hasMatch(value)) {
        return 'Enter a valid email address';
      }
    } else {
      if (value.trim().length < 3) {
        return 'Username must be at least 3 characters';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<AuthBloc>().state;
      if (state is AuthFailure || state is AuthResetPasswordSuccess) {
        context.read<AuthBloc>().add(ResetAuthStatus());
      }
    });

    final double screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        body: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthTwoFactorRequired) {
              TextInput.finishAutofillContext();
              context.read<AuthBloc>().add(ResetAuthStatus());
              context.push(AppRoutes.loginTwoFactor, extra: state.challenge);
              return;
            }
            if (state is AuthSuccess) {
              TextInput.finishAutofillContext();
              resetUserSessionState(context, loadFreshData: true);
              Fluttertoast.showToast(msg: 'Login successful');
              context.go('/home');
            } else if (state is AuthFailure) {
              if (state.isSuspended) {
                final reason = (state.suspendedReason ?? '').trim();
                final parsedUntil = state.suspendedUntil != null
                    ? DateTime.tryParse(state.suspendedUntil!.trim())
                    : null;
                final formattedUntil =
                    parsedUntil != null && parsedUntil.year > 1
                        ? DateFormat('MMM dd, yyyy • hh:mm a')
                            .format(parsedUntil.toLocal())
                        : '';
                showDialog(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    contentPadding: const EdgeInsets.all(22),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Color(0xFFDC2626),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.block_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Account Suspended',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFFECACA),
                            ),
                          ),
                          child: Text(
                            reason.isNotEmpty
                                ? 'Reason: $reason'
                                : 'Your account has been suspended by an administrator.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF991B1B),
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                        if (formattedUntil.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Suspended until: $formattedUntil',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(dialogCtx),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xfff50083),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              'Close',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                return;
              }
              showDialog(
                context: context,
                builder: (context) {
                  final messageParts = state.message.split('. ');
                  final titleText = messageParts.isNotEmpty ? messageParts.first + (messageParts.length > 1 ? '.' : '') : state.message;
                  final bodyText = messageParts.length > 1 ? messageParts.sublist(1).join('. ') : '';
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
                            onPressed: () => Navigator.pop(context),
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
          },
          child: Stack(
            children: [
              SafeArea(
                child: screenWidth > 900
                    ? _buildWebLayout(context)
                    : _buildMobileLayout(context),
              ),

              // Full screen loading overlay using Bloc state
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  if (state is AuthLoading) {
                    return Container(
                      color: Colors.black.withValues(alpha: 0.4),
                      child: const Center(
                        child: Image(
                          image: AssetImage("assets/animations/loadingAnimation.gif"),
                          width: 80,
                          height: 80,
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: 30.0,
        vertical: 20.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          // Logo
          Center(
            child: Image.asset(
              'assets/images/Logo.png',
              height: 56,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 6),
          // Title
          const Text(
            'Welcome Back',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          // Subtitle
          Text(
            'Hey! Good to see you again',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),

          AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _emailController,
                    validator: validateIdentifier,
                    autofillHints: const [
                      AutofillHints.email,
                      AutofillHints.username,
                    ],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.grey, width: 1),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xffF50083), width: 1.5),
                      ),

                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.red, width: 1),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.red, width: 1.5),
                      ),

                      labelText: 'Email',
                      labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                      prefixIcon: const Icon(Icons.person_outline, color: Color(0xffF50083), size: 20),
                      
                    ),
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 15),

                  // Password Field with ValueListenableBuilder
                  ValueListenableBuilder<bool>(
                    valueListenable: _isPasswordVisible,
                    builder: (context, isVisible, child) {
                      return TextFormField(
                        controller: _passController,
                        obscureText: !isVisible,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your password';
                          }
                          return null;
                        },
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                          labelText: 'Password',
                          labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                          prefixIcon: const Icon(Icons.lock_outline, color: Color(0xffF50083), size: 20),

                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.grey, width: 1),
                          ),

                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xffF50083), width: 1.5),
                          ),

                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.red, width: 1),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.red, width: 1.5),
                          ),

                          suffixIcon: IconButton(
                            onPressed: () => _isPasswordVisible.value = !isVisible,
                            icon: Icon(
                              isVisible
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                                color: const Color(0xffF50083),
                                size: 20,
                            ),
                          ),
                        ),
                        style: const TextStyle(fontSize: 14),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),

          // Remember Me & Forgot Password Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: ValueListenableBuilder(
                      valueListenable: _rememberMe,
                      builder: (context, value, child) {
                        return Checkbox(
                          value: value,
                          onChanged: (val) =>
                              _rememberMe.value = val ?? false,
                          activeColor: const Color(0xfff50083),
                          visualDensity: VisualDensity.compact,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Remember me',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => context.push('/forgot_password'),
                child:  Text(
                  'Forgot password?',
                  style: TextStyle(
                    color: Color(0xffF50083), fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Login Button with BlocBuilder
          AnimatedBuilder(
            animation: Listenable.merge([_emailController, _passController]),
            builder: (context, child) {
              final isFormValid = _emailController.text.trim().isNotEmpty &&
                  _passController.text.trim().isNotEmpty;

              return BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  bool isLoading = state is AuthLoading;

                  return ElevatedButton(
                    onPressed: (isLoading || !isFormValid)
                        ? null
                        : () {
                            if (_formKey.currentState!.validate()) {
                              context.read<AuthBloc>().add(
                                LoginRequested(
                                  email: _emailController.text,
                                  password: _passController.text,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xfff50083),
                      disabledBackgroundColor: Colors.grey.shade400,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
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
                            'Login',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  );
                },
              );
            },
          ),


          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey.shade300)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(
                  'or',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ),
              Expanded(child: Divider(color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: () => SocialAuthHelper.signInWithGoogle(context),
            icon: SvgPicture.asset(
              'assets/icons/google-icon-logo.svg',
              width: 18,
              height: 18,
            ),
            label: const Text(
              'Continue with Google',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: () =>
                SocialAuthHelper.showAppleNotAuthorizedDialog(context),
            icon: const Icon(Icons.apple, size: 20, color: Colors.black),
            label: const Text(
              'Continue with Apple',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),

          const SizedBox(height: 16),

          Center(
            child: GestureDetector(
              onTap: () => context.pushReplacement('/register'),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        "Don't have an account?",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Register',
                      style: TextStyle(
                        color: Color(0xfff50083),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _buildWebLayout(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0F5), Color(0xFFFFF9FB)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // The main card container
              Container(
                constraints: const BoxConstraints(maxWidth: 1100),
                height: 800,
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
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left Column: Branding Pane
                      Expanded(
                        flex: 11,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFF2F6), Color(0xFFFFF9FB)],
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(50.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Limlat Calligraphy Brand Title
                                Row(
                                  children: [
                                    Text(
                                      'Limlat',
                                      style: TextStyle(
                                        fontSize: 38,
                                        color: const Color(0xfff50083),
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.8,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 40),
                                
                                // Title Header
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      height: 1.25,
                                    ),
                                    children: [
                                      TextSpan(text: 'Your '),
                                      TextSpan(
                                        text: 'AI-powered\nacademic ecosystem',
                                        style: TextStyle(color: Color(0xfff50083)),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                
                                // Description
                                const Text(
                                  'Connect, learn, and grow together with students, educators, and institutions worldwide.',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.black54,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 25),
                                
                                // Mockup cutout graphic from assets
                                Center(
                                  child: Image.asset(
                                    'assets/images/welcome_logo.webp',
                                    height: 280,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        height: 240,
                                        margin: const EdgeInsets.symmetric(vertical: 20),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFEBF3),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Center(
                                          child: Icon(Icons.school_outlined, size: 80, color: Color(0xfff50083)),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 40),
                                
                                // Bottom Features row
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildFeatureItem(Icons.flash_on, 'AI-Powered', 'Smart assistance for\nsmarter learning'),
                                    _buildFeatureItem(Icons.people, 'Connect', 'Build meaningful\nacademic connections'),
                                    _buildFeatureItem(Icons.security, 'Secure', 'Your data and privacy\ncome first'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      Expanded(
                        flex: 10,
                        child: Container(
                          color: Colors.white,
                          child: Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 55.0, vertical: 30.0),
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 440),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    RichText(
                                      textAlign: TextAlign.center,
                                      text: const TextSpan(
                                        style: TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                        children: [
                                          TextSpan(text: 'Welcome to '),
                                          TextSpan(
                                            text: 'Limlat',
                                            style: TextStyle(color: Color(0xfff50083)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Sign in or create an account to continue',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                    const SizedBox(height: 30),
                                    
                                    // Join Your School button
                                    OutlinedButton.icon(
                                      onPressed: () {},
                                      icon: const Icon(Icons.school_outlined, size: 18, color: Colors.white),
                                      label: const Text('Join Your School', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: const Color(0xfff50083),
                                        side: BorderSide.none,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    
                                    // Create Account button
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        context.pushReplacement('/register');
                                      },
                                      icon: const Icon(Icons.person_add_outlined, size: 18, color: Colors.white),
                                      label: const Text('Create Account', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: const Color(0xfff50083),
                                        side: BorderSide.none,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    
                                    // Apple Button
                                    OutlinedButton.icon(
                                      onPressed: () => SocialAuthHelper
                                          .showAppleNotAuthorizedDialog(context),
                                      icon: const Icon(Icons.apple, size: 20, color: Colors.black),
                                      label: const Text('Continue with Apple', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: Colors.grey.shade300),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    

                                    OutlinedButton.icon(
                                      onPressed: () => SocialAuthHelper
                                          .signInWithGoogle(context),
                                      icon: SvgPicture.asset("assets/icons/Google (1).svg"),

                                      label: const Text('Continue with Google', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: Colors.grey.shade300),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    
                                    // OR Divider
                                    Row(
                                      children: [
                                        Expanded(child: Divider(color: Colors.grey.shade300)),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                                          child: Text('or', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                                        ),
                                        Expanded(child: Divider(color: Colors.grey.shade300)),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    
                                    // Form Block
                                    AutofillGroup(
                                      child: Form(
                                        key: _formKey,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            TextFormField(
                                              controller: _emailController,
                                              validator: validateIdentifier,
                                              keyboardType: TextInputType.emailAddress,
                                              textInputAction: TextInputAction.next,
                                              autofillHints: const [
                                                AutofillHints.email,
                                                AutofillHints.username,
                                              ],
                                              decoration: InputDecoration(
                                                labelText: 'Enter you Email',
                                                prefixIcon: const Icon(Icons.mail_outline),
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
                                            const SizedBox(height: 16),
                                            
                                            ValueListenableBuilder<bool>(
                                              valueListenable: _isPasswordVisible,
                                              builder: (context, isVisible, child) {
                                                return TextFormField(
                                                  controller: _passController,
                                                  obscureText: !isVisible,
                                                  textInputAction: TextInputAction.done,
                                                  autofillHints: const [
                                                    AutofillHints.password,
                                                  ],
                                                  validator: (value) {
                                                    if (value == null || value.trim().isEmpty) {
                                                      return 'Enter your password';
                                                    }
                                                    return null;
                                                  },
                                                  decoration: InputDecoration(
                                                    labelText: 'Password',
                                                    prefixIcon: const Icon(Icons.lock_outline),
                                                    suffixIcon: IconButton(
                                                      onPressed: () => _isPasswordVisible.value = !isVisible,
                                                      icon: Icon(isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                                    ),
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
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    
                                    // Remember Me / Forgot password
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            ValueListenableBuilder<bool>(
                                              valueListenable: _rememberMe,
                                              builder: (context, value, child) {
                                                return Checkbox(
                                                  value: value,
                                                  activeColor: const Color(0xfff50083),
                                                  onChanged: (val) => _rememberMe.value = val ?? false,
                                                );
                                              },
                                            ),
                                            Text('Remember me', style: TextStyle(color: Colors.grey[700], fontSize: 14)),
                                          ],
                                        ),
                                        TextButton(
                                          onPressed: () => context.push('/forgot_password'),
                                          child: const Text('Forgot Password?', style: TextStyle(color: Color(0xfff50083), fontWeight: FontWeight.w600)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    
                                    // Sign In Action Button
                                    AnimatedBuilder(
                                      animation: Listenable.merge([_emailController, _passController]),
                                      builder: (context, child) {
                                        final isFormValid = _emailController.text.trim().isNotEmpty &&
                                            _passController.text.trim().isNotEmpty;
                                            
                                        return BlocBuilder<AuthBloc, AuthState>(
                                          builder: (context, state) {
                                            bool isLoading = state is AuthLoading;
                                            return ElevatedButton(
                                              onPressed: (isLoading || !isFormValid)
                                                  ? null
                                                  : () {
                                                      if (_formKey.currentState!.validate()) {
                                                        context.read<AuthBloc>().add(
                                                              LoginRequested(
                                                                email: _emailController.text,
                                                                password: _passController.text,
                                                              ),
                                                            );
                                                      }
                                                    },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xfff50083),
                                                disabledBackgroundColor: Colors.grey.shade400,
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
                                                  : const Text('Sign In', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                     const SizedBox.shrink(),const SizedBox(height: 10),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              
              // Footer Layout
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Text('Trusted by 500+ Institutions Worldwide', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                  const SizedBox(width: 12),
                  Text('•', style: TextStyle(color: Colors.grey[400])),
                  const SizedBox(width: 12),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.push('/privacy'),
                      child: Text('Privacy', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('•', style: TextStyle(color: Colors.grey[400])),
                  const SizedBox(width: 12),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.push('/terms'),
                      child: Text('Terms', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('•', style: TextStyle(color: Colors.grey[400])),
                  const SizedBox(width: 12),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.push('/support'),
                      child: Text('Support', style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: const Color(0xfff50083), size: 24),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: Colors.grey, height: 1.3),
        ),
      ],
    );
  }
}
