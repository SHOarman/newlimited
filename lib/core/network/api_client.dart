import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as pkg_http;
import 'package:http_parser/http_parser.dart';
import 'package:limlit_new/core/config/env.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/moderation/block/data/model/blocked_user.dart';
import 'package:limlit_new/modules/social/posts/create/data/models/create_post_request.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/mydetails_model.dart';
import 'package:limlit_new/modules/social/connections/follower/data/model/follower.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_request.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friend_suggestion.dart';
import 'package:limlit_new/modules/social/connections/friend/data/model/friends.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_photo_item.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_post_response.dart';
import 'package:limlit_new/modules/auth/data/models/auth_2fa_models.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/notifications/data/models/notification_model.dart';
import 'package:limlit_new/modules/social/search/data/models/search_models.dart';
import 'package:limlit_new/modules/social/sound/data/model/sound_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

typedef Response = pkg_http.Response;
typedef MultipartRequest = pkg_http.MultipartRequest;
typedef MultipartFile = pkg_http.MultipartFile;
typedef StreamedResponse = pkg_http.StreamedResponse;

class FeedPageResult {
  final List<PostModel> posts;
  final String nextCursor;
  final bool hasNextPage;
  final int totalCount;

  const FeedPageResult({
    required this.posts,
    this.nextCursor = '',
    this.hasNextPage = false,
    this.totalCount = 0,
  });
}

FeedPageResult _parseFeedPageIsolate(String responseBody) {
  final decoded = jsonDecode(responseBody);
  if (decoded is Map) {
    final rawList = decoded['data'];
    final List<PostModel> posts = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map((postJson) => PostModel.fromJson(postJson))
            .toList()
        : const [];

    final paging = decoded['paging'] is Map ? decoded['paging'] as Map : null;
    final String nextCursor = (decoded['next_cursor'] ?? paging?['next_cursor'] ?? '').toString();
    final dynamic rawHasNext = decoded['has_next_page'] ?? paging?['has_next_page'];
    final bool hasNextPage = rawHasNext is bool
        ? rawHasNext
        : nextCursor.isNotEmpty;
    final int totalCount = (decoded['total_count'] is num)
        ? (decoded['total_count'] as num).toInt()
        : posts.length;

    return FeedPageResult(
      posts: posts,
      nextCursor: nextCursor,
      hasNextPage: hasNextPage && nextCursor.isNotEmpty,
      totalCount: totalCount,
    );
  }
  return const FeedPageResult(posts: []);
}

List<PostModel> _parseUserPostsIsolate(Map<String, String> params) {
  final responseBody = params['body'] ?? '';
  final userId = params['userId'] ?? '';
  final decoded = jsonDecode(responseBody);
  if (decoded is Map && decoded['data'] is List) {
    return (decoded['data'] as List)
        .whereType<Map<String, dynamic>>()
        .map((postJson) => PostModel.fromJson(postJson))
        .where((p) => userId.isEmpty || p.user?.id == userId || p.userId == userId)
        .toList();
  }
  return const [];
}

typedef AccountSuspendedHandler = Future<void> Function({
  required String reason,
  String? suspendedUntil,
  required bool isLoginAttempt,
});

class ApiClient {
  final String baseUrl;
  static const String refreshTokenEndpoint = "/auth/user/refresh-token";

  String? Function()? getCurrentAccessToken;
  Future<String?> Function()? getRefreshToken;
  Future<void> Function(String accessToken, String? refreshToken)?
      onTokenRefreshed;
  AccountSuspendedHandler? onAccountSuspended;
  Future<String?>? _ongoingRefresh;
  bool _handlingSuspension = false;

  late final AuthenticatedHttpClient http = AuthenticatedHttpClient(this);

  ApiClient([this.baseUrl = Env.apiBaseUrl]);

