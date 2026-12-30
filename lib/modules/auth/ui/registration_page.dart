import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';

import 'package:limlit_new/modules/auth/bloc/auth_bloc.dart';
import 'package:limlit_new/modules/auth/bloc/auth_event.dart';
import 'package:limlit_new/modules/auth/bloc/auth_state.dart';

class RegisterPage extends StatelessWidget {
  final _formKey = GlobalKey<FormState>();

  final _fullNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _countryCodeCtrl = TextEditingController(text: '+1');
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  final ValueNotifier<String> _countryCodeNotifier = ValueNotifier<String>('+1');
  final ValueNotifier<bool> _agreePrivacy = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isPasswordObscured = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _isConfirmPasswordObscured = ValueNotifier<bool>(true);

  final ValueNotifier<int> _passwordStrength = ValueNotifier<int>(0);
  final ValueNotifier<String> _passwordStrengthText = ValueNotifier<String>('');
  final ValueNotifier<Color> _passwordStrengthColor = ValueNotifier<Color>(Colors.grey);
  final ValueNotifier<bool> _hasMinLength = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _hasLettersAndOthers = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _passwordsMatch = ValueNotifier<bool>(false);

  RegisterPage({super.key}) {
    _passwordCtrl.addListener(_onPasswordChanged);
    _confirmPasswordCtrl.addListener(_onConfirmPasswordChanged);
  }

  String _getFlagEmoji(String code) {
    const map = {
      '+1': '🇺🇸',
      '+880': '🇧🇩',
      '+91': '🇮🇳',
      '+44': '🇬🇧',
      '+92': '🇵🇰',
      '+971': '🇦🇪',
      '+966': '🇸🇦',
      '+60': '🇲🇾',
      '+65': '🇸🇬',
      '+86': '🇨🇳',
      '+81': '🇯🇵',
      '+49': '🇩🇪',
      '+33': '🇫🇷',
      '+7': '🇷🇺',
      '+61': '🇦🇺',
      '+39': '🇮🇹',
      '+34': '🇪🇸',
      '+90': '🇹🇷',
      '+55': '🇧🇷',
      '+20': '🇪🇬',
      '+27': '🇿🇦',
      '+82': '🇰🇷',
      '+850': '🇰🇵',
      '+94': '🇱🇰',
      '+977': '🇳🇵',
      '+93': '🇦ف',
      '+965': '🇰🇼',
      '+974': '🇶🇦',
      '+968': '🇴🇲',
      '+973': '🇧🇭',
    };
    var cleanCode = code.trim();
    if (cleanCode.isNotEmpty && !cleanCode.startsWith('+')) {
      cleanCode = '+$cleanCode';
    }
    return map[cleanCode] ?? '🏳️';
  }

  void _onPasswordChanged() {
    final password = _passwordCtrl.text;
    final hasMinLength = password.length >= 8;

    final hasLetters = RegExp(r'[a-zA-Z]').hasMatch(password);
    final hasNumbers = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);

    final hasLettersAndOthers = hasLetters && (hasNumbers || hasSpecial);

    int strength = 0;
    String text = '';
    Color color = Colors.grey;

    if (password.isNotEmpty) {
      if (password.length < 8) {
        strength = 1;
        text = 'Too short';
        color = Colors.red;
      } else {
        if (hasLetters && !hasNumbers && !hasSpecial) {
          strength = 2;
          text = 'Weak';
          color = Colors.orange;
        } else if (hasLettersAndOthers) {
          if (hasLetters && hasNumbers && hasSpecial) {
            strength = 4;
            text = 'Strong';
            color = Colors.green;
          } else {
            strength = 3;
            text = 'Medium';
            color = Colors.orange;
          }
        } else {
          strength = 2;
          text = 'Weak';
          color = Colors.orange;
        }
      }

      if (password.length >= 12 && hasLetters && hasNumbers && hasSpecial) {
        strength = 5;
        text = 'Very Strong';
        color = Colors.green;
      }
    }

