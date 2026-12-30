import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/social/notifications/notification_badge_controller.dart';

/// Live notification bell button that listens to [NotificationBadgeController]
/// and only shows the unread badge when `unreadCount > 0`.
class NotificationBellButton extends StatelessWidget {
  final Color iconColor;
  final Color badgeColor;
  final bool useAssetIcon;
  final double iconSize;

  const NotificationBellButton({
    super.key,
    required this.iconColor,
    this.badgeColor = const Color(0xFFF50083),
    this.useAssetIcon = false,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NotificationBadgeController.instance.unreadCount,
      builder: (context, count, _) {
        final String badgeText = count > 99 ? '99+' : count.toString();

        return Stack(
          alignment: Alignment.topRight,
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications',
              padding: useAssetIcon ? EdgeInsets.zero : null,
              constraints: useAssetIcon ? const BoxConstraints() : null,
              icon: useAssetIcon
                  ? SizedBox(
                      height: 24,
                      width: 24,
                      child: Image(
                        image: const AssetImage('assets/icons/notification.png'),
                        color: iconColor,
                      ),
                    )
                  : Icon(
                      Icons.notifications_none,
                      color: iconColor,
                      size: iconSize,
                    ),
              onPressed: () async {
                await context.push(AppRoutes.notifications);
                NotificationBadgeController.instance.refreshUnreadCount();
              },
            ),
            if (count > 0)
              Positioned(
                top: useAssetIcon ? 4 : 6,
                right: useAssetIcon ? 4 : 5,
                child: IgnorePointer(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: badgeText.length > 1 ? 5 : 4,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    constraints: BoxConstraints(
                      minWidth: useAssetIcon ? 18 : 16,
                      minHeight: useAssetIcon ? 18 : 16,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: useAssetIcon ? 9.5 : 8.5,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
