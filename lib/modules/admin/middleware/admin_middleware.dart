import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

class AdminMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final authLocal = getIt<AuthLocalDataSource>();
    final token = authLocal.cachedToken;
    final role = authLocal.cachedRole;
    final isAdmin = authLocal.cachedIsAdmin ?? false;

    print("🛡️ [AdminMiddleware] Intercepted route: $route");
    print("🛡️ [AdminMiddleware] Token: ${token != null}, Role: $role, IsAdmin: $isAdmin");

    // 1. If token is null/empty, user is not logged in. Redirect to '/login'.
    if (token == null || token.isEmpty) {
      print("🛡️ [AdminMiddleware] Not authenticated. Redirecting to /login");
      return const RouteSettings(name: '/login');
    }

    // Allow access for authenticated users on web
    print("🛡️ [AdminMiddleware] Access granted.");
    return null;
  }
}
