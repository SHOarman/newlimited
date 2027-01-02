import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

String _makeJwt({required int expSeconds}) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'}))).replaceAll('=', '');
  final payload = base64Url.encode(utf8.encode(jsonEncode({'uid': 'u1', 'exp': expSeconds}))).replaceAll('=', '');
  return '$header.$payload.sig';
}

class _FakeRefreshApiClient extends ApiClient {
  int refreshCalls = 0;
  Future<Map<String, dynamic>> Function(String refreshToken) onRefresh;

  _FakeRefreshApiClient({required this.onRefresh}) : super('https://example.test/api');

  @override
  Future<Map<String, dynamic>> refreshAccessToken(String refreshToken) async {
    refreshCalls++;
    return onRefresh(refreshToken);
  }
}

void main() {
  group('isJwtExpired', () {
    test('detects expired and soon-to-expire JWTs accurately', () {
      final now = DateTime.utc(2027, 1, 2, 12, 0, 0);
      final expired = _makeJwt(expSeconds: now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000);
      final nearExpiry = _makeJwt(expSeconds: now.add(const Duration(seconds: 30)).millisecondsSinceEpoch ~/ 1000);
      final valid = _makeJwt(expSeconds: now.add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000);

      expect(isJwtExpired(expired, now: now), isTrue);
      expect(isJwtExpired(nearExpiry, now: now), isTrue);
      expect(isJwtExpired(valid, now: now), isFalse);
      expect(isJwtExpired('opaque-non-jwt-token', now: now), isFalse);
    });
  });

  group('ApiClient token refresh resilience', () {
    test('coalesces 7 concurrent expired startup requests into a SINGLE refresh call', () async {
      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final oldToken = _makeJwt(expSeconds: nowSec - 3600);
      final newToken = _makeJwt(expSeconds: nowSec + 86400);

      String? storedAccess = oldToken;
      String? storedRefresh = 'refresh_v1';
      int logoutCalls = 0;

      final client = _FakeRefreshApiClient(
        onRefresh: (rt) async {
          expect(rt, equals('refresh_v1'));
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return {
            'data': {
              'token': {
                'access_token': newToken,
                'refresh_token': 'refresh_v2',
              },
            },
          };
        },
      );
      client.getCurrentAccessToken = () => storedAccess;
      client.getRefreshToken = () async => storedRefresh;
      client.onTokenRefreshed = (a, r) async {
        if (a.isEmpty) {
          logoutCalls++;
          storedAccess = null;
          storedRefresh = null;
        } else {
          storedAccess = a;
          if (r != null && r.isNotEmpty) storedRefresh = r;
        }
      };

      final responses = await Future.wait(
        List.generate(
          7,
          (_) => client.executeWithRetryForTest((token) async {
            if (token == newToken) {
              return http.Response('{"ok":true}', 200);
            }
            return http.Response('{"error":"token is expired"}', 401);
          }, oldToken),
        ),
      );

      expect(client.refreshCalls, equals(1));
      expect(logoutCalls, equals(0));
      expect(storedAccess, equals(newToken));
      expect(storedRefresh, equals('refresh_v2'));
      expect(responses.every((r) => r.statusCode == 200), isTrue);
    });

    test('staggered late 401 reuses already-refreshed token without calling /refresh-token a second time', () async {
      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final oldToken = _makeJwt(expSeconds: nowSec + 3600); // looked valid locally, rejected by server
      final newToken = _makeJwt(expSeconds: nowSec + 86400);

      String? storedAccess = oldToken;
      String? storedRefresh = 'refresh_v1';

      final client = _FakeRefreshApiClient(
        onRefresh: (rt) async {
          if (rt != 'refresh_v1') {
            throw ApiException(message: 'Token already rotated', statusCode: 401);
          }
          return {
            'data': {
              'token': {
                'access_token': newToken,
                'refresh_token': 'refresh_v2',
              },
            },
          };
        },
      );
      client.getCurrentAccessToken = () => storedAccess;
      client.getRefreshToken = () async => storedRefresh;
      client.onTokenRefreshed = (a, r) async {
        storedAccess = a.isEmpty ? null : a;
        if (r != null && r.isNotEmpty) storedRefresh = r;
      };

      // Request A hits 401 and completes refresh FIRST
      final resA = await client.executeWithRetryForTest((token) async {
        return token == newToken
            ? http.Response('{"ok":true}', 200)
            : http.Response('{"error":"token is expired"}', 401);
      }, oldToken);

      // Request B was already in flight with oldToken and receives its 401 AFTER A finished
      final resB = await client.executeWithRetryForTest((token) async {
        return token == newToken
            ? http.Response('{"ok":true}', 200)
            : http.Response('{"error":"token is expired"}', 401);
      }, oldToken);

      expect(resA.statusCode, equals(200));
      expect(resB.statusCode, equals(200));
      expect(client.refreshCalls, equals(1));
      expect(storedAccess, equals(newToken));
    });

    test('does NOT log out user on transient network or 503 error during refresh', () async {
      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final oldToken = _makeJwt(expSeconds: nowSec - 60);

      String? storedAccess = oldToken;
      int logoutCalls = 0;

      final client = _FakeRefreshApiClient(
        onRefresh: (_) async => throw const SocketException('No internet'),
      );
      client.getCurrentAccessToken = () => storedAccess;
      client.getRefreshToken = () async => 'refresh_v1';
      client.onTokenRefreshed = (a, r) async {
        if (a.isEmpty) logoutCalls++;
      };

      final res1 = await client.executeWithRetryForTest(
        (_) async => http.Response('{"error":"token is expired"}', 401),
        oldToken,
      );
      expect(res1.statusCode, equals(401));
      expect(logoutCalls, equals(0));
      expect(storedAccess, equals(oldToken));

      // Also verify HTTP 503 (e.g. Cloud Run cold start hiccup) does NOT wipe session
      client.onRefresh = (_) async =>
          throw ApiException(message: 'Service Unavailable', statusCode: 503);
      await client.refreshSessionIfExpired(oldToken);
      expect(logoutCalls, equals(0));
    });

    test('clears session ONLY when backend explicitly rejects refresh token with 401', () async {
      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      final oldToken = _makeJwt(expSeconds: nowSec - 60);

      int logoutCalls = 0;
      final client = _FakeRefreshApiClient(
        onRefresh: (_) async => throw ApiException(
          message: 'Invalid or expired refresh token. Please login again.',
          statusCode: 401,
        ),
      );
      client.getCurrentAccessToken = () => oldToken;
      client.getRefreshToken = () async => 'expired_refresh';
      client.onTokenRefreshed = (a, r) async {
        if (a.isEmpty) logoutCalls++;
      };

      final result = await client.refreshSessionIfExpired(oldToken);
      expect(result, isNull);
      expect(logoutCalls, equals(1));
    });
  });
}
