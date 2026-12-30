import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';

void main() {
  group('TwoFactorChallenge & AuthConfig', () {
    test('detects and parses requires_2fa response for Email & Google login', () {
      final response = <String, dynamic>{
        'status': 200,
        'message':
            'Verification code sent to your email. Please enter the 6-digit code to complete login.',
        'requires_2fa': true,
        'data': {
          'requires_2fa': true,
          'challenge_token': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
          'email': 'user@gmail.com',
          'masked_email': 'us***@gmail.com',
          'expires_in': 600,
          'provider': 'GOOGLE',
        },
      };

      expect(TwoFactorChallenge.isTwoFactorResponse(response), isTrue);
      final challenge = TwoFactorChallenge.fromResponse(response);
      expect(challenge.isValid, isTrue);
      expect(challenge.challengeToken, 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee');
      expect(challenge.email, 'user@gmail.com');
      expect(challenge.maskedEmail, 'us***@gmail.com');
      expect(challenge.displayEmail, 'us***@gmail.com');
      expect(challenge.expiresIn, 600);
      expect(challenge.provider, 'GOOGLE');
    });

    test('returns false when response is direct token login without 2FA', () {
      final directResponse = <String, dynamic>{
        'status': 200,
        'message': 'Login successful',
        'data': {
          'token': {'access_token': 'abc', 'refresh_token': 'def'},
          'user': {'id': 'u1', 'username': 'alice'},
        },
      };

      expect(TwoFactorChallenge.isTwoFactorResponse(directResponse), isFalse);
    });

    test('keeps exact Apple message and public Google client_id only', () {
      expect(
        AuthConfig.appleNotAuthorizedMessage,
        "You're not authorized to login with Apple at this time.",
      );
      expect(
        AuthConfig.googleWebClientId,
        '581100985663-kiip46f6h114cqvb620qv5ucsngbueuu.apps.googleusercontent.com',
      );
    });
  });
}