    _hasMinLength.value = hasMinLength;
    _hasLettersAndOthers.value = hasLettersAndOthers;
    _passwordStrength.value = strength;
    _passwordStrengthText.value = text;
    _passwordStrengthColor.value = color;
    _passwordsMatch.value =
        _passwordCtrl.text == _confirmPasswordCtrl.text &&
            _confirmPasswordCtrl.text.isNotEmpty;
  }

  void _onConfirmPasswordChanged() {
    _passwordsMatch.value =
        _passwordCtrl.text == _confirmPasswordCtrl.text &&
            _confirmPasswordCtrl.text.isNotEmpty;
  }

  void _submit(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      if (!_agreePrivacy.value) {
        Fluttertoast.showToast(msg: "Please agree to the privacy policy");
        return;
      }

      print('');
      print('╔══════════════════════════════════════╗');
      print('║       📝 REGISTRATION DATA            ║');
      print('╠══════════════════════════════════════╣');
      print('║  Full Name    : ${_fullNameCtrl.text.trim()}');
      print('║  Username     : ${_usernameCtrl.text.trim()}');
      print('║  Email        : ${_emailCtrl.text.trim()}');
      print(
        '║  Phone        : ${_countryCodeCtrl.text.trim()}${_phoneCtrl.text.trim()}',
      );
      print(
        '║  Password     : ${'*' * _passwordCtrl.text.length} (${_passwordCtrl.text.length} chars)',
      );
      print('║  Pwd Strength : ${_passwordStrengthText.value}');
      print('║  Agree Policy : ${_agreePrivacy.value}');
      print('╚══════════════════════════════════════╝');
      print('');

      context.read<AuthBloc>().add(
        RegistrationRequested(
          fullName: _fullNameCtrl.text.trim(),
          username: _usernameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phoneNumber:
          '${_countryCodeCtrl.text.trim()}${_phoneCtrl.text.trim()}',
          password: _passwordCtrl.text,
          confirmPassword: _confirmPasswordCtrl.text,
        ),
      );
    }
  }

  void _showErrorDialog(
      BuildContext context,
      String message, {
        VoidCallback? onConfirm,
      }) {
    final messageParts = message.split('. ');
    final titleText = messageParts.isNotEmpty
        ? messageParts.first + (messageParts.length > 1 ? '.' : '')
        : message;
    final bodyText = messageParts.length > 1
        ? messageParts.sublist(1).join('. ')
        : '';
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
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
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
                  child: const Text(
                    'OK',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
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
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          print('AuthState changed: $state');
          if (state is AuthRegistrationSuccess) {
            TextInput.finishAutofillContext();
            Fluttertoast.showToast(msg: 'Registration successful');
            context.push(
              '/email_verification',
              extra: {
                'email': state.email,
                'registrationToken': state.token,
              },
            );
          }
          if (state is AuthUserExists) {
            _showErrorDialog(
              context,
              state.message,
              onConfirm: () {
                context.go('/login');
              },
            );
          }
          if (state is AuthFailure) {
            _showErrorDialog(context, state.message);
          }
        },
        child: Stack(
          children: [
            SafeArea(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.opaque,
                child: screenWidth > 900
                    ? _buildWebLayout(context)
                    : _buildMobileLayout(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Prominent Pink Chevron Back Button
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
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Image.asset(
                        'assets/images/Logo.png',
                        height: 60,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.app_registration,
                          size: 60,
                          color: Color(0xfff50083),
                        ),
                      ),
                    ),
                    const Text(
                      'Register',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Connect, learn, and grow together',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 20),

                    _buildTextField(
                      controller: _fullNameCtrl,
                      hint: 'Type Your Full Name',
                      icon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      validator: (value) => value!.isEmpty ? 'Full name required' : null,
                    ),
                    const SizedBox(height: 15),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 110,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ValueListenableBuilder<String>(
                                valueListenable: _countryCodeNotifier,
                                builder: (context, countryCode, _) {
                                  return TextFormField(
                                    controller: _countryCodeCtrl,
                                    onChanged: (value) {
                                      _countryCodeNotifier.value = value;
                                    },
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.telephoneNumberCountryCode,
                                    ],
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    decoration: InputDecoration(
                                      prefixIcon: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 12.0,
                                          right: 8.0,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _getFlagEmoji(countryCode),
                                              style: const TextStyle(
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      prefixIconConstraints: const BoxConstraints(
                                        minWidth: 0,
                                        minHeight: 0,
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 8,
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
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Padding(
                              padding: EdgeInsets.only(left: 4.0),
                              child: Text(
                                'Country Code',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _phoneCtrl,
                            hint: 'Phone Number',
                            icon: Icons.phone_android_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                              AutofillHints.telephoneNumberNational,
                            ],
                            validator: (value) => value!.isEmpty ? 'Phone required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    _buildTextField(
                      controller: _emailCtrl,
                      hint: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (value) => !value!.contains('@') ? 'Invalid email' : null,
                    ),
                    const SizedBox(height: 15),

                    _buildPasswordInput(),
                    const SizedBox(height: 10),
                    _buildPasswordStrengthBar(),
                    const SizedBox(height: 15),

                    _buildConfirmPasswordInput(),
                    const SizedBox(height: 20),

                    _buildPasswordRequirementsCard(),
                    const SizedBox(height: 20),

                    ValueListenableBuilder<bool>(
                      valueListenable: _agreePrivacy,
                      builder: (context, agreePrivacy, _) {
                        return Row(
                          children: [
                            Checkbox(
                              value: agreePrivacy,
                              onChanged: (bool? value) {
                                _agreePrivacy.value = value ?? false;
                              },
                              activeColor: const Color(0xfff50083),
                              visualDensity: VisualDensity.compact,
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontSize: 14,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: 'I agree with ',
                                    ),
                                    TextSpan(
                                      text: 'privacy policy',
                                      style: const TextStyle(
                                        color: Color(0xFFF50083),
                                        fontWeight: FontWeight.bold,
                                      ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () {
                                          Fluttertoast.showToast(msg: 'Privacy policy clicked');
                                        },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    ValueListenableBuilder<bool>(
                      valueListenable: _agreePrivacy,
                      builder: (context, agreePrivacy, _) {
                        return BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            bool isLoading = state is AuthLoading;
                            return ElevatedButton(
                              onPressed: (isLoading || !agreePrivacy) ? null : () => _submit(context),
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
                                      'Register',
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

                    Center(
                      child: GestureDetector(
                        onTap: () => context.go('/login'),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 20,
                          ),
                          child: RichText(
                            text: TextSpan(
                              text: 'You already have an account? ',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                              children: const [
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
                    const SizedBox(height: 20),
                  ],
                ),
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
                                      TextSpan(text: 'Create your account\n'),
                                      TextSpan(
                                        text: 'Join a smarter academic community.',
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
                                    'assets/images/register_logo.webp',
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
                                    _buildFeatureItem(Icons.security, 'Secure', 'Your data is protected\nwith top-grade security'),
                                    _buildFeatureItem(Icons.people, 'Community', 'Connect with a global\nacademic network'),
                                    _buildFeatureItem(Icons.menu_book, 'Learn', 'Access tools that\nempower learning'),
                                    _buildFeatureItem(Icons.trending_up, 'Grow', 'Build your skills and\nachieve more'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      
                      // Right Column: Register Form Pane
                      Expanded(
                        flex: 10,
                        child: Container(
                          color: Colors.white,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 55.0, vertical: 30.0),
                            child: AutofillGroup(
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
                                          context.go('/login');
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  
                                  Text(
                                    'Limlat',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 32,
                                      color: const Color(0xfff50083),
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Register',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Connect, learn, and grow together',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  
                                  _buildTextField(
                                    controller: _fullNameCtrl,
                                    hint: 'Type Your Full Name',
                                    icon: Icons.person_outline,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.name],
                                    validator: (value) => value!.isEmpty ? 'Full name required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                       Container(
                                         width: 110,
                                         decoration: BoxDecoration(
                                           color: Colors.white,
                                           borderRadius: BorderRadius.circular(8),
                                         ),
                                         child: ValueListenableBuilder<String>(
                                           valueListenable: _countryCodeNotifier,
                                           builder: (context, countryCode, _) {
                                             return TextFormField(
                                               controller: _countryCodeCtrl,
                                               onChanged: (value) {
                                                 _countryCodeNotifier.value = value;
                                               },
                                               keyboardType: TextInputType.phone,
                                               textInputAction: TextInputAction.next,
                                               autofillHints: const [
                                                 AutofillHints.telephoneNumberCountryCode,
                                               ],
                                               style: const TextStyle(
                                                 fontSize: 14,
                                                 fontWeight: FontWeight.bold,
                                               ),
                                               decoration: InputDecoration(
                                                 prefixIcon: Padding(
                                                   padding: const EdgeInsets.only(left: 12.0, right: 8.0),
                                                   child: Row(
                                                     mainAxisSize: MainAxisSize.min,
                                                     mainAxisAlignment: MainAxisAlignment.center,
                                                     children: [
                                                       Text(
                                                         _getFlagEmoji(countryCode),
                                                         style: const TextStyle(fontSize: 16),
                                                       ),
                                                     ],
                                                   ),
                                                 ),
                                                 prefixIconConstraints: const BoxConstraints(
                                                   minWidth: 0,
                                                   minHeight: 0,
                                                 ),
                                                 contentPadding: const EdgeInsets.symmetric(
                                                   vertical: 12,
                                                   horizontal: 8,
                                                 ),
                                                 border: OutlineInputBorder(
                                                   borderRadius: BorderRadius.circular(8),
                                                   borderSide: BorderSide(color: Colors.grey.shade300),
                                                 ),
                                                 enabledBorder: OutlineInputBorder(
                                                     borderRadius: BorderRadius.circular(8),
                                                     borderSide: BorderSide(color: Colors.grey.shade300)),
                                                 focusedBorder: OutlineInputBorder(
                                                   borderRadius: BorderRadius.circular(8),
                                                   borderSide: const BorderSide(
                                                     color: Color(0xfff50083),
                                                     width: 1.5,
                                                   ),
                                                 ),
                                               ),
                                             );
                                           },
                                         ),
                                       ),
                                       const SizedBox(width: 12),
                                       Expanded(
                                         child: _buildTextField(
                                           controller: _phoneCtrl,
                                           hint: 'Phone Number',
                                           icon: Icons.phone_android_outlined,
                                           keyboardType: TextInputType.phone,
                                           textInputAction: TextInputAction.next,
                                           autofillHints: const [
                                             AutofillHints.telephoneNumber,
                                             AutofillHints.telephoneNumberNational,
                                           ],
                                           validator: (value) => value!.isEmpty ? 'Phone required' : null,
                                         ),
                                       ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  _buildTextField(
                                    controller: _emailCtrl,
                                    hint: 'Email',
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    validator: (value) => !value!.contains('@') ? 'Invalid email' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  
                                  _buildPasswordInput(),
                                  const SizedBox(height: 10),
                                  _buildPasswordStrengthBar(),
                                  const SizedBox(height: 16),
                                  
                                  _buildConfirmPasswordInput(),
                                  const SizedBox(height: 20),
                                  
                                  _buildPasswordRequirementsCard(),
                                  const SizedBox(height: 20),
                                  
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _agreePrivacy,
                                    builder: (context, agreePrivacy, _) {
                                      return Row(
                                        children: [
                                          Checkbox(
                                            value: agreePrivacy,
                                            onChanged: (bool? value) {
                                              _agreePrivacy.value = value ?? false;
                                            },
                                            activeColor: const Color(0xfff50083),
                                          ),
                                          Expanded(
                                            child: RichText(
                                              text: TextSpan(
                                                style: TextStyle(color: Colors.grey[700], fontSize: 14),
                                                children: [
                                                  const TextSpan(text: 'I agree with '),
                                                  TextSpan(
                                                    text: 'privacy policy',
                                                    style: const TextStyle(
                                                      color: Color(0xFFF50083),
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                    recognizer: TapGestureRecognizer()
                                                      ..onTap = () {
                                                        context.push('/privacy');
                                                      },
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 24),
                                  
                                  ValueListenableBuilder<bool>(
                                    valueListenable: _agreePrivacy,
                                    builder: (context, agreePrivacy, _) {
                                      return BlocBuilder<AuthBloc, AuthState>(
                                        builder: (context, state) {
                                          bool isLoading = state is AuthLoading;
                                          return ElevatedButton(
                                            onPressed: (isLoading || !agreePrivacy) ? null : () => _submit(context),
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
                                                : const Text('Register', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  
                                  Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('You already have an account?', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                                        const SizedBox(width: 4),
                                        GestureDetector(
                                          onTap: () {
                                            context.go('/login');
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
                      ),
                    ],
                  ),
                ),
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

  Widget _buildPasswordInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: _isPasswordObscured,
        builder: (context, isObscured, _) {
          return ValueListenableBuilder<bool>(
            valueListenable: _hasLettersAndOthers,
            builder: (context, hasLettersAndOthers, _) {
              return TextFormField(
                controller: _passwordCtrl,
                obscureText: isObscured,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password is required';
                  }
                  if (value.length < 8) {
                    return 'Minimum password have to be 8 characters';
                  }
                  if (!hasLettersAndOthers) {
                    return 'Include letters, numbers or special characters';
                  }
                  return null;
                },
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xfff50083),
                    size: 20,
                  ),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _isPasswordObscured.value = !_isPasswordObscured.value;
                    },
                    icon: Icon(
                      isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xffF50083),
                      size: 20,
                    ),
                  ),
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
                    borderSide: const BorderSide(color: Color(0xfff50083), width: 1.5),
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
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPasswordStrengthBar() {
    return ValueListenableBuilder<bool>(
      valueListenable: _hasMinLength,
      builder: (context, hasMinLength, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _passwordStrength,
          builder: (context, strength, _) {
            return ValueListenableBuilder<String>(
              valueListenable: _passwordStrengthText,
              builder: (context, strengthText, _) {
                return ValueListenableBuilder<Color>(
                  valueListenable: _passwordStrengthColor,
                  builder: (context, strengthColor, _) {
                    if (_passwordCtrl.text.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                hasMinLength ? Icons.check_circle : Icons.check_circle_outline,
                                color: hasMinLength ? Colors.green : Colors.grey,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Minimum password have to be 8 characters',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: hasMinLength ? Colors.black87 : Colors.grey[600],
                                    fontWeight: hasMinLength
                                        ? FontWeight.w500
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Text(
                                strengthText,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: strengthColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: List.generate(5, (index) {
                              final isFilled = index < strength;
                              return Expanded(
                                child: Container(
                                  margin: EdgeInsets.only(right: index < 4 ? 6.0 : 0.0),
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: isFilled
                                        ? const Color(0xfff50083)
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(2.5),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildConfirmPasswordInput() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: _isConfirmPasswordObscured,
        builder: (context, isObscured, _) {
          return ValueListenableBuilder<bool>(
            valueListenable: _passwordsMatch,
            builder: (context, passwordsMatch, _) {
              return TextFormField(
                controller: _confirmPasswordCtrl,
                obscureText: isObscured,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirm Password is required';
                  }
                  if (value != _passwordCtrl.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xfff50083),
                    size: 20,
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (passwordsMatch)
                        const Icon(Icons.check_circle, color: Colors.green, size: 18),
                      IconButton(
                        onPressed: () {
                          _isConfirmPasswordObscured.value = !_isConfirmPasswordObscured.value;
                        },
                        icon: Icon(
                          isObscured
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: const Color(0xffF50083),
                          size: 20,
                        ),
                      ),
                    ],
                  ),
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
                    borderSide: const BorderSide(color: Color(0xfff50083), width: 1.5),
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
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPasswordRequirementsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xfffef4f8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xfffcd3e5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xfff50083), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your password must:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<bool>(
                  valueListenable: _hasMinLength,
                  builder: (context, hasMinLength, _) {
                    return _buildRequirementRow(
                      text: 'At least 8 characters',
                      isMet: hasMinLength,
                    );
                  },
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: _hasLettersAndOthers,
                  builder: (context, hasLettersAndOthers, _) {
                    return _buildRequirementRow(
                      text: 'Include letters, numbers or special characters',
                      isMet: hasLettersAndOthers,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementRow({required String text, required bool isMet}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.check,
          color: isMet ? Colors.green : const Color(0xfff50083),
          size: 16,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isMet ? Colors.green[700] : Colors.grey[800],
              fontWeight: isMet ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction? textInputAction,
    Iterable<String>? autofillHints,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        onChanged: onChanged,
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        validator: validator,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          labelText: hint,
          labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
          prefixIcon: Icon(icon, color: const Color(0xfff50083), size: 20),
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
            borderSide: const BorderSide(color: Color(0xfff50083), width: 1.5),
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
    );
  }
}
