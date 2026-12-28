import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';

Future<void> showBlockUserConfirmationDialog({
  required BuildContext context,
  required String targetUserId,
  required String targetDisplayName,
  String? currentUserId,
  VoidCallback? onBlockedReset,
}) async {
  final cleanTargetId = targetUserId.trim();
  final resolvedCurrentId =
      (currentUserId ?? getIt<AuthLocalDataSource>().getUserIdSync() ?? '')
          .trim();

  if (cleanTargetId.isEmpty ||
      (resolvedCurrentId.isNotEmpty && cleanTargetId == resolvedCurrentId)) {
    return;
  }

  final displayName =
      targetDisplayName.trim().isNotEmpty ? targetDisplayName.trim() : 'this user';

  bool isSubmitting = false;
  String? inlineError;

  final blocked = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEE2E2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.block_rounded,
                    color: Color(0xFFDC2626),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Block $displayName?',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$displayName will no longer be able to see your profile, posts, or stories. Any existing connection or follow relationship will also be removed.',
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'You can unblock them anytime from Settings → Blocked Users.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        inlineError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              TextButton(
                onPressed:
                    isSubmitting ? null : () => Navigator.pop(dialogCtx, false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final token =
                            await getIt<AuthLocalDataSource>().getToken();
                        if (token == null || token.isEmpty) {
                          setDialogState(
                            () => inlineError = 'Please sign in again.',
                          );
                          return;
                        }
                        setDialogState(() {
                          isSubmitting = true;
                          inlineError = null;
                        });
                        try {
                          await getIt<ApiClient>().blockUser(
                            token,
                            cleanTargetId,
                          );
                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx, true);
                          }
                        } on ApiException catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = e.message.isNotEmpty
                                ? e.message
                                : 'Failed to block user';
                          });
                        } catch (_) {
                          setDialogState(() {
                            isSubmitting = false;
                            inlineError = 'Could not block user. Please retry.';
                          });
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.block_rounded, size: 16),
                label: Text(
                  isSubmitting ? 'Blocking...' : 'Block User',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      );
    },
  );

  if (blocked != true) return;

  // Reset cached profile, follow & friend state across the app
  onBlockedReset?.call();
  ProfileBloc.clearCache();
  FeedBloc.syncUserBlocked(cleanTargetId);
  try {
    FeedBloc.activeInstance?.add(FeedRequested(forceRefresh: true));
  } catch (_) {}

  try {
    Fluttertoast.showToast(msg: '$displayName has been blocked');
  } catch (_) {}

  if (!context.mounted) return;
  context.go(AppRoutes.home);
}