  ({bool isSuspended, String reason, String? suspendedUntil})
      _parseSuspendedResponse(pkg_http.Response response) {
    if (response.statusCode != 403 || response.body.trim().isEmpty) {
      return (isSuspended: false, reason: '', suspendedUntil: null);
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        return (isSuspended: false, reason: '', suspendedUntil: null);
      }
      final dataMap = decoded['data'] is Map ? decoded['data'] as Map : null;
      final suspendedFlag =
          decoded['suspended'] == true || dataMap?['suspended'] == true;
      if (!suspendedFlag) {
        return (isSuspended: false, reason: '', suspendedUntil: null);
      }
      final reason = (decoded['suspended_reason'] ??
              dataMap?['suspended_reason'] ??
              decoded['reason'] ??
              dataMap?['reason'] ??
              decoded['message'] ??
              dataMap?['message'] ??
              '')
          .toString()
          .trim();
      final untilRaw = (decoded['suspended_until'] ??
              dataMap?['suspended_until'] ??
              decoded['suspend_until'] ??
              dataMap?['suspend_until'])
          ?.toString()
          .trim();
      return (
        isSuspended: true,
        reason: reason,
        suspendedUntil: (untilRaw != null &&
                untilRaw.isNotEmpty &&
                !untilRaw.startsWith('0001-01-01'))
            ? untilRaw
            : null,
      );
    } catch (_) {
      return (isSuspended: false, reason: '', suspendedUntil: null);
    }
  }

  String _formatSuspendedMessage(String reason) {
    final clean = reason.trim();
    if (clean.isEmpty) return 'Account suspended';
    if (clean.toLowerCase().startsWith('account suspended')) return clean;
    return 'Account suspended: $clean';
  }

  Future<void> _notifyIfSuspended(
    pkg_http.Response response, {
    Uri? requestUrl,
  }) async {
    final info = _parseSuspendedResponse(response);
    if (!info.isSuspended) return;

    final path = requestUrl?.path.toLowerCase() ?? '';
    final isLoginAttempt = path.endsWith('/auth/user/login');

    if (isLoginAttempt) {
      if (onAccountSuspended != null) {
        await onAccountSuspended!(
          reason: info.reason,
          suspendedUntil: info.suspendedUntil,
          isLoginAttempt: true,
        );
      }
      return;
    }

    if (_handlingSuspension) return;
    _handlingSuspension = true;
    try {
      if (onAccountSuspended != null) {
        await onAccountSuspended!(
          reason: info.reason,
          suspendedUntil: info.suspendedUntil,
          isLoginAttempt: false,
        );
      }
    } finally {
      Future.delayed(const Duration(seconds: 3), () {
        _handlingSuspension = false;
      });
    }
  }

  bool _isTokenExpired(pkg_http.Response response) {
    if (response.statusCode == 401) {
      return true;
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final errMsg = (decoded['error'] ?? decoded['message'] ?? '')
            .toString()
            .toLowerCase();
        if (errMsg.contains('token is expired') ||
            errMsg.contains('token expired') ||
            errMsg.contains('expired token') ||
            errMsg.contains('jwt expired')) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  String? _latestValidAccessTokenIfRefreshed(String staleToken) {
    final latest = getCurrentAccessToken?.call();
    if (latest != null &&
        latest.isNotEmpty &&
        latest != staleToken &&
        !isJwtExpired(latest)) {
      return latest;
    }
    return null;
  }

  /// Proactively refreshes the stored session when [currentToken] is already
  /// expired (e.g., on app startup after 24h) before firing parallel API calls.
  Future<String?> refreshSessionIfExpired(String currentToken) async {
    if (currentToken.isEmpty) return null;
    final alreadyFresh = _latestValidAccessTokenIfRefreshed(currentToken);
    if (alreadyFresh != null) return alreadyFresh;
    if (!isJwtExpired(currentToken)) return currentToken;
    return _refreshTokenSingleFlight(expiredToken: currentToken);
  }

  Future<String?> _refreshTokenSingleFlight({required String expiredToken}) {
    // 1. If another request already refreshed this token milliseconds ago,
    //    reuse the fresh token immediately instead of calling /refresh-token again.
    final alreadyFresh = _latestValidAccessTokenIfRefreshed(expiredToken);
    if (alreadyFresh != null) {
      return Future.value(alreadyFresh);
    }

    // 2. Coalesce concurrent 401s onto a single in-flight refresh call.
    if (_ongoingRefresh != null) {
      return _ongoingRefresh!;
    }
    final future = _performTokenRefresh(expiredToken: expiredToken);
    _ongoingRefresh = future;
    future.whenComplete(() {
      if (identical(_ongoingRefresh, future)) {
        _ongoingRefresh = null;
      }
    });
    return future;
  }

  Future<String?> _performTokenRefresh({required String expiredToken}) async {
    final alreadyFresh = _latestValidAccessTokenIfRefreshed(expiredToken);
    if (alreadyFresh != null) {
      return alreadyFresh;
    }

    print("⚠️ Token is expired. Attempting automated token refresh...");
    final rToken = getRefreshToken != null ? await getRefreshToken!() : null;
    if (rToken == null || rToken.isEmpty) {
      print("❌ No refresh token found. Clearing session.");
      if (onTokenRefreshed != null) {
        await onTokenRefreshed!("", "");
      }
      return null;
    }

    try {
      final refreshResponse = await refreshAccessToken(rToken);
      String? newAccessToken;
      String? newRefreshToken;

      final data = refreshResponse['data'];
      if (data is Map) {
        if (data['token'] is Map) {
          newAccessToken =
              (data['token']['access_token'] ?? data['token']['accessToken'])
                  ?.toString();
          newRefreshToken =
              (data['token']['refresh_token'] ?? data['token']['refreshToken'])
                  ?.toString();
        }
        newAccessToken ??=
            (data['access_token'] ?? data['accessToken'])?.toString();
        newRefreshToken ??=
            (data['refresh_token'] ?? data['refreshToken'])?.toString();
      }

      if ((newAccessToken == null || newAccessToken.isEmpty) &&
          refreshResponse['token'] is Map) {
        newAccessToken = (refreshResponse['token']['access_token'] ??
                refreshResponse['token']['accessToken'])
            ?.toString();
        newRefreshToken ??= (refreshResponse['token']['refresh_token'] ??
                refreshResponse['token']['refreshToken'])
            ?.toString();
      }

      if (newAccessToken == null || newAccessToken.isEmpty) {
        newAccessToken = (refreshResponse['access_token'] ??
                refreshResponse['accessToken'])
            ?.toString();
      }
      if (newRefreshToken == null || newRefreshToken.isEmpty) {
        newRefreshToken = (refreshResponse['refresh_token'] ??
                refreshResponse['refreshToken'])
            ?.toString();
      }

      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        print("✅ Token refresh succeeded.");
        if (onTokenRefreshed != null) {
          await onTokenRefreshed!(newAccessToken, newRefreshToken);
        }
        return newAccessToken;
      } else {
        print("❌ Refreshed token payload was invalid. Keeping session intact.");
        return null;
      }
    } on AccountSuspendedException {
      // Already handled by _notifyIfSuspended inside refreshAccessToken.
      return null;
    } on ApiException catch (e) {
      print("❌ Refresh token API error (${e.statusCode}): ${e.message}");
      // Only force logout when the server explicitly rejects the refresh token
      // (400/401/403). Never wipe local tokens on 5xx / Cloud Run cold starts.
      final isAuthRejected =
          e.statusCode == 400 || e.statusCode == 401 || e.statusCode == 403;
      if (isAuthRejected && onTokenRefreshed != null) {
        await onTokenRefreshed!("", "");
      }
      return null;
    } catch (e) {
      // Transient network / timeout / socket error — keep user logged in!
      print("⚠️ Transient error while refreshing token (keeping session): $e");
      return null;
    }
  }

  @visibleForTesting
  Future<pkg_http.Response> executeWithRetryForTest(
    Future<pkg_http.Response> Function(String token) requestBuilder,
    String initialToken,
  ) =>
      _executeWithRetry(requestBuilder, initialToken);

  Future<pkg_http.Response> _executeWithRetry(
    Future<pkg_http.Response> Function(String token) requestBuilder,
    String initialToken,
  ) async {
    String activeToken = initialToken;
    final alreadyFresh = _latestValidAccessTokenIfRefreshed(initialToken);
    if (alreadyFresh != null) {
      activeToken = alreadyFresh;
    } else if (isJwtExpired(initialToken)) {
      final refreshed =
          await _refreshTokenSingleFlight(expiredToken: initialToken);
      if (refreshed != null && refreshed.isNotEmpty) {
        activeToken = refreshed;
      }
    }

    var response = await requestBuilder(activeToken);

    if (_isTokenExpired(response)) {
      final newAccessToken =
          await _refreshTokenSingleFlight(expiredToken: activeToken);
      if (newAccessToken != null &&
          newAccessToken.isNotEmpty &&
          newAccessToken != activeToken) {
        print("🔄 Retrying original request with new token...");
        response = await requestBuilder(newAccessToken);
      }
    }

    await _notifyIfSuspended(response, requestUrl: response.request?.url);
    return response;
  }

  Future<Map<String, dynamic>> refreshAccessToken(String refreshToken) async {
    final uri = Uri.parse(baseUrl + refreshTokenEndpoint);
    print("🚀 ApiClient POST Refresh Token: $uri");
    final response = await pkg_http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({"refresh_token": refreshToken}),
    ).timeout(const Duration(seconds: 25));

    print("📥 Refresh token status: ${response.statusCode}");
    await _notifyIfSuspended(response, requestUrl: uri);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      print("❌ Refresh token failed with status code: ${response.statusCode}");
      print("❌ Response body: ${response.body}");
      final suspendedInfo = _parseSuspendedResponse(response);
      if (suspendedInfo.isSuspended) {
        throw AccountSuspendedException(
          reason: suspendedInfo.reason,
          suspendedUntil: suspendedInfo.suspendedUntil,
          message: _formatSuspendedMessage(suspendedInfo.reason),
          statusCode: response.statusCode,
        );
      }
      Map<String, dynamic> error = {};
      try {
        error = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: error['message'] ?? 'Failed to refresh token',
        statusCode: response.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/login");

    final isEmail = identifier.contains('@');
    final body = {
      if (isEmail) "email": identifier else "username": identifier,
      "password": password,
    };

    final response = await http.post(uri, body: body);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final suspendedInfo = _parseSuspendedResponse(response);
      if (suspendedInfo.isSuspended) {
        throw AccountSuspendedException(
          reason: suspendedInfo.reason,
          suspendedUntil: suspendedInfo.suspendedUntil,
          message: _formatSuspendedMessage(suspendedInfo.reason),
          statusCode: response.statusCode,
        );
      }
      Map<String, dynamic> error = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) error = decoded;
      } catch (_) {}
      throw ApiException(
        message: error['message']?.toString() ?? 'Login failed',
        statusCode: response.statusCode,
      );
    }
  }

  /// `GET /api/auth/google/login?mode=json` -> returns `data.auth_url`
  Future<String> getGoogleAuthUrl() async {
    final uri = Uri.parse("$baseUrl/auth/google/login").replace(
      queryParameters: const {'mode': 'json'},
    );
    final response = await http.get(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body['data'];
      final url = (data is Map ? (data['auth_url'] ?? data['url']) : null) ??
          body['auth_url'] ??
          body['url'] ??
          '';
      return url.toString().trim();
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to initialize Google login',
      statusCode: response.statusCode,
    );
  }

  /// `POST /api/auth/google` (accepts `id_token`, `code` + `redirect_uri`, or `access_token`)
  Future<Map<String, dynamic>> loginWithGoogle({
    String? idToken,
    String? code,
    String? accessToken,
    String? redirectUri,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/google");
    final payload = <String, dynamic>{
      if (idToken != null && idToken.trim().isNotEmpty)
        'id_token': idToken.trim(),
      if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
      if (accessToken != null && accessToken.trim().isNotEmpty)
        'access_token': accessToken.trim(),
      if (redirectUri != null && redirectUri.trim().isNotEmpty)
        'redirect_uri': redirectUri.trim(),
    };

    final response = await http.post(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return const <String, dynamic>{};
    }

    final suspendedInfo = _parseSuspendedResponse(response);
    if (suspendedInfo.isSuspended) {
      throw AccountSuspendedException(
        reason: suspendedInfo.reason,
        suspendedUntil: suspendedInfo.suspendedUntil,
        message: _formatSuspendedMessage(suspendedInfo.reason),
        statusCode: response.statusCode,
      );
    }

    Map<String, dynamic> error = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) error = decoded;
    } catch (_) {}
    throw ApiException(
      message: error['message']?.toString() ??
          error['error']?.toString() ??
          'Google login failed',
      statusCode: response.statusCode,
    );
  }

  /// `POST /api/auth/user/login/verify-otp`
  Future<Map<String, dynamic>> verifyLoginOtp({
    required String challengeToken,
    required String email,
    required String otp,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/login/verify-otp");
    final payload = {
      'challenge_token': challengeToken.trim(),
      'email': email.trim(),
      'otp': otp.trim(),
    };

    final response = await http.post(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final suspendedInfo = _parseSuspendedResponse(response);
    if (suspendedInfo.isSuspended) {
      throw AccountSuspendedException(
        reason: suspendedInfo.reason,
        suspendedUntil: suspendedInfo.suspendedUntil,
        message: _formatSuspendedMessage(suspendedInfo.reason),
        statusCode: response.statusCode,
      );
    }

    final data = body['data'] is Map ? body['data'] as Map : null;
    final attemptsRemaining = _parseOptionalInt(
      body['attempts_remaining'] ?? data?['attempts_remaining'],
    );
    final retryAfter = _parseOptionalInt(
      body['retry_after_seconds'] ?? data?['retry_after_seconds'],
    );
    final msg = (body['message'] ?? body['error'] ?? 'Invalid verification code')
        .toString()
        .trim();

    throw TwoFactorOtpException(
      message: msg.isNotEmpty ? msg : 'Invalid verification code',
      statusCode: response.statusCode,
      attemptsRemaining: attemptsRemaining,
      retryAfterSeconds: retryAfter,
    );
  }

  /// `POST /api/auth/user/login/resend-otp`
  Future<TwoFactorResendResult> resendLoginOtp({
    required String challengeToken,
    required String email,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/login/resend-otp");
    final payload = {
      'challenge_token': challengeToken.trim(),
      'email': email.trim(),
    };

    final response = await http.post(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    final data = body['data'] is Map ? body['data'] as Map : null;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final newToken = (data?['challenge_token'] ??
              body['challenge_token'] ??
              challengeToken)
          .toString()
          .trim();
      final retryAfter = _parseOptionalInt(
            data?['retry_after_seconds'] ?? body['retry_after_seconds'],
          ) ??
          30;
      return TwoFactorResendResult(
        challengeToken: newToken,
        message: body['message']?.toString() ?? 'Verification code resent.',
        retryAfterSeconds: retryAfter > 0 ? retryAfter : 30,
      );
    }

    final retryAfter = _parseOptionalInt(
      body['retry_after_seconds'] ?? data?['retry_after_seconds'],
    );
    final msg = (body['message'] ?? body['error'] ?? 'Could not resend OTP')
        .toString()
        .trim();

    throw TwoFactorOtpException(
      message: msg.isNotEmpty ? msg : 'Could not resend OTP',
      statusCode: response.statusCode,
      retryAfterSeconds: retryAfter,
    );
  }

  Future<Map<String, dynamic>> registerUser({
    required String username,
    required String email,
    required String password,
    required String fullName,
    required String confirmPassword,
    required String phone,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/register");
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "full_name": fullName,
        "email": email,
        "username": username,
        "phone": phone,
        "password": password,
        "confirm_password": confirmPassword,
      }),
    );

    final body = jsonDecode(response.body);
    print("Registration raw response: $body");

    if (response.statusCode == 200 || response.statusCode == 201) {
      print("Registration successful: $body");
      return body;
    } else {
      print("Registration fail: $body");
      throw ApiException(
        message: body['message'] ?? 'Registration failed',
        statusCode: response.statusCode,
      );
    }
  }

  /// Secure Logout — POST /api/auth/user/logout
  Future<void> logout({
    required String accessToken,
    String? refreshToken,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/logout");
    try {
      final Map<String, dynamic> bodyMap = {};
      if (refreshToken != null && refreshToken.isNotEmpty) {
        bodyMap['refresh_token'] = refreshToken;
      }

      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: bodyMap.isNotEmpty ? jsonEncode(bodyMap) : null,
      );
      print("🚪 Logout API response (${response.statusCode}): ${response.body}");
    } catch (e) {
      print("⚠️ Logout API call failed (continuing local logout): $e");
    }
  }

  // ===============================================Registration OTP verify=====================================
  Future<int> verifyEmail({
    required String email,
    required String verificationCode,
    String? registrationToken,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/verify-forgot-password");

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (registrationToken != null && registrationToken.isNotEmpty)
        'Authorization': 'Bearer $registrationToken',
    };

    final response = await () async {
      final bodyData = jsonEncode({
        "email": email,
        "verification_code": verificationCode,
      });
      print('â•”â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•—');
      print('â•‘       ðŸ“¨ SENDING VERIFY OTP          â•‘');
      print('â• â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•£');
      print('â•‘ URL    : $uri');
      final safeHeaders = Map<String, String>.from(headers);
      safeHeaders.updateAll((key, value) => key.toLowerCase() == 'authorization' ? 'Bearer [REDACTED]' : value);
      print("Headers: $safeHeaders");
      print('â•‘ Body   : $bodyData');
      print('â•šâ•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•');
      return http.post(uri, headers: headers, body: bodyData);
    }();

    print('Verify OTP response status: ${response.statusCode}');
    print('Verify OTP response body: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.statusCode;
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        throw ApiException(
          message: 'Verification failed: ${response.body}',
          statusCode: response.statusCode,
        );
      }
      throw ApiException(
        message: body['message'] ?? 'Email verification failed',
        statusCode: response.statusCode,
      );
    }
  }

  // Resend Registration OTP
  Future<int> resendRegistrationOtp({required String email}) async {
    final uri = Uri.parse("$baseUrl/auth/user/resend-otp");
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"email": email}),
    );

    print('Resend OTP status: ${response.statusCode}');
    print('Resend OTP body: ${response.body}');

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.statusCode;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Resend OTP failed',
        statusCode: response.statusCode,
      );
    }
  }

  Future<int> forgotPassword({required String email}) async {
    final uri = Uri.parse('$baseUrl/auth/user/forgot-password');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({"email": email.trim()}),
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    // SUCCESS (200-299)
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.statusCode;
    }
    if (response.statusCode == 404) {
      final msg = body['message']?.toString().trim() ?? '';
      throw ApiException(
        message: msg.isNotEmpty ? msg : 'User with this email does not exist',
        statusCode: 404,
      );
    }
    throw ApiException(
      message: body['message']?.toString().trim().isNotEmpty == true
          ? body['message'].toString().trim()
          : (body['error']?.toString().trim().isNotEmpty == true
              ? body['error'].toString().trim()
              : 'Forgot password request failed'),
      statusCode: response.statusCode,
    );
  }

  Future<int> resetPassword({
    required String email,
    required String verificationCode,
    required String password,
    required String confirmPassword,
  }) async {
    final bodyData = jsonEncode({
      "email": email.trim(),
      "verification_code": verificationCode.trim(),
      "new_password": password,
      "confirm_password": confirmPassword,
    });

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    // Step 3: Call /auth/user/reset-forgot-password first (no current_password required)
    var uri = Uri.parse("$baseUrl/auth/user/reset-forgot-password");
    var response = await http.post(uri, headers: headers, body: bodyData);

    print(
      'Reset password (/reset-forgot-password) status: ${response.statusCode}',
    );
    print('Reset password (/reset-forgot-password) body: ${response.body}');

    if (response.statusCode == 404) {
      // Fallback to /auth/user/reset-password with the same OTP payload
      uri = Uri.parse("$baseUrl/auth/user/reset-password");
      response = await http.post(uri, headers: headers, body: bodyData);
      print('Reset password (/reset-password) status: ${response.statusCode}');
      print('Reset password (/reset-password) body: ${response.body}');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.statusCode;
    } else {
      Map<String, dynamic> body = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {}
      final msg = body['message']?.toString().trim() ??
          body['error']?.toString().trim() ??
          '';
      throw ApiException(
        message: msg.isNotEmpty ? msg : 'Reset password failed',
        statusCode: response.statusCode,
      );
    }
  }

  // Endpoint: /user/verification | Method: GET
  Future<Map<String, dynamic>> getProfileVerificationStatus(
    String accessToken,
  ) async {
    final uri = Uri.parse("$baseUrl/user/verification");

    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );

    debugPrint('[Profile Verification API] GET $uri -> ${response.statusCode}');
    debugPrint('[Profile Verification API] Body: ${response.body}');

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) decoded = parsed;
      } catch (_) {}
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    if (response.statusCode == 404) {
      return {
        "data": {"status": "not_submitted"},
      };
    }

    throw ApiException(
      message: decoded['message']?.toString() ??
          'Failed to check verification status',
      statusCode: response.statusCode,
    );
  }

  Future<int> submitProfileVerification({
    required String documentType,
    String documentFrontBase64 = '',
    String documentBackBase64 = '',
    String selfieBase64 = '',
    required String accessToken,
    File? documentFrontFile,
    File? documentBackFile,
    File? selfieFile,
  }) async {
    final uri = Uri.parse("$baseUrl/user/verification");
    final jpegType = MediaType('image', 'jpeg');

    final response = await _executeWithRetry((t) async {
      final request = pkg_http.MultipartRequest("POST", uri);
      request.headers.addAll({
        "Authorization": "Bearer $t",
        "Accept": "application/json",
      });

      request.fields["document_type"] = documentType;

      if (documentFrontFile != null) {
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "document_front",
            documentFrontFile.path,
            contentType: jpegType,
          ),
        );
      } else if (documentFrontBase64.isNotEmpty) {
        final tempDir = Directory.systemTemp;
        final file = File('${tempDir.path}/temp_front.jpg');
        await file.writeAsBytes(base64Decode(documentFrontBase64));
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "document_front",
            file.path,
            contentType: jpegType,
          ),
        );
      }

      if (documentBackFile != null) {
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "document_back",
            documentBackFile.path,
            contentType: jpegType,
          ),
        );
      } else if (documentBackBase64.isNotEmpty) {
        final tempDir = Directory.systemTemp;
        final file = File('${tempDir.path}/temp_back.jpg');
        await file.writeAsBytes(base64Decode(documentBackBase64));
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "document_back",
            file.path,
            contentType: jpegType,
          ),
        );
      }

      if (selfieFile != null) {
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "selfie_url",
            selfieFile.path,
            contentType: jpegType,
          ),
        );
      } else if (selfieBase64.isNotEmpty) {
        final tempDir = Directory.systemTemp;
        final file = File('${tempDir.path}/temp_selfie.jpg');
        await file.writeAsBytes(base64Decode(selfieBase64));
        request.files.add(
          await pkg_http.MultipartFile.fromPath(
            "selfie_url",
            file.path,
            contentType: jpegType,
          ),
        );
      }

      debugPrint('[Profile Verification API] POST $uri');
      debugPrint('[Profile Verification API] Content-Type: multipart/form-data');
      debugPrint('[Profile Verification API] Fields: ${request.fields}');
      debugPrint(
        '[Profile Verification API] Files: ${request.files.map((f) => '${f.field}: ${f.filename} (${f.length} bytes)').join(', ')}',
      );
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      return pkg_http.Response.fromStream(streamedResponse);
    }, accessToken);

    debugPrint('[Profile Verification API] Response status: ${response.statusCode}');
    debugPrint('[Profile Verification API] Response body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.statusCode;
    } else {
      Map<String, dynamic> body = {};
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) body = parsed;
      } catch (_) {}
      final serverMsg = body['message']?.toString() ?? body['error']?.toString();
      if (response.statusCode == 409) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Already pending or verified',
          statusCode: 409,
        );
      }
      throw ApiException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Profile verification submission failed',
        statusCode: response.statusCode,
      );
    }
  }

  // this is for feed (tabbed + Reels + Seen/Unseen cursor pagination)

  Future<FeedPageResult> getFeedPage(
    String accessToken, {
    String tab = 'all',
    String? type,
    String? cursor,
    int limit = 15,
  }) async {
    final Map<String, String> queryParams = {
      'tab': tab.isNotEmpty ? tab : 'all',
      'limit': limit.toString(),
    };
    if (type != null && type.isNotEmpty) {
      queryParams['type'] = type;
    }
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }

    final uri = Uri.parse("$baseUrl/feed").replace(queryParameters: queryParams);

    print('\n🚀 [API REQUEST] GET FEED: $uri');

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      FeedPageResult result = const FeedPageResult(posts: []);
      try {
        result = await compute(_parseFeedPageIsolate, response.body);
      } catch (e) {
        print('Error parsing feed page in isolate: $e');
      }
      print(
        '📥 [API RESPONSE] GET FEED (tab=$tab, type=${type ?? 'all'}): '
        'status=${response.statusCode}, parsed=${result.posts.length}, '
        'hasNext=${result.hasNextPage}, nextCursor=${result.nextCursor.isNotEmpty}',
      );
      return result;
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch feed',
        statusCode: response.statusCode,
      );
    }
  }

  Future<List<PostModel>?> getFeed(
    String accessToken, {
    int page = 1,
    int limit = 15,
    String? tab,
    String? type,
    String? cursor,
  }) async {
    final res = await getFeedPage(
      accessToken,
      tab: tab ?? 'all',
      type: type,
      cursor: cursor,
      limit: limit,
    );
    return res.posts;
  }

  Future<List<Friend>?> getFriendList(String accessToken) async {
    const int pageLimit = 50;
    const int maxPages = 20;
    final List<Friend> friends = [];
    int page = 1;

    while (page <= maxPages) {
      final uri = Uri.parse("$baseUrl/user/friends?page=$page&limit=$pageLimit");

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (friends.isNotEmpty) return friends;
        Map<String, dynamic> body = {};
        try {
          body = jsonDecode(response.body);
        } catch (_) {}
        throw ApiException(
          message: body['message'] ?? 'Failed to fetch friend list',
          statusCode: response.statusCode,
        );
      }

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) break;
        final rawList = decoded['data'];
        if (rawList is! List || rawList.isEmpty) break;

        final pageItems = rawList
            .whereType<Map<String, dynamic>>()
            .map(Friend.fromJson)
            .toList();
        friends.addAll(pageItems);

        final totalPages = decoded['total_pages'] is int
            ? decoded['total_pages'] as int
            : int.tryParse(decoded['total_pages']?.toString() ?? '');
        if (totalPages != null && page >= totalPages) break;
        if (pageItems.length < pageLimit) break;
        page++;
      } catch (e) {
        debugPrint("Failed to parse friend list: $e");
        break;
      }
    }

    return friends;
  }

  Future<List<Friend>> getUserFriends(
    String accessToken,
    String userId, {
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    final trimmedSearch = search?.trim() ?? '';
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
    };
    final uri = Uri.parse("$baseUrl/user/$userId/friends")
        .replace(queryParameters: queryParams);

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode == 403) {
      throw ApiException(
        message: body['message']?.toString() ?? 'Profile is locked',
        statusCode: 403,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        message: body['message']?.toString() ?? 'Failed to fetch user friends',
        statusCode: response.statusCode,
      );
    }

    final rawList = body['data'];
    if (rawList is! List) return [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Friend.fromJson)
        .toList();
  }

  // this is for friend
  Future<List<FriendRequest>?> getFriendsReqRe(String accessToken) async {
    final uri = Uri.parse("$baseUrl/user/friend-requests/received");

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    List<FriendRequest> requests = [];
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
        if ((body['status'] == null || body['status'] == 200) &&
            body['data'] is List) {
          requests = (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((requestJson) => FriendRequest.fromJson(requestJson))
              .toList();
        }
      }
    } catch (e) {
      debugPrint("Failed to parse friend requests response: $e");
    }
    print(" Friend requests response: $body");

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return requests;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch friend requests',
        statusCode: response.statusCode,
      );
    }
  }

  Future<List<FriendRequest>> getFriendsReqSent(String accessToken) async {
    final uri = Uri.parse("$baseUrl/user/friend-requests/sent");

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    List<FriendRequest> requests = [];
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
        if ((body['status'] == null || body['status'] == 200) &&
            body['data'] is List) {
          requests = (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map(FriendRequest.fromJson)
              .toList();
        }
      }
    } catch (e) {
      debugPrint("Failed to parse sent friend requests response: $e");
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return requests;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch sent friend requests',
        statusCode: response.statusCode,
      );
    }
  }

  // this if for friend suggestion
  Future<List<FriendSuggestion>?> getFriendSuggestion(
    String accessToken,
  ) async {
    final uri = Uri.parse("$baseUrl/user/friend-suggestions");

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    List<FriendSuggestion> suggestions = [];
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
        if ((body['status'] == null || body['status'] == 200) &&
            body['data'] is List) {
          suggestions = (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map(
                (suggestionJson) => FriendSuggestion.fromJson(suggestionJson),
              )
              .toList();
        }
      }
    } catch (e) {
      debugPrint("Failed to parse friend suggestions response: $e");
    }
    print(" Friend suggestions response: $body");

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return suggestions;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch friend suggestions',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> sendFriendRequest(String accessToken, String friendId) async {
    final uri = Uri.parse("$baseUrl/user/friend-requests");
    print("ðŸš€ Outgoing Friend Request API Call -> POST: $uri");
    print("Payload: {\"friend_id\": \"$friendId\"}");

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"friend_id": friendId}),
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Friend Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else if (response.statusCode == 409) {
      throw ApiException(
        message: (body['message']?.toString().trim().isNotEmpty == true)
            ? body['message'].toString()
            : 'Request already sent',
        statusCode: 409,
      );
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to send friend request',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> sendCancleFriendRequest(
    String accessToken,
    String friendId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/friend-requests/$friendId");
    print("ðŸš€ Outgoing Cancel Friend Request API Call -> DELETE: $uri");

    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Cancel Friend Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to cancel friend request',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> sendFriendRequestAccept(
    String accessToken,
    String requestId,
    String friendId,
    String privacyLevel,
  ) async {
    final targetId = requestId.trim().isNotEmpty ? requestId.trim() : friendId;
    final uri = Uri.parse("$baseUrl/user/friend-requests/$targetId/accept");
    final payload = {
      "friend_id": friendId,
      "status": "ACCEPTED",
      "privacy_level": privacyLevel,
    };
    print("ðŸš€ Outgoing Accept Friend Request API Call -> PUT: $uri");
    print("Payload: $payload");

    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Accept Friend Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      print("Failed to accept friend request: ${response.statusCode} - $body");
      throw ApiException(
        message: body['message'] ?? 'Failed to accept friend request',
        statusCode: response.statusCode,
      );
    }
  }

  // now i am going to reject which going to delete the friend request
  Future<bool> sendFriendRequestReject(
    String accessToken,
    String requestId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/friend-requests/$requestId");
    print("ðŸš€ Outgoing Reject Friend Request API Call -> DELETE: $uri");

    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Reject Friend Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to reject friend request',
        statusCode: response.statusCode,
      );
    }
  }

  MediaType _getMediaType(
    String filename,
    String defaultType,
    String defaultSubtype,
  ) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'mp4':
        return MediaType('video', 'mp4');
      case 'mov':
        return MediaType('video', 'quicktime');
      case 'avi':
        return MediaType('video', 'x-msvideo');
      case 'mkv':
        return MediaType('video', 'x-matroska');
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'heic':
        return MediaType('image', 'heic');
      case 'heif':
        return MediaType('image', 'heif');
      case 'gif':
        return MediaType('image', 'gif');
      case 'txt':
        return MediaType('text', 'plain');
      default:
        return MediaType(defaultType, defaultSubtype);
    }
  }

  Future<pkg_http.Response> createPost(
    CreatePostRequest request,
    String token,
  ) async {
    var uri = Uri.parse("$baseUrl/post/create");

    final bool hasFiles = request.video != null ||
        request.thumbnail != null ||
        (request.images != null && request.images!.isNotEmpty);

    return _executeWithRetry((t) async {
      // Text-only & poll posts -> application/json (no dummy file)
      if (!hasFiles) {
        final Map<String, dynamic> jsonBody = {
          "caption": request.content.isNotEmpty ? request.content : request.title,
          "hashtags": request.hashtags,
          "audience": request.audience,
        };
        if (request.poll != null && request.poll!.isNotEmpty) {
          jsonBody["poll"] = jsonDecode(request.poll!);
        }
        if (request.productId != null) {
          jsonBody["product_id"] = request.productId;
        }
        if (request.visibilityIds != null && request.visibilityIds!.isNotEmpty) {
          jsonBody["visibility_ids"] = request.visibilityIds;
          jsonBody["group_id"] = request.visibilityIds!.first;
        }

        print("Create post (JSON) body: ${jsonEncode(jsonBody)}");
        final response = await pkg_http.post(
          uri,
          headers: {
            "Authorization": "Bearer $t",
            "Content-Type": "application/json",
            "Accept": "application/json",
          },
          body: jsonEncode(jsonBody),
        );
        print("Create post response status: ${response.statusCode}");
        print("Create post response body: ${response.body}");
        return response;
      }

      // Image / video posts -> multipart/form-data (same as Swagger):
      // caption, hashtags, and every file under the "media" key
      var multipartRequest = pkg_http.MultipartRequest("POST", uri);
      multipartRequest.headers.addAll({"Authorization": "Bearer $t"});

      /// text fields
      multipartRequest.fields["caption"] =
          request.content.isNotEmpty ? request.content : request.title;
      multipartRequest.fields["hashtags"] = jsonEncode(request.hashtags);
      multipartRequest.fields["audience"] = request.audience;

      if (request.poll != null && request.poll!.isNotEmpty) {
        multipartRequest.fields["poll"] = request.poll!;
      }
      if (request.productOverlays != null) {
        multipartRequest.fields["product_overlays"] = request.productOverlays!;
      }
      if (request.productId != null) {
        multipartRequest.fields["product_id"] = request.productId!;
      }
      if (request.visibilityIds != null) {
        multipartRequest.fields["visibility_ids"] =
            jsonEncode(request.visibilityIds);
        if (request.visibilityIds!.isNotEmpty) {
          multipartRequest.fields["group_id"] = request.visibilityIds!.first;
        }
      }
      if (request.album != null) {
        multipartRequest.fields["album"] = request.album!;
      }

      Future<void> addMediaFile(XFile file, String type, String subtype) async {
        final contentType = _getMediaType(file.name, type, subtype);
        if (kIsWeb) {
          final bytes = await file.readAsBytes();
          multipartRequest.files.add(
            pkg_http.MultipartFile.fromBytes(
              "media",
              bytes,
              filename: file.name,
              contentType: contentType,
            ),
          );
        } else {
          multipartRequest.files.add(
            await pkg_http.MultipartFile.fromPath(
              "media",
              file.path,
              filename: file.name,
              contentType: contentType,
            ),
          );
        }
      }

      /// images (each one once, no duplicates)
      final List<XFile> imageList = [];
      if (request.images != null && request.images!.isNotEmpty) {
        imageList.addAll(request.images!);
      } else if (request.thumbnail != null && request.video == null) {
        imageList.add(request.thumbnail!);
      }
      for (final image in imageList) {
        await addMediaFile(image, 'image', 'jpeg');
      }

      /// video
      if (request.video != null) {
        await addMediaFile(request.video!, 'video', 'mp4');
      }

      print(
        "Create post (form-data) fields: ${multipartRequest.fields}, "
        "media files: ${multipartRequest.files.map((f) => f.filename).toList()}",
      );

      /// send request
      final streamedResponse = await multipartRequest.send();
      final response = await pkg_http.Response.fromStream(streamedResponse);

      print("Create post response status: ${response.statusCode}");
      print("Create post response body: ${response.body}");

      return response;
    }, token);
  }

  Future<dynamic> sendFollowRequest(String accessToken, String userId) async {
    final uri = Uri.parse("$baseUrl/user/follow");
    print("ðŸš€ Outgoing Follow Request API Call -> POST: $uri");
    print("Payload: {\"to_user_id\": \"$userId\"}");

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"to_user_id": userId}),
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Follow Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to send follow request',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> sendUnfollowRequest(String accessToken, String userId) async {
    final uri = Uri.parse("$baseUrl/user/unfollow/$userId");
    print("ðŸš€ Outgoing Unfollow Request API Call -> PUT: $uri");

    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}
    print(
      "ðŸ“¥ Incoming Unfollow Request Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to send unfollow request',
        statusCode: response.statusCode,
      );
    }
  }

  int? _parseOptionalInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  Future<FollowerListResult> _fetchFollowListResult(
    String accessToken,
    String endpointPath,
    String label, {
    String? search,
  }) async {
    const int pageLimit = 50;
    const int maxPages = 20;
    final List<Follower> realResults = [];
    int filteredSystemCount = 0;
    int? backendOtherCount;
    int? backendTotalCount;
    final trimmedSearch = search?.trim() ?? '';
    int page = 1;

    while (page <= maxPages) {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': pageLimit.toString(),
        if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
      };
      final uri = Uri.parse("$baseUrl$endpointPath")
          .replace(queryParameters: queryParams);
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String errMsg = response.body;
        bool isProfileLocked = false;
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map) {
            if (parsed['message'] != null &&
                parsed['message'].toString().trim().isNotEmpty) {
              errMsg = parsed['message'].toString().trim();
            }
            isProfileLocked = parsed['is_profile_locked'] == true ||
                (response.statusCode == 403 &&
                    errMsg.toLowerCase().contains('locked'));
          }
        } catch (_) {}
        if (response.statusCode == 403 &&
            errMsg.toLowerCase().contains('locked')) {
          isProfileLocked = true;
        }
        throw ApiException(
          message: errMsg,
          statusCode: response.statusCode,
          isProfileLocked: isProfileLocked,
        );
      }

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          break;
        }

        final pageOtherCount = _parseOptionalInt(
          decoded['other_followers_count'] ??
              decoded['manual_followers_count'] ??
              decoded['fake_followers_count'] ??
              decoded['system_followers_count'],
        );
        if (pageOtherCount != null &&
            (backendOtherCount == null || pageOtherCount > backendOtherCount)) {
          backendOtherCount = pageOtherCount;
        }

        final pageTotalCount = _parseOptionalInt(decoded['total_count']);
        if (pageTotalCount != null &&
            (backendTotalCount == null || pageTotalCount > backendTotalCount)) {
          backendTotalCount = pageTotalCount;
        }

        final rawList = decoded['data'];
        if (rawList is! List || rawList.isEmpty) {
          break;
        }
        final pageItems = rawList
            .whereType<Map>()
            .map((item) => Follower.fromJson(Map<String, dynamic>.from(item)))
            .toList();

        for (final item in pageItems) {
          if (item.isSystemUser) {
            filteredSystemCount++;
          } else {
            realResults.add(item);
          }
        }

        final totalPages = _parseOptionalInt(decoded['total_pages']);
        if (totalPages != null && page >= totalPages) {
          break;
        }
        if (pageItems.length < pageLimit) {
          break;
        }
        page++;
      } catch (e) {
        print("Error parsing $label: $e");
        throw ApiException(
          message: "Failed to parse $label response",
          statusCode: response.statusCode,
        );
      }
    }

    final int effectiveOtherCount = trimmedSearch.isNotEmpty
        ? 0
        : (backendOtherCount != null
            ? (backendOtherCount > filteredSystemCount
                ? backendOtherCount
                : filteredSystemCount)
            : filteredSystemCount);

    final int effectiveTotalCount =
        backendTotalCount ?? (realResults.length + effectiveOtherCount);

    return FollowerListResult(
      users: realResults,
      otherCount: effectiveOtherCount < 0 ? 0 : effectiveOtherCount,
      totalCount: effectiveTotalCount < 0 ? 0 : effectiveTotalCount,
    );
  }

  Future<FollowerListResult> getFollowersWithSummary(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    return _fetchFollowListResult(
      accessToken,
      "/user/$userId/followers",
      "followers",
      search: search,
    );
  }

  Future<List<Follower>> getFollowers(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    final result = await getFollowersWithSummary(
      accessToken,
      userId,
      search: search,
    );
    return result.users;
  }

  // this is for getting the following list of the user and it will be used in the profile page to show the following list of the user and also in the friend suggestion page to show the mutual friends of the user
  Future<List<Follower>> getFollowings(
    String accessToken,
    String userId, {
    String? search,
  }) async {
    final result = await _fetchFollowListResult(
      accessToken,
      "/user/$userId/following",
      "following",
      search: search,
    );
    return result.users;
  }

  Future<ProfileModel?> getProfileData(String accessToken) async {
    final uri = Uri.parse("$baseUrl/auth/user/get-profile");
    print("the access token: $accessToken");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    ProfileModel? body;
    print("the profiel resposne: ${response.body}");
    try {
      final decoded = jsonDecode(response.body);
      body = ProfileModel.fromJson(decoded['data']);
    } catch (e) {
      print("the error of profile: $e");
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      print("the role: ${body?.fullName}");
      return body;
    } else {
      throw ApiException(
        message: response.body,
        statusCode: response.statusCode,
      );
    }
  }

  Future<ProfileModel?> getProfileDataById(
    String accessToken,
    String userId,
  ) async {
    final uri = Uri.parse("$baseUrl/auth/user/get-profile-by-id/$userId");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    ProfileModel? body;
    try {
      final decoded = jsonDecode(response.body);
      body = ProfileModel.fromJson(decoded['data']);
    } catch (e) {
      debugPrint('[Admin profile lookup] user_id=$userId parse failed: $e');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      debugPrint('[Admin profile lookup] GET /auth/user/get-profile-by-id/$userId -> ${response.statusCode}; found=${body != null}');
      return body;
    } else {
      throw ApiException(
        message: response.body,
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> getReviews({
    required String accessToken,
    required String entityId,
    int page = 1,
    int limit = 10,
    String? sort,
  }) async {
    // Construct query parameters
    final queryParams = <String>[];
    queryParams.add('page=$page');
    queryParams.add('limit=$limit');
    if (sort != null && sort.isNotEmpty) {
      queryParams.add('sort_by=$sort');
    }

    final queryStr = queryParams.join('&');
    final uri = Uri.parse("$baseUrl/reviews/$entityId?$queryStr");

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸš€ [API REQUEST] GET REVIEWS CALL INITIATED');
    print(
        '----------------------------------------------------------------------');
    print('URL        : $uri');
    print('Entity ID  : $entityId');
    print('Page       : $page');
    print('Limit      : $limit');
    print('Sort By    : $sort');
    print(
        '======================================================================');
    print('\n\n');

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸ“¥ [API RESPONSE] GET REVIEWS RESPONSE RECEIVED');
    print(
        '----------------------------------------------------------------------');
    print('Status Code: ${response.statusCode}');
    print('Body       : ${response.body}');
    print(
        '======================================================================');
    print('\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch reviews',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> submitReview({
    required String accessToken,
    required String entityId,
    required int rating,
    required String reviewText,
  }) async {
    final uri = Uri.parse("$baseUrl/reviews/create");
    final payload = {
      "entity_id": entityId,
      "rating": rating,
      "review_text": reviewText,
    };

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸš€ [API REQUEST] SUBMIT REVIEW CALL INITIATED');
    print(
        '----------------------------------------------------------------------');
    print('URL        : $uri');
    print('Payload    : ${jsonEncode(payload)}');
    print(
        '======================================================================');
    print('\n\n');

    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸ“¥ [API RESPONSE] SUBMIT REVIEW RESPONSE RECEIVED');
    print(
        '----------------------------------------------------------------------');
    print('Status Code: ${response.statusCode}');
    print('Body       : ${response.body}');
    print(
        '======================================================================');
    print('\n\n');

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to submit review',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> likeReview({
    required String accessToken,
    required String reviewId,
  }) async {
    final uri = Uri.parse("$baseUrl/reviews/$reviewId/like");

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸš€ [API REQUEST] LIKE REVIEW CALL INITIATED');
    print(
        '----------------------------------------------------------------------');
    print('URL        : $uri');
    print(
        '======================================================================');
    print('\n\n');

    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸ“¥ [API RESPONSE] LIKE REVIEW RESPONSE RECEIVED');
    print(
        '----------------------------------------------------------------------');
    print('Status Code: ${response.statusCode}');
    print('Body       : ${response.body}');
    print(
        '======================================================================');
    print('\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {}; // return empty if status is ok but body is empty
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to like review',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> deleteReview({
    required String accessToken,
    required String reviewId,
  }) async {
    final uri = Uri.parse("$baseUrl/reviews/$reviewId");

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸš€ [API REQUEST] DELETE REVIEW CALL INITIATED');
    print(
        '----------------------------------------------------------------------');
    print('URL        : $uri');
    print(
        '======================================================================');
    print('\n\n');

    final response = await http.delete(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸ“¥ [API RESPONSE] DELETE REVIEW RESPONSE RECEIVED');
    print(
        '----------------------------------------------------------------------');
    print('Status Code: ${response.statusCode}');
    print('Body       : ${response.body}');
    print(
        '======================================================================');
    print('\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to delete review',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> reportReview({
    required String accessToken,
    required String reviewId,
    required String reason,
  }) async {
    final uri = Uri.parse("$baseUrl/reviews/$reviewId/report");
    final payload = {'reason': reason};

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸš€ [API REQUEST] REPORT REVIEW CALL INITIATED');
    print(
        '----------------------------------------------------------------------');
    print('URL        : $uri');
    print('Payload    : ${jsonEncode(payload)}');
    print(
        '======================================================================');
    print('\n\n');

    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );

    print('\n\n');
    print(
        '======================================================================');
    print('ðŸ“¥ [API RESPONSE] REPORT REVIEW RESPONSE RECEIVED');
    print(
        '----------------------------------------------------------------------');
    print('Status Code: ${response.statusCode}');
    print('Body       : ${response.body}');
    print(
        '======================================================================');
    print('\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to report review',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> sharePost(
    String accessToken,
    String postId, {
    String caption = '',
    String visibility = 'public',
  }) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/share/internal");
    print('\n\nðŸš€ [API REQUEST] SHARE POST: $uri');

    final payload = {'visibility': visibility};
    if (caption.isNotEmpty) {
      payload['caption'] = caption;
    }

    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );

    print(
        'ðŸ“¥ [API RESPONSE] SHARE POST Status: ${response.statusCode}, Body: ${response.body}\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to share post',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> reportUser({
    required String accessToken,
    required String reportedProfileId,
    required String reason,
    required String description,
  }) async {
    final uri = Uri.parse("$baseUrl/user/report");
    print('\n\nðŸš€ [API REQUEST] REPORT USER: $uri');

    final request = MultipartRequest('POST', uri)
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      })
      ..fields['reported_profile_id'] = reportedProfileId
      ..fields['reason'] = reason
      ..fields['description'] = description;

    final streamedResponse = await request.send();
    final response = await Response.fromStream(streamedResponse);
    print(
        'ðŸ“¥ [API RESPONSE] Status: ${response.statusCode}, Body: ${response.body}\n\n');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to report user',
        statusCode: response.statusCode,
      );
    }
  }

  Future<dynamic> recordProfileView({
    required String accessToken,
    required String profileId,
    required bool isGuest,
  }) async {
    final uri = Uri.parse("$baseUrl/user/profiles/$profileId/views");
    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({"is_guest": isGuest}),
      );
      print("Record profile view response: ${response.body}");
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        throw ApiException(
          message: 'Failed to record profile view: ${response.body}',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      print("Error recording profile view: $e");
      rethrow;
    }
  }

  Future<dynamic> getProfileViews({
    required String accessToken,
    required String profileId,
  }) async {
    final uri = Uri.parse("$baseUrl/user/profiles/$profileId/views");
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        Map<String, dynamic> body = {};
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) body = parsed;
        } catch (_) {}
        final msg = body['message']?.toString();
        throw ApiException(
          message: response.statusCode == 404
              ? 'Profile not found'
              : ((msg != null && msg.isNotEmpty)
                  ? msg
                  : 'Failed to fetch profile views'),
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  // Endpoint: /user/profiles/:profileId/stats | Method: GET
  Future<dynamic> getProfileViewStats({
    required String accessToken,
    required String profileId,
  }) async {
    final uri = Uri.parse("$baseUrl/user/profiles/$profileId/stats");
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.body.isNotEmpty ? jsonDecode(response.body) : {};
      } else {
        Map<String, dynamic> body = {};
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) body = parsed;
        } catch (_) {}
        final msg = body['message']?.toString();
        if (response.statusCode == 404) {
          throw ApiException(
            message: (msg != null && msg.isNotEmpty)
                ? msg
                : 'Profile not found',
            statusCode: 404,
          );
        }
        throw ApiException(
          message: (msg != null && msg.isNotEmpty)
              ? msg
              : 'Failed to fetch profile stats',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> createStories({
    required String accessToken,
    required String filePath,
    List<String>? filePaths,
    required String textMetadata,
  }) async {
    final uri = Uri.parse("$baseUrl/stories/create");
    print("Creating story with access token 1: $accessToken");
    try {
      final response = await _executeWithRetry((t) async {
        print("Creating story with access token: $t");
        var request = pkg_http.MultipartRequest("POST", uri);

        // Headers
        request.headers.addAll({"Authorization": "Bearer $t"});

        final List<String> allPaths = (filePaths != null && filePaths.isNotEmpty)
            ? filePaths.where((p) => p.isNotEmpty).toList()
            : (filePath.isNotEmpty ? [filePath] : []);
        final bool isTextStory = allPaths.isEmpty;

        // Text fields
        request.fields["type"] = isTextStory ? "text" : "image";
        request.fields["visibility"] = "public";
        request.fields["allow_comments"] = "true";
        request.fields["allow_reactions"] = "true";

        if (isTextStory) {
          request.fields["media"] = textMetadata;
          request.fields["text_metadata"] = "";
        } else {
          request.fields["text_metadata"] = textMetadata;
          // Single or multi-file upload under "media"
          for (int i = 0; i < allPaths.length; i++) {
            final currentPath = allPaths[i];
            if (kIsWeb) {
              Uint8List bytes;
              if (currentPath.startsWith('blob:') ||
                  currentPath.startsWith('http://') ||
                  currentPath.startsWith('https://')) {
                final getResp = await pkg_http.get(Uri.parse(currentPath));
                bytes = getResp.bodyBytes;
              } else {
                bytes = await XFile(currentPath).readAsBytes();
              }
              request.files.add(
                pkg_http.MultipartFile.fromBytes(
                  "media",
                  bytes,
                  filename: "story_media_$i.jpg",
                ),
              );
            } else {
              request.files.add(
                await pkg_http.MultipartFile.fromPath("media", currentPath),
              );
            }
          }
        }

        // Send request
        final streamedResponse = await request.send();

        // Convert response
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      print(
        "Create story response status: ${response.statusCode} body: ${response.body}",
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception("Failed to create story: ${response.body}");
      }
    } catch (e) {
      throw Exception("Story upload error: $e");
    }
  }

  Future<List<UserStoryGroup>?> getStories(String accessToken) async {
    final uri = Uri.parse("$baseUrl/stories");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    List<UserStoryGroup>? body;
    try {
      final decoded = jsonDecode(response.body);
      body = (decoded['data'] as List)
          .map((e) => UserStoryGroup.fromJson(e))
          .toList();
    } catch (e) {
      print("Error parsing stories: $e");
    }
    print("the story resposne: ${response.body} and body: $body");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: response.body,
        statusCode: response.statusCode,
      );
    }
  }

  Future<List<StoryModel>> getStoriesById(
    String accessToken,
    String userId, {
    bool all = false,
  }) async {
    final uri = Uri.parse(
      "$baseUrl/stories/$userId${all ? "?all=true&archive=true&include_expired=true" : ""}",
    );
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    List<StoryModel> body = [];
    try {
      final decoded = jsonDecode(response.body);

      final dataList = decoded['data'] as List?;
      if (dataList != null && dataList.isNotEmpty) {
        if (dataList[0] is Map && (dataList[0] as Map).containsKey('stories')) {
          final List storiesJson = dataList[0]['stories'] ?? [];
          body = storiesJson
              .whereType<Map<String, dynamic>>()
              .map((e) => StoryModel.fromJson(e))
              .toList();
        } else {
          body = dataList
              .whereType<Map<String, dynamic>>()
              .map((e) => StoryModel.fromJson(e))
              .toList();
        }
      } else {
        body = [];
      }
    } catch (e) {
      print("Error parsing stories by id: $e");
    }

    print("the story by id : $body and response: ${body.length}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      print(
        "Failed to fetch stories by id: ${response.statusCode} - ${response.body}",
      );
      throw ApiException(
        message: response.body,
        statusCode: response.statusCode,
      );
    }
  }

  /// Fetch user stories â€” GET /stories/get-user-stories/:id
  Future<List<StoryModel>> getUserStoriesById(
    String accessToken,
    String userId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/get-user-stories/$userId");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      final dataList = decoded['data'] as List?;
      if (dataList == null || dataList.isEmpty) return [];
      return dataList
          .whereType<Map<String, dynamic>>()
          .where((e) =>
              e['id'] != null &&
              e['id'].toString().isNotEmpty &&
              e['id'].toString() != '00000000-0000-0000-0000-000000000000')
          .map((e) => StoryModel.fromJson(e))
          .toList();
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to fetch user stories',
        statusCode: response.statusCode,
      );
    }
  }

  /// Mark a story as viewed â€” POST /stories/{storyId}/view
  Future<dynamic> markStoryViewed(
    String accessToken,
    String storyId,
    String viewerId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storyId/view");
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      print(
        "ðŸ“– Mark story viewed [$storyId] by [$viewerId] â†’ ${response.statusCode}: ${response.body}",
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      }
      // Not throwing on failure â€” viewing is best-effort
    } catch (e) {
      print("âš ï¸ Failed to mark story viewed: $e");
    }
  }

  Future<List<dynamic>> getStoryViewers(
    String accessToken,
    String storyId, {
    int limit = 20,
    String? cursor,
  }) async {
    final queryParams = <String, String>{'limit': limit.toString()};
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }
    final uri = Uri.parse("$baseUrl/stories/$storyId/viewers")
        .replace(queryParameters: queryParams);
    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      print(
        "ðŸ“– Story viewers response: ${response.statusCode} -> ${response.body}",
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded;
        } else if (decoded is Map && decoded['data'] is List) {
          return decoded['data'];
        }
      }
      return [];
    } catch (e) {
      print("âš ï¸ Error fetching story viewers: $e");
      return [];
    }
  }

  // now going to call the edit profile api and then i will be using it in the edit profile bloc
  Future<dynamic> editProfile(
    String accessToken,
    String? fullName,
    String? username,
    String? bio,
    String? about,
    String? city,
    String? country,
    String? gender,
    String? relationshipStatus,
    bool? isProfileLocked,
    DateTime? dob,
    dynamic profilePicture,
    dynamic coverPhoto,
    String? email,
    String? phone, {
    String? familyMembers,
    List<Map<String, dynamic>>? workExperience,
    List<Map<String, dynamic>>? educationDetails,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/edit-profile");
    final String? dobStr = dob != null
        ? "${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}"
        : null;

    try {
      final bool hasFiles = profilePicture != null || coverPhoto != null;
      final response = await _executeWithRetry((t) async {
        if (!hasFiles) {
          final Map<String, dynamic> body = {};
          if (fullName != null) body["full_name"] = fullName;
          if (username != null) body["username"] = username;
          if (bio != null) body["bio"] = bio;
          if (about != null) body["about"] = about;
          if (city != null) body["city"] = city;
          if (country != null) body["country"] = country;
          if (gender != null) body["gender"] = gender;
          if (relationshipStatus != null) {
            body["relationship_status"] = relationshipStatus;
          }
          if (familyMembers != null) body["family_members"] = familyMembers;
          if (workExperience != null) body["work_experience"] = workExperience;
          if (educationDetails != null) {
            body["education_details"] = educationDetails;
          }
          if (isProfileLocked != null) {
            body["is_profile_locked"] = isProfileLocked;
          }
          if (dobStr != null) body["dob"] = dobStr;
          if (email != null) body["email"] = email;
          if (phone != null) body["phone"] = phone;

          print("Sending Edit Profile JSON request: $body");
          return pkg_http.put(
            uri,
            headers: {
              "Authorization": "Bearer $t",
              "Accept": "application/json",
              "Content-Type": "application/json",
            },
            body: jsonEncode(body),
          );
        }

        final request = pkg_http.MultipartRequest("PUT", uri);

        // Headers
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });

        // Fields
        if (fullName != null) request.fields["full_name"] = fullName;
        if (username != null) request.fields["username"] = username;
        if (bio != null) request.fields["bio"] = bio;
        if (about != null) request.fields["about"] = about;
        if (city != null) request.fields["city"] = city;
        if (country != null) request.fields["country"] = country;
        if (gender != null) request.fields["gender"] = gender;
        if (relationshipStatus != null) {
          request.fields["relationship_status"] = relationshipStatus;
        }
        if (familyMembers != null) {
          request.fields["family_members"] = familyMembers;
        }
        if (workExperience != null) {
          request.fields["work_experience"] = jsonEncode(workExperience);
        }
        if (educationDetails != null) {
          request.fields["education_details"] = jsonEncode(educationDetails);
        }
        if (isProfileLocked != null) {
          request.fields["is_profile_locked"] = isProfileLocked.toString();
        }
        if (dobStr != null) {
          request.fields["dob"] = dobStr;
        }

        if (email != null) request.fields["email"] = email;
        if (phone != null) request.fields["phone"] = phone;

        // Files
        if (profilePicture != null) {
          if (kIsWeb) {
            final String path = profilePicture is String
                ? profilePicture
                : (profilePicture as dynamic).path;
            final responseBytes = await pkg_http.readBytes(Uri.parse(path));
            request.files.add(
              pkg_http.MultipartFile.fromBytes(
                "profile_picture",
                responseBytes,
                filename: "${path.split('/').last}.jpg",
              ),
            );
          } else {
            final String path = profilePicture is File
                ? profilePicture.path
                : (profilePicture as dynamic).path;
            request.files.add(
              await pkg_http.MultipartFile.fromPath(
                "profile_picture",
                path,
              ),
            );
          }
        }
        if (coverPhoto != null) {
          if (kIsWeb) {
            final String path = coverPhoto is String
                ? coverPhoto
                : (coverPhoto as dynamic).path;
            final responseBytes = await pkg_http.readBytes(Uri.parse(path));
            request.files.add(
              pkg_http.MultipartFile.fromBytes(
                "cover_photo",
                responseBytes,
                filename: "${path.split('/').last}.jpg",
              ),
            );
          } else {
            final String path = coverPhoto is File
                ? coverPhoto.path
                : (coverPhoto as dynamic).path;
            request.files.add(
              await pkg_http.MultipartFile.fromPath(
                "cover_photo",
                path,
              ),
            );
          }
        }

        print(
          "Sending Edit Profile multipart request fields: ${request.fields}",
        );
        print(
          "Sending Edit Profile multipart request files: ${request.files.map((f) => '${f.field}: ${f.filename}')}",
        );

        final streamedResponse = await request.send();
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      print("Edit profile response status: ${response.statusCode}");
      print("Edit profile response body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw ApiException(
          message: error['message'] ?? 'Failed to update profile',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      print("Error during editProfile: $e");
      rethrow;
    }
  }

  Future<dynamic> createComment(
    String accessToken,
    String postId,
    String message,
  ) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/comments");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({"post_id": postId, "text": message}),
      );

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);
      print(" Create comment response: $body");
      return body;
    } catch (e) {
      print("Error creating comment: $e");
      return {};
    }
  }

  Future<dynamic> createStoriesComment(
    String accessToken,
    String storiesId,
    String message,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storiesId/comment");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({"text": message}),
      );
      print(" Create comment response: ${response.body} for id: $storiesId");

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);

      return body;
    } catch (e) {
      print("Error creating comment: $e for story id: $storiesId");
      return {};
    }
  }

  Future<dynamic> getStoriesComments(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$commentId/comments");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);
      print(" Get stories comments response: $body for comment id: $commentId");
      return body;
    } catch (e) {
      print("Error fetching stories comments: $e for comment id: $commentId");
      return {};
    }
  }

  /// Story Comment Reaction — POST /api/stories/comments/:commentId/react
  Future<Map<String, dynamic>> setStoryCommentReaction(
    String accessToken,
    String commentId, {
    String reaction = "love",
  }) async {
    final uri = Uri.parse("$baseUrl/stories/comments/$commentId/react");
    final response = await http.post(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"reaction": reaction.toLowerCase()}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isEmpty ? {} : jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  /// Remove Story Comment Reaction — DELETE /api/stories/comments/:commentId/react
  Future<Map<String, dynamic>> removeStoryCommentReaction(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/comments/$commentId/react");
    final response = await http.delete(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isEmpty ? {} : jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  /// List Story Comment Reactions — GET /api/stories/comments/:commentId/reactions
  Future<Map<String, dynamic>> getStoryCommentReactions(
    String accessToken,
    String commentId, {
    String? reactionType,
  }) async {
    final baseUri = Uri.parse("$baseUrl/stories/comments/$commentId/reactions");
    final uri = (reactionType != null && reactionType.isNotEmpty)
        ? baseUri.replace(queryParameters: {'reaction_type': reactionType.toLowerCase()})
        : baseUri;
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isEmpty ? {} : jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  /// Reply to Story Comment — POST /api/stories/comments/:commentId/reply
  Future<dynamic> sendStoryCommentReply(
    String accessToken,
    String commentId,
    String storyId,
    String message,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/comments/$commentId/reply");
    final response = await http.post(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "story_id": storyId,
        "parent_id": commentId,
        "text": message,
      }),
    );
    print("Send story comment reply (${response.statusCode}): ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.trim().isNotEmpty ? jsonDecode(response.body) : {};
    }
    throw Exception("Failed to reply to story comment (${response.statusCode}): ${response.body}");
  }

  /// Get Story Comment Replies — GET /api/stories/comments/:commentId/replies
  Future<dynamic> getStoryCommentReplies(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/comments/$commentId/replies");
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    print("Get story comment replies (${response.statusCode}): ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.trim().isNotEmpty ? jsonDecode(response.body) : {};
    }
    return {"data": []};
  }

  /// Delete Story Comment — DELETE /api/stories/:storyId/comments/:commentId
  Future<dynamic> deleteStoryComment(
    String accessToken,
    String storyId,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storyId/comments/$commentId");
    final response = await http.delete(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {}
    }

    print("Delete story comment response (${response.statusCode}): $body");

    if (response.statusCode == 403) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'You are not allowed to delete this comment',
      );
    }
    if (response.statusCode == 404) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'Comment not found',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'Failed to delete comment (${response.statusCode})',
      );
    }

    return body;
  }

  Future<dynamic> sendReplyToComment(
    String accessToken,
    String commentId,
    String postId,
    String message,
  ) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId/reply");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({"post_id": postId, "text": message}),
      );

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);
      print(
        " Send reply to comment response: $body for comment id: $commentId",
      );
      return body;
    } catch (e) {
      print("Error sending reply to comment: $e for comment id: $commentId");
      return {};
    }
  }

  Future<dynamic> sendReactionToStories(
    String accessToken,
    String storyId,
    String emoji,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storyId/reaction");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({"emoji": emoji}),
      );

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);
      print(" Send reaction to story response: $body for story id: $storyId");
      return body;
    } catch (e) {
      print("Error sending reaction to story: $e for story id: $storyId");
      return {};
    }
  }

  Future<dynamic> deleteReactionToStories(
    String accessToken,
    String reactionId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$reactionId/reactions");

    try {
      final response = await http.delete(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      Map<String, dynamic> body = {};
      body = jsonDecode(response.body);
      print(
        " Delete reaction to story response: $body for story id: $reactionId",
      );
      return body;
    } catch (e) {
      print("Error deleting reaction to story: $e for story id: $reactionId");
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> getStoryReactions(
    String accessToken,
    String storyId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storyId/reactions");
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final rawReactions = decoded['reactions'];
          if (rawReactions is List) {
            return rawReactions
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
        return [];
      } else {
        Map<String, dynamic> body = {};
        try {
          body = jsonDecode(response.body);
        } catch (_) {}
        throw ApiException(
          message: body['message'] ?? 'Failed to fetch story reactions',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> deleteComment(String accessToken, String commentId) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId");

    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {}
    }

    print("Delete comment response (${response.statusCode}): $body for comment id: $commentId");

    if (response.statusCode == 403) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'You are not allowed to delete this comment',
      );
    }
    if (response.statusCode == 404) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'Comment not found',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            body['error']?.toString() ??
            'Failed to delete comment (${response.statusCode})',
      );
    }

    return body;
  }

  // 1. Set or Update Reaction
  // Path: /posts/:postID/react
  // Method: POST
  Future<dynamic> setOrUpdateReaction({
    required String accessToken,
    required String postId,
    required String reaction,
  }) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/react");

    print("========== SET/UPDATE REACTION ==========");
    print("URL: $uri");
    print("POST ID: $postId");
    print("REACTION: $reaction");
    print("TOKEN: $accessToken");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          "reaction": reaction.toLowerCase(),
        }),
      );

      print("STATUS CODE: ${response.statusCode}");
      print("RAW RESPONSE: ${response.body}");

      dynamic body;
      try {
        body = response.body.trim().isNotEmpty ? jsonDecode(response.body) : {};
      } catch (_) {
        body = {};
      }

      print("DECODED RESPONSE: $body");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print("REACTION SET SUCCESS");
        return body;
      } else {
        print("REACTION SET FAILED");

        throw ApiException(
          message: (body is Map && body.containsKey('message'))
              ? body['message']
              : 'Failed to set reaction',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      print("SET REACTION EXCEPTION: $e");
      print("STACK TRACE: $stackTrace");

      rethrow;
    }
  }

  ////////////////////////////////////////////////////////////

  Future<dynamic> removeReaction(String accessToken, String postId) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/react");

    print("========== REMOVE REACTION ==========");
    print("URL: $uri");
    print("POST ID: $postId");
    print("TOKEN: $accessToken");

    try {
      final response = await http.delete(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print("STATUS CODE: ${response.statusCode}");
      print("RAW RESPONSE: ${response.body}");

      dynamic body;
      try {
        body = response.body.trim().isNotEmpty ? jsonDecode(response.body) : {};
      } catch (_) {
        body = {};
      }

      print("DECODED RESPONSE: $body");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print("REACTION REMOVED SUCCESS");
        return body;
      } else {
        print("REACTION REMOVE FAILED");

        throw ApiException(
          message: (body is Map && body.containsKey('message'))
              ? body['message']
              : 'Failed to remove reaction',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      print("REMOVE REACTION EXCEPTION: $e");
      print("STACK TRACE: $stackTrace");

      rethrow;
    }
  }

  ////////////////////////////////////////////////////////////

  Future<dynamic> getPostReactions(String accessToken, String postId) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/reactions");

    print("========== GET POST REACTIONS ==========");
    print("URL: $uri");
    print("POST ID: $postId");
    print("TOKEN: $accessToken");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print("STATUS CODE: ${response.statusCode}");
      print("RAW RESPONSE: ${response.body}");

      final body = jsonDecode(response.body);

      print("DECODED RESPONSE: $body");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print("GET REACTIONS SUCCESS");
        return body;
      } else {
        print("GET REACTIONS FAILED");

        throw ApiException(
          message: body['message'] ?? 'Failed to fetch reactions',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      print("GET REACTIONS EXCEPTION: $e");
      print("STACK TRACE: $stackTrace");

      rethrow;
    }
  }

  ////////////////////////////////////////////////////////////

  Future<dynamic> getComments(String accessToken, String postId) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/comments");

    print("========== GET COMMENTS ==========");
    print("URL: $uri");
    print("POST ID: $postId");
    print("TOKEN: $accessToken");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print("STATUS CODE: ${response.statusCode}");
      print("RAW RESPONSE: ${response.body}");

      final body = jsonDecode(response.body);

      print("DECODED RESPONSE: $body");

      if (response.statusCode == 200 && body['data'] != null) {
        print("========== GET COMMENTS SUCCESS ==========");
        print("Comment Data:");
        const encoder = JsonEncoder.withIndent('  ');
        print(encoder.convert(body['data']));
        print("==========================================");
        return body['data'];
      } else {
        print("GET COMMENTS FAILED");

        throw ApiException(
          message: body['message'] ?? 'Failed to fetch comments',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      print("GET COMMENTS EXCEPTION: $e");
      print("STACK TRACE: $stackTrace");

      rethrow;
    }
  }

  Future<dynamic> savePost(String accessToken, String postId) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/save");

    print("========== SAVE POST ==========");
    print("URL: $uri");
    print("POST ID: $postId");
    print("TOKEN: $accessToken");

    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print("STATUS CODE: ${response.statusCode}");
      print("RAW RESPONSE: ${response.body}");

      final Map<String, dynamic> body = response.body.isNotEmpty
          ? (jsonDecode(response.body) as Map<String, dynamic>)
          : {};

      print("DECODED RESPONSE: $body");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print("SAVE POST SUCCESS");
        return body;
      } else {
        print("SAVE POST FAILED");

        throw ApiException(
          message: body['message'] ?? 'Failed to save post',
          statusCode: response.statusCode,
        );
      }
    } catch (e, stackTrace) {
      print("SAVE POST EXCEPTION: $e");
      print("STACK TRACE: $stackTrace");

      rethrow;
    }
  }

  Future<Map<String, dynamic>> unsavePost(
    String accessToken,
    String postId,
  ) async {
    final uri = Uri.parse("$baseUrl/posts/$postId/save");

    print("========== UNSAVE POST ==========");
    print("URL: DELETE $uri");
    print("POST ID: $postId");

    try {
      final response = await http.delete(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      final Map<String, dynamic> body = response.body.isNotEmpty
          ? (jsonDecode(response.body) as Map<String, dynamic>)
          : {};

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return body;
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to unsave post',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      print("UNSAVE POST EXCEPTION: $e");
      rethrow;
    }
  }

  ApiException _buildUserPostsError(pkg_http.Response response) {
    String serverMessage = '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        serverMessage = (decoded['message'] ?? decoded['error'] ?? '')
            .toString()
            .trim();
      }
    } catch (_) {}

    switch (response.statusCode) {
      case 400:
        return ApiException(
          message: serverMessage.isNotEmpty ? serverMessage : 'Invalid user ID',
          statusCode: 400,
        );
      case 403:
        return ApiException(
          message: 'This profile is locked',
          statusCode: 403,
        );
      case 404:
        return ApiException(
          message: 'User not found',
          statusCode: 404,
        );
      default:
        return ApiException(
          message: serverMessage.isNotEmpty
              ? serverMessage
              : 'Failed to load posts',
          statusCode: response.statusCode,
        );
    }
  }

  String _normalizeProfilePostsTab(String tabType) {
    final lower = tabType.trim().toLowerCase();
    if (lower == 'image' || lower == 'images' || lower == 'photo' || lower == 'photos') {
      return 'image';
    }
    if (lower == 'video' || lower == 'videos' || lower == 'clip' || lower == 'clips') {
      return 'video';
    }
    return 'all';
  }

  Future<ProfilePostResponse?> getProfilePosts({
    required String accessToken,
    required String userId,
    required String tabType,
    int page = 1,
    int limit = 10,
  }) async {
    final normalizedTab = _normalizeProfilePostsTab(tabType);
    final Uri uri = Uri.parse(
      "$baseUrl/users/$userId/posts?page=$page&limit=$limit&tab=$normalizedTab",
    );
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic decoded =
          response.body.isNotEmpty ? jsonDecode(response.body) : {};
      if (decoded is Map<String, dynamic>) {
        return ProfilePostResponse.fromJson(decoded);
      }
      return ProfilePostResponse(posts: []);
    }

    throw _buildUserPostsError(response);
  }

  // Endpoint: /users/:userId/photos?page=1&limit=30 | Method: GET
  Future<ProfilePhotosResponse> getProfilePhotos({
    required String accessToken,
    required String userId,
    int page = 1,
    int limit = 30,
  }) async {
    final Uri uri = Uri.parse(
      "$baseUrl/users/$userId/photos?page=$page&limit=$limit",
    );
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final dynamic decoded =
          response.body.isNotEmpty ? jsonDecode(response.body) : {};
      if (decoded is Map<String, dynamic>) {
        return ProfilePhotosResponse.fromJson(decoded);
      }
      return const ProfilePhotosResponse(photos: []);
    }

    throw _buildUserPostsError(response);
  }

  Future<dynamic> getUserPosts({
    required String accessToken,
    required String userId,
    int page = 1,
    int limit = 10,
    String tab = 'all',
  }) async {
    final normalizedTab = _normalizeProfilePostsTab(tab);
    final Uri uri = Uri.parse(
      "$baseUrl/users/$userId/posts?page=$page&limit=$limit&tab=$normalizedTab",
    );

    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final posts = await compute(_parseUserPostsIsolate, {
        'body': response.body,
        'userId': userId,
      });
      print("User Posts fetched: ${posts.length} posts for userId: $userId (tab=$normalizedTab)");
      return posts;
    }

    throw _buildUserPostsError(response);
  }

  Future<dynamic> voteOnPoll({
    required String accessToken,
    required String pollId,
    required String optionId,
  }) async {
    final Uri uri = Uri.parse("$baseUrl/polls/$pollId/vote");

    try {
      final response = await http.post(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({"option_id": optionId}),
      );

      // LOG FOR DEBUGGING
      print("Vote API Status: ${response.statusCode}");
      print("Vote API Body: ${response.body}");

      return response; // ðŸ”¹ Return the whole response object
    } catch (e) {
      throw Exception("Failed to connect to server: $e");
    }
  }

  // 1. Delete Story
  // Endpoint: /stories/:id | Method: DELETE
  Future<Map<String, dynamic>> deleteStory(
    String accessToken,
    String storyId,
  ) async {
    final uri = Uri.parse("$baseUrl/stories/$storyId");

    try {
      final response = await http.delete(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      // Status 204 (No Content) usually has an empty body
      if (response.statusCode == 204 || response.body.isEmpty) {
        return {
          "status": response.statusCode,
          "message": "Deleted successfully",
        };
      }

      return jsonDecode(response.body);
    } catch (e) {
      throw Exception("DeleteStory failed: $e");
    }
  }

  // 2. Create Story Highlight
  // Endpoint: /story-highlights/create | Method: POST
  Future<Map<String, dynamic>> createStoryHighlight({
    required String accessToken,
    required String title,
    required String coverStoryId,
    required bool isPublic,
    required List<String> storyIds,
  }) async {
    final uri = Uri.parse("$baseUrl/story-highlights/create");

    final Map<String, dynamic> body = {
      "title": title,
      "is_public": isPublic,
      "story_ids": storyIds,
      if (coverStoryId.trim().isNotEmpty) "cover_story_id": coverStoryId.trim(),
    };

    try {
      final response = await http.post(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );
      print("Create Story Highlight response status: ${response.statusCode}");
      print("Create Story Highlight response body: ${response.body}");

      Map<String, dynamic> decoded = {};
      if (response.body.isNotEmpty) {
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
      throw ApiException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Failed to create highlight',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("CreateStoryHighlight failed: $e");
    }
  }

  // 3. Get Highlight Details
  // Endpoint: /story-highlights/:id | Method: GET
  Future<Map<String, dynamic>> getHighlightDetails(
    String accessToken,
    String highlightId,
  ) async {
    final uri = Uri.parse("$baseUrl/story-highlights/$highlightId");

    try {
      final response = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      print("Get Highlight Details response status: ${response.statusCode}");
      print("Get Highlight Details response body: ${response.body}");

      Map<String, dynamic> decoded = {};
      if (response.body.isNotEmpty) {
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
      if (response.statusCode == 404) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Highlight not found',
          statusCode: 404,
        );
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'You do not have permission to view this highlight',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Failed to load highlight details',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("GetHighlightDetails failed: $e");
    }
  }

  // Update Story Highlight
  // Endpoint: /story-highlights/:id | Method: PUT
  Future<Map<String, dynamic>> updateStoryHighlight({
    required String accessToken,
    required String highlightId,
    required String title,
    required String coverStoryId,
    required bool isPublic,
    required List<String> storyIds,
  }) async {
    final uri = Uri.parse("$baseUrl/story-highlights/$highlightId");

    final Map<String, dynamic> body = {
      "title": title,
      "is_public": isPublic,
      if (coverStoryId.trim().isNotEmpty) "cover_story_id": coverStoryId.trim(),
      if (storyIds.isNotEmpty) "story_ids": storyIds,
    };

    try {
      final response = await http.put(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );
      print("Update Story Highlight response status: ${response.statusCode}");
      print("Update Story Highlight response body: ${response.body}");

      Map<String, dynamic> decoded = {};
      if (response.body.isNotEmpty) {
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) {
            decoded = parsed;
          }
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
      if (response.statusCode == 404) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Highlight not found',
          statusCode: 404,
        );
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'You do not have permission to edit this highlight',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Failed to update highlight',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("UpdateStoryHighlight failed: $e");
    }
  }

  // 1. Get User Highlights
  // Endpoint: /users/:userID/highlights | Method: GET
  Future<Map<String, dynamic>> getUserHighlights(
    String accessToken,
    String userId,
  ) async {
    final uri = Uri.parse("$baseUrl/users/$userId/highlights");

    try {
      final response = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );
      print("Get User Highlights response status: ${response.statusCode}");
      print("Get User Highlights response body: ${response.body}");

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw ApiException(
          message: 'Failed to fetch highlights',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      throw Exception("GetUserHighlights error: $e");
    }
  }

  // 2. Delete Story Highlight
  // Endpoint: /story-highlights/:id | Method: DELETE
  Future<bool> deleteStoryHighlight(
    String accessToken,
    String highlightId,
  ) async {
    final uri = Uri.parse("$baseUrl/story-highlights/$highlightId");

    try {
      final response = await http.delete(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return true;
      }

      String? serverMsg;
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
          }
        } catch (_) {}
      }

      if (response.statusCode == 404) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Highlight not found',
          statusCode: 404,
        );
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'You do not have permission to delete this highlight',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Failed to delete highlight',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("DeleteStoryHighlight error: $e");
    }
  }

  // 1. Block User
  // Endpoint: /auth/user/block/:id | Method: POST (no body required)
  Future<Map<String, dynamic>> blockUser(
    String accessToken,
    String userId,
  ) async {
    final cleanUserId = userId.trim();
    final uri = Uri.parse("$baseUrl/auth/user/block/$cleanUserId");

    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = <String, dynamic>{};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        } else if (decoded is Map) {
          body = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: _extractAdminErrorMessage(
          response.body,
          'Failed to block user',
        ),
        statusCode: response.statusCode,
      );
    }
  }

  // 2. Unblock User
  // Endpoint: /auth/user/block/:id | Method: DELETE
  Future<Map<String, dynamic>> unblockUser(
    String accessToken,
    String userId,
  ) async {
    final cleanUserId = userId.trim();
    final uri = Uri.parse("$baseUrl/auth/user/block/$cleanUserId");

    final response = await http.delete(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = <String, dynamic>{};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        } else if (decoded is Map) {
          body = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    } else {
      throw ApiException(
        message: _extractAdminErrorMessage(
          response.body,
          'Failed to unblock user',
        ),
        statusCode: response.statusCode,
      );
    }
  }

  // 3. Get Blocked Users List
  // Endpoint: /auth/user/blocked | Method: GET
  Future<List<BlockedUser>> getBlockedUsers(String accessToken) async {
    final uri = Uri.parse("$baseUrl/auth/user/blocked");

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    dynamic decoded;
    if (response.body.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {}
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      List<dynamic> rawList = const [];
      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map) {
        final data = decoded['data'];
        if (data is List) {
          rawList = data;
        } else if (data is Map && data['users'] is List) {
          rawList = data['users'] as List;
        } else if (data is Map && data['blocked_users'] is List) {
          rawList = data['blocked_users'] as List;
        } else if (decoded['blocked_users'] is List) {
          rawList = decoded['blocked_users'] as List;
        }
      }
      return rawList
          .whereType<Map>()
          .map((item) => BlockedUser.fromJson(Map<String, dynamic>.from(item)))
          .where((u) => u.id.isNotEmpty)
          .toList();
    } else {
      throw ApiException(
        message: _extractAdminErrorMessage(
          response.body,
          'Failed to fetch blocked users',
        ),
        statusCode: response.statusCode,
      );
    }
  }

  // Endpoint: /auth/user/me | Method: GET
  Future<UserDetails> getMyDetails(String accessToken) async {
    final uri = Uri.parse("$baseUrl/auth/user/me");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      final Map<String, dynamic> body = jsonDecode(response.body);
      print("the my details: $body");

      if (response.statusCode == 200) {
        // We return the 'data' part specifically as it contains the UserDetails
        return UserDetails.fromJson(body['data']);
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to retrieve user details',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw Exception("MyDetails error: $e");
    }
  }

  // Create Report
  // Endpoint: /user/report | Method: POST (multipart/form-data)
  Future<Map<String, dynamic>> createReport({
    required String accessToken,
    required String reportedProfileId,
    required String reason,
    required String description,
    String fileType = '',
    String fileUrl = '',
    List<XFile> evidenceFiles = const [],
  }) async {
    final uri = Uri.parse("$baseUrl/user/report");

    try {
      final preparedFiles = <({String name, List<int> bytes})>[];
      for (final file in evidenceFiles) {
        final compressed = await compressXFileForUpload(
          file,
          maxDimension: 1280,
          initialQuality: 72,
          maxBytes: 240 * 1024,
        );
        if (compressed.bytes.isNotEmpty) {
          preparedFiles.add((
            name: compressed.filename,
            bytes: compressed.bytes,
          ));
        }
      }

      final response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("POST", uri);

        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });

        request.fields['reported_profile_id'] = reportedProfileId;
        request.fields['reason'] = reason;
        if (description.trim().isNotEmpty) {
          request.fields['description'] = description.trim();
        }
        if (preparedFiles.isNotEmpty) {
          request.fields['file_type'] =
              fileType.trim().isNotEmpty ? fileType.trim() : 'image';
          for (final item in preparedFiles) {
            request.files.add(
              pkg_http.MultipartFile.fromBytes(
                'file_url',
                item.bytes,
                filename: item.name,
                contentType: _getMediaType(item.name, 'image', 'jpeg'),
              ),
            );
          }
        } else if (fileUrl.trim().isNotEmpty &&
            fileUrl.trim().toLowerCase() != 'image.jpg') {
          if (fileType.trim().isNotEmpty) {
            request.fields['file_type'] = fileType.trim();
          }
          request.fields['file_url'] = fileUrl.trim();
        }

        final streamedResponse = await request.send();
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      print("Response of the report: ${response.body}");
      Map<String, dynamic> decoded = {};
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {
          'status': decoded['status'] ?? response.statusCode,
          ...decoded,
        };
      }
      throw ApiException(
        message: decoded['message']?.toString() ??
            decoded['error']?.toString() ??
            'Failed to submit report',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      print("CreateReport Error: $e");
      throw Exception("CreateReport API call failed: $e");
    }
  }

  // Endpoint: /sound/list | Method: GET
  Future<List<SoundModel>> getAllSounds(String accessToken) async {
    final uri = Uri.parse("$baseUrl/sound/list");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );
      print("the sound list response: ${response.body}");
      final Map<String, dynamic> body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Usually, the list is inside a 'data' field
        final List data = body['data'] ?? [];
        return data.map((item) => SoundModel.fromJson(item)).toList();
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to fetch sound list',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      throw Exception("getAllSounds error: $e");
    }
  }

  Future<List<SoundModel>> getTrandingSounds(String accessToken) async {
    final uri = Uri.parse("$baseUrl/sound/trending");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      print("the trending sound list response: ${response.body}");

      final Map<String, dynamic> body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Usually, the list is inside a 'data' field
        final List data = body['data'] ?? [];
        return data.map((item) => SoundModel.fromJson(item)).toList();
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to fetch sound list',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      throw Exception("getAllSounds error: $e");
    }
  }

  // Endpoint: /sound/:id | Method: PUT
  Future<SoundModel> updateSound({
    required String accessToken,
    required String soundId,
    String? title,
    String? description,
    String? singer,
    String? language,
  }) async {
    final uri = Uri.parse("$baseUrl/sound/$soundId");
    print("ðŸš€ Outgoing Update Sound API Call -> PUT: $uri");

    final request = pkg_http.MultipartRequest("PUT", uri);
    request.headers.addAll({
      'Authorization': 'Bearer $accessToken',
      'Accept': 'application/json',
    });

    if (title != null && title.isNotEmpty) {
      request.fields['title'] = title;
    }
    if (description != null && description.isNotEmpty) {
      request.fields['description'] = description;
    }
    if (singer != null && singer.isNotEmpty) {
      request.fields['singer'] = singer;
    }
    if (language != null && language.isNotEmpty) {
      request.fields['language'] = language;
    }

    final streamedResponse = await request.send();
    final response = await pkg_http.Response.fromStream(streamedResponse);

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}

    print(
      "ðŸ“¥ Incoming Update Sound Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body['data'] ?? body;
      return SoundModel.fromJson(data);
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to update sound',
        statusCode: response.statusCode,
      );
    }
  }

  // Endpoint: /sound/:id | Method: DELETE
  Future<bool> deleteSound(String accessToken, String soundId) async {
    final uri = Uri.parse("$baseUrl/sound/$soundId");
    print("ðŸš€ Outgoing Delete Sound API Call -> DELETE: $uri");

    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body);
    } catch (_) {}

    print(
      "ðŸ“¥ Incoming Delete Sound Response: Status ${response.statusCode} -> Body: $body",
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    } else {
      throw ApiException(
        message: body['message'] ?? 'Failed to delete sound',
        statusCode: response.statusCode,
      );
    }
  }

  // Endpoint: /auth/user/:userId/saved-posts | Method: GET
  Future<List<PostModel>> getSavedPosts(
    String accessToken,
    String userId,
  ) async {
    final uri = Uri.parse("$baseUrl/auth/user/$userId/saved-posts");

    try {
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      final dynamic decoded =
          response.body.isNotEmpty ? jsonDecode(response.body) : {};
      final Map<String, dynamic> body =
          decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};

      if (response.statusCode == 200) {
        final rawData = body['data'];
        if (rawData is! List) return [];
        return rawData
            .whereType<Map<String, dynamic>>()
            .map((json) => PostModel.fromJson(json).copyWith(isSaved: true))
            .toList();
      } else {
        throw ApiException(
          message: body['message']?.toString() ?? 'Failed to fetch saved posts',
          statusCode: response.statusCode,
        );
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("getSavedPosts error: $e");
    }
  }

  // 1. Account Deletion
  // Endpoint: /auth/user/delete-account | Method: DELETE
  // Usually requires a password or reason in the body for security
  Future<Map<String, dynamic>> deleteAccount({
    required String accessToken,
    String? password, // Optional: if your backend requires confirmation
  }) async {
    final uri = Uri.parse("$baseUrl/auth/user/delete-account");

    try {
      final response = await http.delete(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: (password != null && password.isNotEmpty)
            ? jsonEncode({"password": password})
            : null,
      );

      final body = jsonDecode(response.body);
      print("the delete resposne: $body");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return body;
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to delete account',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      throw Exception("DeleteAccount error: $e");
    }
  }

  // 2. Username Suggestion

  // Suggestion error: Exception: UsernameSuggestion error: type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>'
  // I/flutter (23653): Suggestion error: Exception: UsernameSuggestion error: type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>'
  // Endpoint: /auth/user/unique-username-suggestion/:username | Method: POST
  Future<List<String>> getUsernameSuggestions(String username) async {
    final uri = Uri.parse(
      "$baseUrl/auth/user/unique-username-suggestion/$username",
    );

    try {
      final response = await http.post(
        uri,
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        // If the "body request" in the image requires specific data, add it here
        body: jsonEncode({}),
      );

      final body = jsonDecode(response.body);
      print("the suggestion reponse: $body");

      if (response.statusCode == 200) {
        // Assuming the response structure is { "data": ["user1", "user2"] }
        final List suggestions = body['data']['suggestions'] ?? [];
        return suggestions.map((e) => e.toString()).toList();
      } else {
        throw ApiException(
          message: body['message'] ?? 'Failed to get suggestions',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      throw Exception("UsernameSuggestion error: $e");
    }
  }

  // 1. Get Replies for a specific comment
  // Endpoint: /comments/:commentID/replies | Method: GET
  Future<Map<String, dynamic>> getReplies(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId/replies");
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    return jsonDecode(response.body);
  }

  // 2. Set Reaction on a comment
  // Endpoint: /comments/:commentID/react | Method: POST
  Future<Map<String, dynamic>> setCommentReaction(
    String accessToken,
    String commentId, {
    String reaction = "love",
  }) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId/react");
    print("🔥 SET REACTION → POST $uri");
    final response = await http.post(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "reaction": reaction.toLowerCase(),
      }),
    );
    print("ðŸ”¥ SET REACTION STATUS: ${response.statusCode}");
    print("ðŸ”¥ SET REACTION BODY: ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      if (body.isEmpty) return {};
      return jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  // 3. Remove Reaction (Unlike)
  // Endpoint: /comments/:commentID/react | Method: DELETE
  Future<Map<String, dynamic>> removeCommentReaction(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId/react");
    print("ðŸ’” REMOVE REACTION â†’ DELETE $uri");
    final response = await http.delete(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    print("ðŸ’” REMOVE REACTION STATUS: ${response.statusCode}");
    print("ðŸ’” REMOVE REACTION BODY: ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      if (body.isEmpty) return {};
      return jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  // 4. Get List of Reactions
  // Endpoint: /comments/:commentID/reactions | Method: GET
  Future<Map<String, dynamic>> getCommentReactions(
    String accessToken,
    String commentId,
  ) async {
    final uri = Uri.parse("$baseUrl/comments/$commentId/reactions");
    print("ðŸ“‹ GET REACTIONS â†’ GET $uri");
    final response = await http.get(
      uri,
      headers: {
        "Authorization": "Bearer $accessToken",
        "Accept": "application/json",
        "Content-Type": "application/json",
      },
    );
    print("ðŸ“‹ GET REACTIONS STATUS: ${response.statusCode}");
    print("ðŸ“‹ GET REACTIONS BODY: ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      if (body.isEmpty) return {};
      return jsonDecode(body);
    }
    return {"error": response.body, "status": response.statusCode};
  }

  // Get All Reports
  // Endpoint: /user/reports | Method: GET
  Future<Map<String, dynamic>> getAllReports({
    required String accessToken,
    required String userId,
    int page = 1,
    int limit = 10,
  }) async {
    final Uri uri = Uri.parse("$baseUrl/user/reports").replace(
      queryParameters: {"page": page.toString(), "limit": limit.toString()},
    );

    try {
      final response = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );

      // Decodes the response body into a Map as per your requirement
      print("Get Reports API Response: ${response.body}");
      return jsonDecode(response.body);
    } catch (e) {
      print("Error fetching reports: $e");
      throw Exception("Failed to fetch reports: $e");
    }
  }

  // Delete a Report by ID
  // Endpoint: /user/report/:id | Method: DELETE
  Future<Map<String, dynamic>> deleteReport({
    required String accessToken,
    required String reportId,
    String reportedProfileId = '',
    String reason = '',
    String description = '',
    String fileType = '',
    String fileUrl = '',
  }) async {
    final uri = Uri.parse("$baseUrl/user/report/$reportId");

    try {
      final response = await http.delete(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
        },
      );

      print("Delete Report Response: ${response.body}");

      if (response.statusCode == 204 || response.body.isEmpty) {
        return {"status": 204, "message": "Report deleted successfully"};
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return {'status': decoded['status'] ?? response.statusCode, ...decoded};
      }
      return {"status": response.statusCode, "message": "Report deleted"};
    } catch (e) {
      throw Exception("DeleteReport API call failed: $e");
    }
  }

  // Get Report By ID
  // Endpoint: /user/report/:id | Method: GET
  Future<Map<String, dynamic>> getReportById({
    required String accessToken,
    required String reportId,
  }) async {
    final uri = Uri.parse("$baseUrl/user/report/$reportId");
    try {
      final response = await http.get(
        uri,
        headers: {
          "Authorization": "Bearer $accessToken",
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      );
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {"status": response.statusCode, "data": decoded};
    } catch (e) {
      throw Exception("GetReportById error: $e");
    }
  }

  // Update Report By ID
  // Endpoint: /user/report/:id | Method: PUT (multipart/form-data)
  Future<Map<String, dynamic>> updateReport({
    required String accessToken,
    required String reportId,
    required String reportedProfileId,
    String? reason,
    String? description,
    List<XFile> evidenceFiles = const [],
  }) async {
    final uri = Uri.parse("$baseUrl/user/report/$reportId");
    try {
      final preparedFiles = <({String name, List<int> bytes})>[];
      for (final file in evidenceFiles) {
        final compressed = await compressXFileForUpload(
          file,
          maxDimension: 1280,
          initialQuality: 72,
          maxBytes: 240 * 1024,
        );
        if (compressed.bytes.isNotEmpty) {
          preparedFiles.add((
            name: compressed.filename,
            bytes: compressed.bytes,
          ));
        }
      }

      final response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("PUT", uri);
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });
        if (reportedProfileId.trim().isNotEmpty) {
          request.fields['reported_profile_id'] = reportedProfileId.trim();
        }
        if (reason != null && reason.trim().isNotEmpty) {
          request.fields['reason'] = reason.trim();
        }
        if (description != null) {
          request.fields['description'] = description.trim();
        }
        if (preparedFiles.isNotEmpty) {
          request.fields['file_type'] = 'image';
          for (final item in preparedFiles) {
            request.files.add(
              pkg_http.MultipartFile.fromBytes(
                'file_url',
                item.bytes,
                filename: item.name,
                contentType: _getMediaType(item.name, 'image', 'jpeg'),
              ),
            );
          }
        }

        final streamedResponse = await request.send();
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      Map<String, dynamic> decoded = {};
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'status': decoded['status'] ?? response.statusCode, ...decoded};
      }
      throw ApiException(
        message: decoded['message']?.toString() ?? 'Failed to update report',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw Exception("UpdateReport error: $e");
    }
  }

  // --- GROUPS APIS ---

  // 1. Create Group: POST /user/groups
  Future<Map<String, dynamic>> createGroup(
    String accessToken,
    Map<String, dynamic> groupData,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups");
    try {
      final response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("POST", uri);

        // Headers
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });

        // Add text fields
        groupData.forEach((key, value) {
          if (key != "group_cover_path" &&
              key != "avatar_path" &&
              value != null) {
            if (value is List) {
              request.fields[key] = jsonEncode(value);
            } else {
              request.fields[key] = value.toString();
            }
          }
        });

        // Add files
        final groupCoverPath = groupData["group_cover_path"];
        if (groupCoverPath != null && groupCoverPath.toString().isNotEmpty) {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "group_cover",
              groupCoverPath.toString(),
            ),
          );
        }

        final avatarPath = groupData["avatar_path"];
        if (avatarPath != null && avatarPath.toString().isNotEmpty) {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "avatar",
              avatarPath.toString(),
            ),
          );
        }

        print("ðŸš€ Group Create - Request URL: POST $uri");
        print("ðŸš€ Group Create - Request Fields: ${request.fields}");
        print(
          "ðŸš€ Group Create - Request Files: ${request.files.map((f) => '${f.field}: ${f.filename} (${f.length} bytes)').toList()}",
        );

        final streamedResponse = await request.send();
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      print("ðŸ“¥ Group Create - Response Status: ${response.statusCode}");
      print("ðŸ“¥ Group Create - Response Body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        print("ðŸŽ‰ Group created successfully! Response details: $decoded");
        return decoded;
      }

      throw ApiException(
        message:
            jsonDecode(response.body)['message'] ?? 'Failed to create group',
        statusCode: response.statusCode,
      );
    } catch (e) {
      print("âŒ Error in createGroup API: $e");
      rethrow;
    }
  }

  // 2. Get Group by ID: GET /user/group/:groupID
  Future<Map<String, dynamic>> getGroupById(
    String accessToken,
    String groupId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/group/$groupId");
    print("ðŸš€ Group Details Fetch - Request URL: GET $uri");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    print("ðŸ“¥ Group Details Fetch - Response Status: ${response.statusCode}");
    print("ðŸ“¥ Group Details Fetch - Response Body: ${response.body}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message:
          jsonDecode(response.body)['message'] ?? 'Failed to get group details',
      statusCode: response.statusCode,
    );
  }

  // 3. Get Groups (My Groups / Discover): GET /user/groups?tab=discover|my&page=1&limit=20
  Future<Map<String, dynamic>> getGroups(
    String accessToken, {
    String? tab,
    int page = 1,
    int limit = 20,
    String? search,
    bool excludeJoined = false,
  }) async {
    final Map<String, String> queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (tab != null && tab.isNotEmpty) {
      queryParams['tab'] = tab;
    }
    if (excludeJoined) {
      queryParams['exclude_joined'] = 'true';
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final uri = Uri.parse("$baseUrl/user/groups").replace(queryParameters: queryParams);
    print("🚀 Groups List Fetch - Request URL: GET $uri");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    print("📥 Groups List Fetch - Response Status: ${response.statusCode}");
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message:
          jsonDecode(response.body)['message'] ?? 'Failed to retrieve groups',
      statusCode: response.statusCode,
    );
  }

  // 4. Update Group: PUT /user/groups/:groupID
  Future<Map<String, dynamic>> updateGroup(
    String accessToken,
    String groupId,
    Map<String, dynamic> updateData,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId");
    try {
      final response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("PUT", uri);

        // Headers
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });

        // Add text fields
        updateData.forEach((key, value) {
          if (key != "cover_photo_path" &&
              key != "avatar_path" &&
              value != null) {
            if (value is List) {
              request.fields[key] = jsonEncode(value);
            } else {
              request.fields[key] = value.toString();
            }
          }
        });

        // Add files
        final coverPhotoPath = updateData["cover_photo_path"];
        if (coverPhotoPath != null && coverPhotoPath.toString().isNotEmpty) {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "cover_photo",
              coverPhotoPath.toString(),
            ),
          );
        }

        final avatarPath = updateData["avatar_path"];
        if (avatarPath != null && avatarPath.toString().isNotEmpty) {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "avatar",
              avatarPath.toString(),
            ),
          );
        }

        print("ðŸš€ Group Update - Request URL: PUT $uri");
        print("ðŸš€ Group Update - Request Fields: ${request.fields}");
        print(
          "ðŸš€ Group Update - Request Files: ${request.files.map((f) => '${f.field}: ${f.filename} (${f.length} bytes)').toList()}",
        );

        final streamedResponse = await request.send();
        return pkg_http.Response.fromStream(streamedResponse);
      }, accessToken);

      print("ðŸ“¥ Group Update - Response Status: ${response.statusCode}");
      print("ðŸ“¥ Group Update - Response Body: ${response.body}");

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        print("ðŸŽ‰ Group updated successfully! Response details: $decoded");
        return decoded;
      }

      throw ApiException(
        message:
            jsonDecode(response.body)['message'] ?? 'Failed to update group',
        statusCode: response.statusCode,
      );
    } catch (e) {
      print("âŒ Error in updateGroup API: $e");
      rethrow;
    }
  }

  // 5. Delete Group: DELETE /user/groups/:groupID
  Future<Map<String, dynamic>> deleteGroup(
    String accessToken,
    String groupId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId");
    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isNotEmpty
          ? jsonDecode(body)
          : {
              "status": response.statusCode,
              "message": "Group deleted successfully",
            };
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ?? 'Failed to delete group',
      statusCode: response.statusCode,
    );
  }

  // 6. Direct Join In A Group: POST /user/groups/:groupID/join
  Future<Map<String, dynamic>> joinGroup(
    String accessToken,
    String groupId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId/join");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ?? 'Failed to join group',
      statusCode: response.statusCode,
    );
  }

  // 7. Left from a Group: POST /user/groups/:groupID/leave
  Future<Map<String, dynamic>> leaveGroup(
    String accessToken,
    String groupId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId/leave");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ?? 'Failed to leave group',
      statusCode: response.statusCode,
    );
  }

  // 8. Invite a User to Group: POST /user/groups/:groupID/invite
  Future<Map<String, dynamic>> inviteToGroup(
    String accessToken,
    String groupId,
    String userId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId/invite");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"user_id": userId}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ?? 'Failed to invite user',
      statusCode: response.statusCode,
    );
  }

  // 9. Accept invitation to join a group: POST /user/groups/:groupID/invitations/respond
  Future<Map<String, dynamic>> respondToGroupInvitation(
    String accessToken,
    String groupId,
    String status,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId/invitations/respond");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"status": status}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isNotEmpty
          ? jsonDecode(body)
          : {
              "status": response.statusCode,
              "message": "Invitation response sent",
            };
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ??
          'Failed to respond to group invitation',
      statusCode: response.statusCode,
    );
  }

  // 10. Get members of a group: GET /user/groups/:groupID/members
  Future<Map<String, dynamic>> getGroupMembers(
    String accessToken,
    String groupId,
  ) async {
    final uri = Uri.parse("$baseUrl/user/groups/$groupId/members");
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ??
          'Failed to retrieve group members',
      statusCode: response.statusCode,
    );
  }

  // 11. Remove a member from group: DELETE /user/groups/:groupID/members/:groupMemberID
  Future<Map<String, dynamic>> removeGroupMember(
    String accessToken,
    String groupId,
    String groupMemberId,
  ) async {
    final uri = Uri.parse(
      "$baseUrl/user/groups/$groupId/members/$groupMemberId",
    );
    final response = await http.delete(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isNotEmpty
          ? jsonDecode(body)
          : {
              "status": response.statusCode,
              "message": "Member removed successfully",
            };
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ??
          'Failed to remove member from group',
      statusCode: response.statusCode,
    );
  }

  // 12. Update role for a user: PUT /user/groups/:groupID/members/:groupMemberID/role
  Future<Map<String, dynamic>> updateGroupMemberRole(
    String accessToken,
    String groupId,
    String groupMemberId,
    String role,
  ) async {
    final uri = Uri.parse(
      "$baseUrl/user/groups/$groupId/members/$groupMemberId/role",
    );
    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"role": role}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = response.body.trim();
      return body.isNotEmpty
          ? jsonDecode(body)
          : {
              "status": response.statusCode,
              "message": "Role updated successfully",
            };
    }
    throw ApiException(
      message: jsonDecode(response.body)['message'] ??
          'Failed to update member role',
      statusCode: response.statusCode,
    );
  }

  // 13. Get group posts (full paginated response + group info + pending_count + 403 detection)
  Future<Map<String, dynamic>> getGroupPostsPage(
    String accessToken,
    String groupId, {
    int page = 1,
    int limit = 15,
    String? cursor,
    String? type,
  }) async {
    final Map<String, String> queryParams = {'limit': limit.toString()};
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    } else {
      queryParams['page'] = page.toString();
    }
    if (type != null && type.isNotEmpty) {
      queryParams['type'] = type;
    }

    final uri = Uri.parse("$baseUrl/groups/$groupId/posts")
        .replace(queryParameters: queryParams);
    print("🚀 Fetching group posts page: $uri");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode == 403) {
      return {
        'status': 403,
        'forbidden': true,
        'posts': <PostModel>[],
        'pending_count': 0,
        'next_cursor': '',
        'has_next_page': false,
      };
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final List<PostModel> posts = (body['data'] is List)
          ? (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((p) => PostModel.fromJson(p))
              .toList()
          : <PostModel>[];
      final nextCursor = (body['next_cursor'] ?? '').toString();
      final hasNext = body['has_next_page'] == true && nextCursor.isNotEmpty;
      final pendingCount = (body['pending_count'] is num)
          ? (body['pending_count'] as num).toInt()
          : 0;
      return {
        'status': response.statusCode,
        'forbidden': false,
        'group': body['group'],
        'posts': posts,
        'pending_count': pendingCount,
        'next_cursor': nextCursor,
        'has_next_page': hasNext,
      };
    }

    throw ApiException(
      message: 'Failed to load group posts',
      statusCode: response.statusCode,
    );
  }

  Future<List<PostModel>?> getGroupPosts(
    String accessToken,
    String groupId,
  ) async {
    try {
      final res = await getGroupPostsPage(accessToken, groupId);
      return (res['posts'] as List<PostModel>?) ?? <PostModel>[];
    } catch (e) {
      print("Error fetching group posts: $e");
      return <PostModel>[];
    }
  }

  // 14. Get pending/rejected group posts: GET /groups/:groupID/posts/pending?status=pending|rejected
  Future<Map<String, dynamic>> getGroupPendingPosts(
    String accessToken,
    String groupId, {
    String status = 'pending',
    int page = 1,
    int limit = 15,
  }) async {
    final uri = Uri.parse("$baseUrl/groups/$groupId/posts/pending").replace(
      queryParameters: {
        'status': status,
        'page': page.toString(),
        'limit': limit.toString(),
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final List<PostModel> posts = (body['data'] is List)
          ? (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((p) => PostModel.fromJson(p))
              .toList()
          : <PostModel>[];
      return {
        'can_moderate': body['can_moderate'] == true,
        'posts': posts,
        'total_count': (body['total_count'] is num)
            ? (body['total_count'] as num).toInt()
            : posts.length,
      };
    }

    throw ApiException(
      message: 'Failed to load pending posts',
      statusCode: response.statusCode,
    );
  }

  // 15. Approve group post: POST /groups/:groupID/posts/:postID/approve
  Future<Map<String, dynamic>> approveGroupPost(
    String accessToken,
    String groupId,
    String postId,
  ) async {
    final uri = Uri.parse("$baseUrl/groups/$groupId/posts/$postId/approve");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty ? jsonDecode(response.body) : {'status': 200};
    }
    throw ApiException(
      message: 'Failed to approve post',
      statusCode: response.statusCode,
    );
  }

  // 16. Reject group post: POST /groups/:groupID/posts/:postID/reject
  Future<Map<String, dynamic>> rejectGroupPost(
    String accessToken,
    String groupId,
    String postId, {
    String? reason,
  }) async {
    final uri = Uri.parse("$baseUrl/groups/$groupId/posts/$postId/reject");
    final body = (reason != null && reason.trim().isNotEmpty)
        ? jsonEncode({'reason': reason.trim()})
        : jsonEncode({});
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: body,
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty ? jsonDecode(response.body) : {'status': 200};
    }
    throw ApiException(
      message: 'Failed to reject post',
      statusCode: response.statusCode,
    );
  }

  // 17. Pin/Unpin group post: POST /groups/:groupID/posts/:postID/pin
  Future<Map<String, dynamic>> pinGroupPost(
    String accessToken,
    String groupId,
    String postId, {
    bool? pinned,
  }) async {
    final uri = Uri.parse("$baseUrl/groups/$groupId/posts/$postId/pin");
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(pinned != null ? {'pinned': pinned} : {}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty ? jsonDecode(response.body) : {'status': 200};
    }
    throw ApiException(
      message: 'Failed to update pin status',
      statusCode: response.statusCode,
    );
  }

  // 18. Get member's posts inside a group: GET /groups/:groupID/members/:userID/posts
  Future<Map<String, dynamic>> getGroupMemberPosts(
    String accessToken,
    String groupId,
    String userId, {
    int page = 1,
    int limit = 15,
  }) async {
    final uri = Uri.parse("$baseUrl/groups/$groupId/members/$userId/posts")
        .replace(queryParameters: {
      'page': page.toString(),
      'limit': limit.toString(),
    });
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final List<PostModel> posts = (body['data'] is List)
          ? (body['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map((p) => PostModel.fromJson(p))
              .toList()
          : <PostModel>[];
      return {
        'member': body['member'],
        'group': body['group'],
        'posts': posts,
        'total_count': (body['total_count'] is num)
            ? (body['total_count'] as num).toInt()
            : posts.length,
      };
    }
    throw ApiException(
      message: 'Failed to load member posts',
      statusCode: response.statusCode,
    );
  }

  Future<pkg_http.Response> getTrendingHashtags(String token) async {
    return _executeWithRetry((t) async {
      final response = await pkg_http.get(
        Uri.parse("$baseUrl/hashtags/trending"),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
          "Authorization": "Bearer $t",
        },
      );
      print(
          "Trending hashtags response: ${response.body}"); // requested by user
      return response;
    }, token);
  }

  // Endpoint: GET /api/search?q=#<tag>&type=posts&page=1&limit=15
  Future<List<PostModel>> getPostsByHashtag({
    required String accessToken,
    required String hashtag,
    int page = 1,
    int limit = 15,
  }) async {
    final cleanTag = hashtag.trim().replaceFirst(RegExp(r'^#+'), '');
    if (cleanTag.isEmpty) return const [];
    final result = await searchPosts(
      accessToken: accessToken,
      query: '#$cleanTag',
      type: 'posts',
      page: page,
      limit: limit,
    );
    return result.items;
  }

  // ================= ALBUMS APIS =================

  // 1. Get User Albums: GET /users/:userId/albums
  Future<Map<String, dynamic>> getUserAlbums(
      String accessToken, String userId) async {
    final uri = Uri.parse("$baseUrl/users/$userId/albums");
    final response = await http.get(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to retrieve albums',
        statusCode: response.statusCode,
      );
    }
  }

  // 2. Create Album: POST /albums/create (JSON or multipart/form-data when cover is provided)
  Future<Map<String, dynamic>> createAlbum({
    required String accessToken,
    required String title,
    String description = "",
    String visibility = "public",
    XFile? coverFile,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw ApiException(
        message: 'Album title is required',
        statusCode: 400,
      );
    }

    final uri = Uri.parse("$baseUrl/albums/create");
    final trimmedDesc = description.trim();
    final trimmedVisibility = visibility.trim().toLowerCase();
    final effectiveVisibility =
        trimmedVisibility.isEmpty ? "public" : trimmedVisibility;

    final pkg_http.Response response;
    if (coverFile != null) {
      response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("POST", uri);
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });
        request.fields["title"] = trimmedTitle;
        request.fields["description"] = trimmedDesc;
        request.fields["visibility"] = effectiveVisibility;

        final contentType = _getMediaType(coverFile.name, 'image', 'jpeg');
        if (kIsWeb) {
          final bytes = await coverFile.readAsBytes();
          request.files.add(
            pkg_http.MultipartFile.fromBytes(
              "cover",
              bytes,
              filename: coverFile.name,
              contentType: contentType,
            ),
          );
        } else {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "cover",
              coverFile.path,
              filename: coverFile.name,
              contentType: contentType,
            ),
          );
        }

        final streamed = await request.send();
        return pkg_http.Response.fromStream(streamed);
      }, accessToken);
    } else {
      final payload = {
        "title": trimmedTitle,
        "description": trimmedDesc,
        "visibility": effectiveVisibility,
      };
      response = await http.post(
        uri,
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
          "Authorization": "Bearer $accessToken",
        },
        body: jsonEncode(payload),
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to create album',
        statusCode: response.statusCode,
      );
    }
  }

  // 3. Get Album Details: GET /albums/:albumId
  Future<Map<String, dynamic>> getAlbumDetails(
      String accessToken, String albumId) async {
    final uri = Uri.parse("$baseUrl/albums/$albumId");
    final response = await http.get(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      final String serverMsg = (body['message'] ?? '').toString().trim();
      if (response.statusCode == 404) {
        throw ApiException(
          message: 'Album not found',
          statusCode: 404,
        );
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: 'Private album',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: serverMsg.isNotEmpty
            ? serverMsg
            : 'Failed to retrieve album details',
        statusCode: response.statusCode,
      );
    }
  }

  // 3b. Update / Edit Album: PUT /albums/:albumId (JSON or multipart/form-data with cover file)
  Future<Map<String, dynamic>> updateAlbum({
    required String accessToken,
    required String albumId,
    required String title,
    String description = "",
    String visibility = "public",
    XFile? coverFile,
    String? coverMediaId,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw ApiException(
        message: 'Album title is required',
        statusCode: 400,
      );
    }

    final uri = Uri.parse("$baseUrl/albums/$albumId");
    final trimmedDesc = description.trim();
    final trimmedVisibility = visibility.trim().toLowerCase();
    final effectiveVisibility =
        trimmedVisibility.isEmpty ? "public" : trimmedVisibility;

    final pkg_http.Response response;
    if (coverFile != null) {
      response = await _executeWithRetry((t) async {
        final request = pkg_http.MultipartRequest("PUT", uri);
        request.headers.addAll({
          "Authorization": "Bearer $t",
          "Accept": "application/json",
        });
        request.fields["title"] = trimmedTitle;
        request.fields["description"] = trimmedDesc;
        request.fields["visibility"] = effectiveVisibility;

        final contentType = _getMediaType(coverFile.name, 'image', 'jpeg');
        if (kIsWeb) {
          final bytes = await coverFile.readAsBytes();
          request.files.add(
            pkg_http.MultipartFile.fromBytes(
              "cover",
              bytes,
              filename: coverFile.name,
              contentType: contentType,
            ),
          );
        } else {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "cover",
              coverFile.path,
              filename: coverFile.name,
              contentType: contentType,
            ),
          );
        }

        final streamed = await request.send();
        return pkg_http.Response.fromStream(streamed);
      }, accessToken);
    } else {
      final payload = <String, dynamic>{
        "title": trimmedTitle,
        "description": trimmedDesc,
        "visibility": effectiveVisibility,
        if (coverMediaId != null && coverMediaId.trim().isNotEmpty)
          "cover_media_id": coverMediaId.trim(),
      };
      response = await http.put(
        uri,
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
          "Authorization": "Bearer $accessToken",
        },
        body: jsonEncode(payload),
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      if (response.statusCode == 404) {
        throw ApiException(message: 'Album not found', statusCode: 404);
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: body['message']?.toString() ?? 'Private album',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: body['message'] ?? 'Failed to update album',
        statusCode: response.statusCode,
      );
    }
  }

  // 3c. Set Album Cover from an existing media item inside the album: PUT /albums/:albumId
  Future<Map<String, dynamic>> setAlbumCoverMedia({
    required String accessToken,
    required String albumId,
    required String coverMediaId,
  }) async {
    final uri = Uri.parse("$baseUrl/albums/$albumId");
    final response = await http.put(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
      body: jsonEncode({"cover_media_id": coverMediaId}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      if (response.statusCode == 404) {
        throw ApiException(message: 'Album not found', statusCode: 404);
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: body['message']?.toString() ?? 'Private album',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: body['message'] ?? 'Failed to update album cover',
        statusCode: response.statusCode,
      );
    }
  }

  // 4. Delete Album: DELETE /albums/:albumId
  Future<bool> deleteAlbum(String accessToken, String albumId) async {
    final uri = Uri.parse("$baseUrl/albums/$albumId");
    final response = await http.delete(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
    );

    return response.statusCode >= 200 && response.statusCode < 300;
  }

  // 5a. Upload Media Files directly from device gallery: POST /albums/:albumId/media (multipart/form-data)
  Future<Map<String, dynamic>> uploadMediaToAlbum({
    required String accessToken,
    required String albumId,
    required List<XFile> files,
  }) async {
    if (files.isEmpty) {
      throw ApiException(message: 'No files selected', statusCode: 400);
    }

    final uri = Uri.parse("$baseUrl/albums/$albumId/media");
    final response = await _executeWithRetry((t) async {
      final request = pkg_http.MultipartRequest("POST", uri);
      request.headers.addAll({
        "Authorization": "Bearer $t",
        "Accept": "application/json",
      });

      for (final file in files) {
        final ext = file.name.split('.').last.toLowerCase();
        final isVideo =
            ext == 'mp4' || ext == 'mov' || ext == 'avi' || ext == 'mkv' || ext == 'webm';
        final contentType = _getMediaType(
          file.name,
          isVideo ? 'video' : 'image',
          isVideo ? 'mp4' : 'jpeg',
        );
        if (kIsWeb) {
          final bytes = await file.readAsBytes();
          request.files.add(
            pkg_http.MultipartFile.fromBytes(
              "files",
              bytes,
              filename: file.name,
              contentType: contentType,
            ),
          );
        } else {
          request.files.add(
            await pkg_http.MultipartFile.fromPath(
              "files",
              file.path,
              filename: file.name,
              contentType: contentType,
            ),
          );
        }
      }

      print("🚀 Album Upload Media - Request URL: POST $uri");
      print(
        "🚀 Album Upload Media - Files: ${request.files.map((f) => '${f.field}: ${f.filename} (${f.length} bytes)').toList()}",
      );

      final streamedResponse = await request.send();
      return pkg_http.Response.fromStream(streamedResponse);
    }, accessToken);

    print("📥 Album Upload Media - Status: ${response.statusCode}");
    print("📥 Album Upload Media - Body: ${response.body}");

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      if (response.statusCode == 404) {
        throw ApiException(message: 'Album not found', statusCode: 404);
      }
      if (response.statusCode == 403) {
        throw ApiException(
          message: body['message']?.toString() ?? 'Private album',
          statusCode: 403,
        );
      }
      throw ApiException(
        message: body['message'] ?? 'Failed to upload media to album',
        statusCode: response.statusCode,
      );
    }
  }

  // 5b. Add Single Existing Media by ID: POST /albums/:albumId/media/:mediaId
  Future<Map<String, dynamic>> addSingleMediaToAlbum({
    required String accessToken,
    required String albumId,
    required String mediaId,
  }) async {
    final uri = Uri.parse("$baseUrl/albums/$albumId/media/$mediaId");
    final response = await http.post(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to add media to album',
        statusCode: response.statusCode,
      );
    }
  }

  // 5c. Add Existing Media to Album (single -> /media/:mediaId, multiple -> /media with media_ids)
  Future<Map<String, dynamic>> addMediaToAlbum({
    required String accessToken,
    required String albumId,
    required List<String> mediaIds,
  }) async {
    final cleanedIds =
        mediaIds.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (cleanedIds.isEmpty) {
      throw ApiException(message: 'No media selected', statusCode: 400);
    }
    if (cleanedIds.length == 1) {
      return addSingleMediaToAlbum(
        accessToken: accessToken,
        albumId: albumId,
        mediaId: cleanedIds.first,
      );
    }

    final uri = Uri.parse("$baseUrl/albums/$albumId/media");
    final response = await http.post(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
      body: jsonEncode({"media_ids": cleanedIds}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : {'status': response.statusCode};
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to add media to album',
        statusCode: response.statusCode,
      );
    }
  }

  // 6. Add Post to Album: POST /albums/:albumId/posts
  Future<Map<String, dynamic>> addPostToAlbum({
    required String accessToken,
    required String albumId,
    required String postId,
  }) async {
    final trimmedPostId = postId.trim();
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (trimmedPostId.isEmpty ||
        trimmedPostId == '00000000-0000-0000-0000-000000000000' ||
        !uuidRegex.hasMatch(trimmedPostId)) {
      throw ApiException(
        message: 'A valid post_id UUID is required',
        statusCode: 400,
      );
    }

    final uri = Uri.parse("$baseUrl/albums/$albumId/posts");
    final response = await http.post(
      uri,
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": "Bearer $accessToken",
      },
      body: jsonEncode({"post_id": trimmedPostId}),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body);
      } catch (_) {}
      throw ApiException(
        message: body['message'] ?? 'Failed to add post to album',
        statusCode: response.statusCode,
      );
    }
  }

  // ==========================================
  // ADMIN API ENDPOINTS
  // ==========================================

  Future<dynamic> adminManualAddProfileViewer({
    required String accessToken,
    required String profileId,
    required int count,
  }) async {
    final cleanProfileId = profileId.trim();
    final uri = Uri.parse("$baseUrl/admin/profiles/$cleanProfileId/views/manual");
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"count": count}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": "success"};
      }
    }
    throw ApiException(
      message: _extractAdminErrorMessage(
        response.body,
        'Failed to add profile views',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminUpdateReportStatus({
    required String accessToken,
    required String reportId,
    required String status,
    String actionTaken = '',
    String? notes,
  }) async {
    final uri = Uri.parse("$baseUrl/admin/reports/$reportId/status");
    final payload = <String, dynamic>{
      "status": status,
      if (actionTaken.trim().isNotEmpty) "action_taken": actionTaken.trim(),
      if (notes != null && notes.trim().isNotEmpty) "notes": notes.trim(),
    };
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": "success"};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetUsers({
    required String accessToken,
    int page = 1,
    int limit = 50,
    String search = '',
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse("$baseUrl/admin/users")
        .replace(queryParameters: queryParams);
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {'users': []};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  String _extractAdminErrorMessage(String body, String fallback) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return fallback;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        final msg = (decoded['message'] ?? decoded['error'] ?? '')
            .toString()
            .trim();
        if (msg.isNotEmpty) return msg;
      }
    } catch (_) {}
    return trimmed;
  }

  Future<dynamic> adminSuspendUser({
    required String accessToken,
    required String userId,
    required String suspendedReason,
    String? suspendedUntil,
  }) async {
    final cleanUserId = userId.trim();
    final cleanReason = suspendedReason.trim();
    final cleanUntil = (suspendedUntil ?? '').trim();
    final uri = Uri.parse("$baseUrl/admin/users/$cleanUserId/suspend");
    final Map<String, dynamic> payload = {
      "reason": cleanReason,
      "suspended_reason": cleanReason,
      if (cleanUntil.isNotEmpty) "suspended_until": cleanUntil,
      if (cleanUntil.isNotEmpty) "suspend_until": cleanUntil,
    };
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": response.statusCode};
      }
    }
    throw ApiException(
      message: _extractAdminErrorMessage(response.body, 'Failed to suspend user'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminUpdateUserCredentials({
    required String accessToken,
    required String userId,
    String? email,
    String? username,
    String? password,
  }) async {
    final cleanUserId = userId.trim();
    final cleanEmail = (email ?? '').trim();
    final cleanUsername = (username ?? '').trim();
    final cleanPassword = (password ?? '').trim();
    final uri = Uri.parse("$baseUrl/admin/users/$cleanUserId");
    final Map<String, dynamic> payload = {
      if (cleanEmail.isNotEmpty) "email": cleanEmail,
      if (cleanUsername.isNotEmpty) "username": cleanUsername,
      if (cleanPassword.isNotEmpty) "password": cleanPassword,
    };
    if (payload.isEmpty) {
      throw ApiException(
        message: 'Provide at least one field (email, username, or password)',
        statusCode: 400,
      );
    }
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(payload),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": response.statusCode};
      }
    }
    throw ApiException(
      message: _extractAdminErrorMessage(
        response.body,
        'Failed to update user credentials',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminCreateRole({
    required String accessToken,
    required String name,
    required bool isActive,
  }) async {
    final uri = Uri.parse("$baseUrl/admin/roles/create");
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"name": name, "is_active": isActive}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": "success"};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminAddFollowers({
    required String accessToken,
    required String userId,
    int count = 1,
    bool autoFollowBack = false,
  }) async {
    final cleanUserId = userId.trim();
    final uri = Uri.parse("$baseUrl/admin/users/$cleanUserId/followers");
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        "count": count,
        "auto_follow_back": autoFollowBack,
      }),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": response.statusCode};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminApproveProfileVerification({
    required String accessToken,
    required String id,
  }) async {
    final uri = Uri.parse("$baseUrl/admin/verification/$id");
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    debugPrint('[Admin API] POST /admin/verification/$id -> ${response.statusCode}');
    debugPrint('[Admin API] approve response: ${_adminResponseSummary(response.body)}');
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": "success"};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminRejectProfileVerification({
    required String accessToken,
    required String id,
    String rejectionReason = 'Document could not be verified',
  }) async {
    final uri = Uri.parse("$baseUrl/admin/verification-rejection/$id");
    final reason = rejectionReason.trim().isNotEmpty
        ? rejectionReason.trim()
        : 'Document could not be verified';
    final response = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({"rejection_reason": reason}),
    );
    debugPrint('[Admin API] POST /admin/verification-rejection/$id -> ${response.statusCode}');
    debugPrint('[Admin API] rejection response: ${_adminResponseSummary(response.body)}');
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": "success"};
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  String _adminResponseSummary(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return 'status=${decoded['status'] ?? ''}; message=${decoded['message'] ?? ''}';
      return 'response received (${body.length} characters)';
    } catch (_) {
      return body.isEmpty ? '(empty response)' : 'response received (${body.length} characters)';
    }
  }

  Future<dynamic> adminUnsuspendUser({
    required String accessToken,
    required String userId,
  }) async {
    final cleanUserId = userId.trim();
    final uri = Uri.parse("$baseUrl/admin/users/$cleanUserId/unsuspend");
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": response.statusCode};
      }
    }
    throw ApiException(
      message:
          _extractAdminErrorMessage(response.body, 'Failed to unsuspend user'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminDeleteReport({
    required String accessToken,
    required String reportId,
  }) async {
    final cleanReportId = reportId.trim();
    final uri = Uri.parse("$baseUrl/admin/reports/$cleanReportId");
    final response = await http.delete(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return {"status": response.statusCode};
      }
    }
    throw ApiException(
      message:
          _extractAdminErrorMessage(response.body, 'Failed to delete report'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminTakeActionOnReviewReport({
    required String accessToken,
    required String reportId,
    Map<String, dynamic>? data,
  }) async {
    const validActions = {
      'REMOVE_REVIEW',
      'REJECT_REPORT',
      'WARN_AUTHOR',
      'NO_ACTION',
    };
    final actionTaken = (data?['action_taken'] ?? '').toString().trim();
    final notes = (data?['notes'] ?? '').toString().trim();
    if (!validActions.contains(actionTaken)) {
      throw ApiException(
        message: 'Invalid action_taken value',
        statusCode: 400,
      );
    }
    if (notes.isEmpty) {
      throw ApiException(
        message: 'Notes are required',
        statusCode: 400,
      );
    }

    final uri = Uri.parse("$baseUrl/admin/support/review-reports/$reportId");
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        'action_taken': actionTaken,
        'notes': notes,
      }),
    );

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) decoded = parsed;
      } catch (_) {}
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded.isNotEmpty ? decoded : {"status": "success"};
    }
    final serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
    throw ApiException(
      message: response.statusCode == 404
          ? 'Review report not found'
          : ((serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Failed to submit action'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetAllReviewReports(
    String accessToken, {
    int page = 1,
    int limit = 50,
    String? search,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safeLimit = limit.clamp(1, 100);
    final queryParams = <String, String>{
      'page': '$safePage',
      'limit': '$safeLimit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse("$baseUrl/admin/support/review-reports")
        .replace(queryParameters: queryParams);
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return response.body.isNotEmpty ? jsonDecode(response.body) : [];
      } catch (_) {
        return [];
      }
    }
    Map<String, dynamic> decoded = {};
    try {
      final parsed = jsonDecode(response.body);
      if (parsed is Map<String, dynamic>) decoded = parsed;
    } catch (_) {}
    throw ApiException(
      message: decoded['message']?.toString() ?? response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetReviewReportDetails({
    required String accessToken,
    required String reportId,
  }) async {
    final uri = Uri.parse("$baseUrl/admin/support/review-reports/$reportId");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) decoded = parsed;
      } catch (_) {}
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    final serverMsg = decoded['message']?.toString() ?? decoded['error']?.toString();
    throw ApiException(
      message: response.statusCode == 404
          ? 'Review report not found'
          : ((serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Failed to fetch report details'),
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetAllProfileVerificationRequests(String accessToken) async {
    final uri = Uri.parse("$baseUrl/admin/profile-verification-requests");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(response.body);
        final requests = decoded is Map && decoded['data'] is List ? decoded['data'] as List : (decoded is List ? decoded : const []);
        debugPrint('[Admin API] GET /admin/profile-verification-requests -> ${response.statusCode}; ${requests.length} request(s)');
        for (final item in requests) {
          if (item is Map) debugPrint('[Admin API] verification request id=${item['id']} user_id=${item['user_id']} status=${item['status']}');
        }
      } catch (error) {
        debugPrint('[Admin API] verification list JSON parse failed: $error');
      }
    } else {
      debugPrint('[Admin API] GET /admin/profile-verification-requests -> ${response.statusCode}; ${_adminResponseSummary(response.body)}');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return [];
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetReports(
    String accessToken, {
    String? status,
  }) async {
    final trimmedStatus = status?.trim() ?? '';
    final uri = Uri.parse("$baseUrl/admin/reports").replace(
      queryParameters: trimmedStatus.isNotEmpty
          ? {'status': trimmedStatus}
          : null,
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return [];
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  Future<dynamic> adminGetProductsByStatus({
    required String accessToken,
    String status = 'rejected',
  }) async {
    final uri = Uri.parse("$baseUrl/admin/products?status=$status");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return [];
      }
    }
    throw ApiException(
      message: response.body,
      statusCode: response.statusCode,
    );
  }

  // ================= UNIFIED SEARCH APIS =================

  Uri _buildSearchUri({
    required String query,
    required String type,
    int? page,
    int limit = 15,
    String? mediaType,
  }) {
    final base = Uri.parse("$baseUrl/search");
    final params = <String, String>{
      'q': query.trim(),
      'type': type,
      'limit': limit.toString(),
      if (page != null) 'page': page.toString(),
      if (mediaType != null && mediaType.trim().isNotEmpty)
        'media_type': mediaType.trim(),
    };
    return base.replace(queryParameters: params);
  }

  List<Map<String, dynamic>> _extractSearchList(
    Map<String, dynamic> body,
    List<String> preferredKeys,
  ) {
    final rawData = body['data'];
    if (rawData is List) {
      return rawData.whereType<Map<String, dynamic>>().toList();
    }
    if (rawData is Map<String, dynamic>) {
      for (final key in [...preferredKeys, 'items', 'results', 'data']) {
        final v = rawData[key];
        if (v is List) {
          return v.whereType<Map<String, dynamic>>().toList();
        }
      }
    }
    for (final key in [...preferredKeys, 'items', 'results']) {
      final v = body[key];
      if (v is List) {
        return v.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  ({int total, bool hasMore, SearchCounts? counts}) _extractSearchPagination(
    Map<String, dynamic> body, {
    required int page,
    required int limit,
    required int receivedCount,
  }) {
    final paging = body['pagination'] is Map<String, dynamic>
        ? body['pagination'] as Map<String, dynamic>
        : (body['meta'] is Map<String, dynamic>
            ? body['meta'] as Map<String, dynamic>
            : (body['paging'] is Map<String, dynamic>
                ? body['paging'] as Map<String, dynamic>
                : null));
    final countsMap = body['counts'] is Map<String, dynamic>
        ? body['counts'] as Map<String, dynamic>
        : null;
    final counts = countsMap != null ? SearchCounts.fromJson(countsMap) : null;

    int total = 0;
    for (final raw in [
      body['total'],
      body['total_count'],
      paging?['total'],
      paging?['total_count'],
      paging?['total_items'],
    ]) {
      if (raw is num) {
        total = raw.toInt();
        break;
      }
    }

    bool? explicitHasMore;
    for (final raw in [
      body['has_next_page'],
      body['has_more'],
      paging?['has_next_page'],
      paging?['has_more'],
    ]) {
      if (raw is bool) {
        explicitHasMore = raw;
        break;
      }
    }

    if (explicitHasMore == null) {
      final nextPage = body['next_page'] ?? paging?['next_page'];
      if (nextPage is num) {
        explicitHasMore = nextPage.toInt() > page;
      } else if (nextPage is String && nextPage.trim().isNotEmpty) {
        final parsed = int.tryParse(nextPage.trim());
        explicitHasMore = parsed != null ? parsed > page : true;
      }
    }

    if (explicitHasMore == null) {
      final totalPages = body['total_pages'] ?? paging?['total_pages'];
      if (totalPages is num && totalPages.toInt() > 0) {
        explicitHasMore = page < totalPages.toInt();
      }
    }

    final hasMore = explicitHasMore ??
        (total > 0 ? (page * limit) < total : receivedCount >= limit);

    return (total: total, hasMore: hasMore, counts: counts);
  }

  /// `GET /api/search?q=<keyword>&type=all&limit=10`
  Future<UnifiedSearchResponse> searchUnified({
    required String accessToken,
    required String query,
    int limit = 10,
  }) async {
    final uri = _buildSearchUri(query: query, type: 'all', limit: limit);
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return UnifiedSearchResponse.fromJson(body);
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to search',
      statusCode: response.statusCode,
    );
  }

  /// `GET /api/search?q=<keyword>&type=users&page=1&limit=15`
  Future<PaginatedSearchResult<SearchUserItem>> searchUsers({
    required String accessToken,
    required String query,
    int page = 1,
    int limit = 15,
  }) async {
    final uri = _buildSearchUri(
      query: query,
      type: 'users',
      page: page,
      limit: limit,
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final rawList = _extractSearchList(body, const ['users']);
      final items = rawList
          .map(SearchUserItem.fromJson)
          .where((u) => u.id.isNotEmpty)
          .toList();
      final meta = _extractSearchPagination(
        body,
        page: page,
        limit: limit,
        receivedCount: items.length,
      );
      return PaginatedSearchResult<SearchUserItem>(
        items: items,
        page: page,
        limit: limit,
        total: meta.total > 0 ? meta.total : items.length,
        hasMore: meta.hasMore,
        counts: meta.counts,
      );
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to search people',
      statusCode: response.statusCode,
    );
  }

  /// `GET /api/search?q=<keyword>&type=posts|reels|photos&page=1&limit=15`
  Future<PaginatedSearchResult<PostModel>> searchPosts({
    required String accessToken,
    required String query,
    String type = 'posts',
    String? mediaType,
    int page = 1,
    int limit = 15,
  }) async {
    final uri = _buildSearchUri(
      query: query,
      type: type,
      mediaType: mediaType,
      page: page,
      limit: limit,
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final rawList = _extractSearchList(
        body,
        [type, 'posts', 'reels', 'photos'],
      );
      final items = rawList
          .map(PostModel.fromJson)
          .where((p) => p.id.isNotEmpty)
          .toList();
      final meta = _extractSearchPagination(
        body,
        page: page,
        limit: limit,
        receivedCount: items.length,
      );
      return PaginatedSearchResult<PostModel>(
        items: items,
        page: page,
        limit: limit,
        total: meta.total > 0 ? meta.total : items.length,
        hasMore: meta.hasMore,
        counts: meta.counts,
      );
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to search posts',
      statusCode: response.statusCode,
    );
  }

  /// `GET /api/search?q=<keyword>&type=groups&page=1&limit=15`
  Future<PaginatedSearchResult<GroupModel>> searchGroups({
    required String accessToken,
    required String query,
    int page = 1,
    int limit = 15,
  }) async {
    final uri = _buildSearchUri(
      query: query,
      type: 'groups',
      page: page,
      limit: limit,
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final rawList = _extractSearchList(body, const ['groups']);
      final items = rawList
          .map(GroupModel.fromJson)
          .where((g) => g.id.isNotEmpty)
          .toList();
      final meta = _extractSearchPagination(
        body,
        page: page,
        limit: limit,
        receivedCount: items.length,
      );
      return PaginatedSearchResult<GroupModel>(
        items: items,
        page: page,
        limit: limit,
        total: meta.total > 0 ? meta.total : items.length,
        hasMore: meta.hasMore,
        counts: meta.counts,
      );
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to search groups',
      statusCode: response.statusCode,
    );
  }

  /// `GET /api/search?q=<keyword>&type=hashtags&page=1&limit=15`
  Future<PaginatedSearchResult<SearchHashtagItem>> searchHashtags({
    required String accessToken,
    required String query,
    int page = 1,
    int limit = 15,
  }) async {
    final uri = _buildSearchUri(
      query: query,
      type: 'hashtags',
      page: page,
      limit: limit,
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final rawList = _extractSearchList(body, const ['hashtags']);
      final items = rawList
          .map(SearchHashtagItem.fromJson)
          .where((h) => h.cleanName.isNotEmpty)
          .toList();
      final meta = _extractSearchPagination(
        body,
        page: page,
        limit: limit,
        receivedCount: items.length,
      );
      return PaginatedSearchResult<SearchHashtagItem>(
        items: items,
        page: page,
        limit: limit,
        total: meta.total > 0 ? meta.total : items.length,
        hasMore: meta.hasMore,
        counts: meta.counts,
      );
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to search hashtags',
      statusCode: response.statusCode,
    );
  }

  // ================= NOTIFICATIONS APIS =================

  /// `GET /api/notifications/unread-count`
  Future<int> getNotificationUnreadCount(String accessToken) async {
    final uri = Uri.parse("$baseUrl/notifications/unread-count");
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body['data'];
      final raw = body['unread_count'] ??
          body['count'] ??
          (data is Map ? (data['unread_count'] ?? data['count']) : data);
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim()) ?? 0;
      return 0;
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to load unread count',
      statusCode: response.statusCode,
    );
  }

  /// `GET /api/notifications?page=1&limit=20`
  Future<NotificationsPageResult> getNotifications({
    required String accessToken,
    int page = 1,
    int limit = 20,
  }) async {
    final uri = Uri.parse("$baseUrl/notifications").replace(
      queryParameters: {
        'page': page.toString(),
        'limit': limit.toString(),
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return NotificationsPageResult.fromJson(
        body,
        page: page,
        limit: limit,
      );
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to load notifications',
      statusCode: response.statusCode,
    );
  }

  /// `PUT /api/notifications/{id}/read`
  Future<int?> markNotificationAsRead(
    String accessToken,
    String notificationId,
  ) async {
    final uri = Uri.parse("$baseUrl/notifications/$notificationId/read");
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body['data'];
      final raw = body['unread_count'] ??
          (data is Map ? data['unread_count'] : null);
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim());
      return null;
    }
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to mark as read',
      statusCode: response.statusCode,
    );
  }

  /// `PUT /api/notifications/read-all`
  Future<bool> markAllNotificationsAsRead(String accessToken) async {
    final uri = Uri.parse("$baseUrl/notifications/read-all");
    final response = await http.put(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to mark all as read',
      statusCode: response.statusCode,
    );
  }

  /// `DELETE /api/notifications/{id}`
  Future<bool> deleteNotification(
    String accessToken,
    String notificationId,
  ) async {
    final uri = Uri.parse("$baseUrl/notifications/$notificationId");
    final response = await http.delete(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}
    throw ApiException(
      message: body['message']?.toString() ?? 'Failed to delete notification',
      statusCode: response.statusCode,
    );
  }

  /// Attempts to fetch a single post by ID (`GET /api/posts/{id}` with
  /// fallback to `GET /api/post/{id}`), returning null if unavailable.
  Future<PostModel?> getPostById(String accessToken, String postId) async {
    final cleanId = postId.trim();
    if (cleanId.isEmpty) return null;
    final candidates = [
      Uri.parse("$baseUrl/posts/$cleanId"),
      Uri.parse("$baseUrl/post/$cleanId"),
    ];
    for (final uri in candidates) {
      try {
        final response = await http.get(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
        );
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final raw = decoded['data'] is Map<String, dynamic>
                ? decoded['data'] as Map<String, dynamic>
                : (decoded['post'] is Map<String, dynamic>
                    ? decoded['post'] as Map<String, dynamic>
                    : decoded);
            final post = PostModel.fromJson(raw);
            if (post.id.isNotEmpty) return post;
          }
        }
      } catch (_) {}
    }
    return null;
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final bool isProfileLocked;

  ApiException({
    required this.message,
    required this.statusCode,
    this.isProfileLocked = false,
  });

  @override
  String toString() => "ApiException($statusCode): $message";
}

class AccountSuspendedException extends ApiException {
  final String reason;
  final String? suspendedUntil;

  AccountSuspendedException({
    required this.reason,
    this.suspendedUntil,
    required super.message,
    super.statusCode = 403,
  });
}

class UserAlreadyExistsException implements Exception {
  final String message;

  UserAlreadyExistsException(this.message);

  @override
  String toString() => message;
}

class AuthenticatedHttpClient {
  final ApiClient _client;
  AuthenticatedHttpClient(this._client);

  void _logRequest(
      String method, Uri url, Map<String, String>? headers, Object? body) {
    print("ðŸŒ === HTTP REQUEST ===");
    print("âž¡ï¸ Method: $method");
    print("âž¡ï¸ URL: $url");
    if (headers != null) {
      final safeHeaders = Map<String, String>.from(headers);
      safeHeaders.updateAll((key, value) => key.toLowerCase() == 'authorization' ? 'Bearer [REDACTED]' : value);
      print("Headers: $safeHeaders");
    }
    if (body != null) {
      print("âž¡ï¸ Body: $body");
    }
    print("=======================");
  }

  void _logResponse(String method, Uri url, pkg_http.Response response) {
    print("ðŸŒ === HTTP RESPONSE ===");
    print("â¬…ï¸ Method: $method");
    print("â¬…ï¸ URL: $url");
    print("â¬…ï¸ Status Code: ${response.statusCode}");
    print("â¬…ï¸ Body: ${response.body}");
    print("========================");
  }

  Future<pkg_http.Response> _send(
    String method,
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    required Future<pkg_http.Response> Function(Map<String, String>? headers)
        call,
  }) async {
    _logRequest(method, url, headers, body);
    final response = await call(headers);
    _logResponse(method, url, response);
    await _client._notifyIfSuspended(response, requestUrl: url);
    return response;
  }

  Future<pkg_http.Response> get(Uri url, {Map<String, String>? headers}) async {
    String? token = _extractToken(headers);
    if (token == null) {
      return _send('GET', url,
          headers: headers, call: (h) => pkg_http.get(url, headers: h));
    }

    return _client._executeWithRetry(
      (t) => _send('GET', url,
          headers: _updateTokenHeader(headers, t),
          call: (h) => pkg_http.get(url, headers: h)),
      token,
    );
  }

  Future<pkg_http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    String? token = _extractToken(headers);
    if (token == null) {
      return _send(
        'POST',
        url,
        headers: headers,
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.post(url, headers: h, body: body, encoding: encoding),
      );
    }

    return _client._executeWithRetry(
      (t) => _send(
        'POST',
        url,
        headers: _updateTokenHeader(headers, t),
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.post(url, headers: h, body: body, encoding: encoding),
      ),
      token,
    );
  }

  Future<pkg_http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    String? token = _extractToken(headers);
    if (token == null) {
      return _send(
        'PUT',
        url,
        headers: headers,
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.put(url, headers: h, body: body, encoding: encoding),
      );
    }

    return _client._executeWithRetry(
      (t) => _send(
        'PUT',
        url,
        headers: _updateTokenHeader(headers, t),
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.put(url, headers: h, body: body, encoding: encoding),
      ),
      token,
    );
  }

  Future<pkg_http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    String? token = _extractToken(headers);
    if (token == null) {
      return _send(
        'DELETE',
        url,
        headers: headers,
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.delete(url, headers: h, body: body, encoding: encoding),
      );
    }

    return _client._executeWithRetry(
      (t) => _send(
        'DELETE',
        url,
        headers: _updateTokenHeader(headers, t),
        body: body,
        encoding: encoding,
        call: (h) =>
            pkg_http.delete(url, headers: h, body: body, encoding: encoding),
      ),
      token,
    );
  }

  String? _extractToken(Map<String, String>? headers) {
    if (headers == null) return null;
    final auth = headers['Authorization'] ?? headers['authorization'];
    if (auth != null && auth.startsWith('Bearer ')) {
      return auth.substring(7);
    }
    return null;
  }

  Map<String, String> _updateTokenHeader(
    Map<String, String>? headers,
    String token,
  ) {
    final newHeaders = Map<String, String>.from(headers ?? {});
    if (newHeaders.containsKey('Authorization')) {
      newHeaders['Authorization'] = 'Bearer $token';
    } else {
      newHeaders['authorization'] = 'Bearer $token';
    }
    return newHeaders;
  }
}
