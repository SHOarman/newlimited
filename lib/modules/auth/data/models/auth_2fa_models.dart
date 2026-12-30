import 'package:limlit_new/core/network/api_client.dart';

class AuthConfig {
  /// Public Google OAuth Web Client ID (safe for client apps; never put client_secret in Flutter).
  static const String googleWebClientId =
      '581100985663-kiip46f6h114cqvb620qv5ucsngbueuu.apps.googleusercontent.com';

  /// Registered production callback URI for Web Google OAuth redirect flow.
  static const String googleProdRedirectUri =
      'https://lms.limlat.com/auth/google/callback';

  static const String appleNotAuthorizedMessage =
      "You're not authorized to login with Apple at this time.";
}

class TwoFactorChallenge {
  final String challengeToken;
  final String email;
  final String maskedEmail;
  final int expiresIn;
  final String provider;
  final String message;

  const TwoFactorChallenge({
    required this.challengeToken,
    required this.email,
    required this.maskedEmail,
    this.expiresIn = 600,
    this.provider = 'EMAIL',
    this.message = '',
  });

  bool get isValid => challengeToken.isNotEmpty && email.isNotEmpty;

  String get displayEmail => maskedEmail.isNotEmpty ? maskedEmail : email;

  TwoFactorChallenge copyWith({
    String? challengeToken,
    String? email,
    String? maskedEmail,
    int? expiresIn,
    String? provider,
    String? message,
  }) {
    return TwoFactorChallenge(
      challengeToken: challengeToken ?? this.challengeToken,
      email: email ?? this.email,
      maskedEmail: maskedEmail ?? this.maskedEmail,
      expiresIn: expiresIn ?? this.expiresIn,
      provider: provider ?? this.provider,
      message: message ?? this.message,
    );
  }

  static bool isTwoFactorResponse(Map<String, dynamic> response) {
    if (response['requires_2fa'] == true) return true;
    final data = response['data'];
    if (data is Map && data['requires_2fa'] == true) return true;
    return false;
  }

  factory TwoFactorChallenge.fromResponse(Map<String, dynamic> response) {
    final data = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    String clean(dynamic v) {
      if (v == null) return '';
      final s = v.toString().trim();
      return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
    }

    int parseInt(dynamic v, int fallback) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v.trim()) ?? fallback;
      return fallback;
    }

    final email = clean(data['email'] ?? response['email']);
    final masked = clean(data['masked_email'] ?? response['masked_email']);

    return TwoFactorChallenge(
      challengeToken: clean(
        data['challenge_token'] ?? response['challenge_token'],
      ),
      email: email,
      maskedEmail: masked.isNotEmpty ? masked : email,
      expiresIn: parseInt(
        data['expires_in'] ?? response['expires_in'],
        600,
      ),
      provider: clean(data['provider'] ?? response['provider']).isNotEmpty
          ? clean(data['provider'] ?? response['provider'])
          : 'EMAIL',
      message: clean(response['message'] ?? data['message']),
    );
  }
}

class LoginResult {
  final bool requires2fa;
  final TwoFactorChallenge? challenge;

  const LoginResult.completed()
      : requires2fa = false,
        challenge = null;

  const LoginResult.requiresTwoFactor(TwoFactorChallenge this.challenge)
      : requires2fa = true;
}

class TwoFactorResendResult {
  final String challengeToken;
  final String message;
  final int retryAfterSeconds;

  const TwoFactorResendResult({
    required this.challengeToken,
    this.message = '',
    this.retryAfterSeconds = 30,
  });
}

class TwoFactorOtpException extends ApiException {
  final int? attemptsRemaining;
  final int? retryAfterSeconds;

  TwoFactorOtpException({
    required super.message,
    required super.statusCode,
    this.attemptsRemaining,
    this.retryAfterSeconds,
  });

  bool get isTooManyAttempts => statusCode == 429;
}
