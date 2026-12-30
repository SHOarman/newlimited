import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/core/utils/time_ago.dart';
import 'package:limlit_new/modules/social/notifications/data/models/notification_model.dart';

void main() {
  group('AppNotification & NotificationsPageResult', () {
    test('parses notification payload with actor, request status, and read state', () {
      final json = <String, dynamic>{
        'id': '11111111-1111-1111-1111-111111111111',
        'type': 'friend_request',
        'title': 'New Connection Request',
        'message': 'Alice Sender sent you a connection request',
        'entity_type': 'friend_request',
        'entity_id': '22222222-2222-2222-2222-222222222222',
        'reference_id': '',
        'metadata': '',
        'actor': {
          'id': '33333333-3333-3333-3333-333333333333',
          'full_name': 'Alice Sender',
          'username': 'alice_123',
          'profile_picture': 'http://localhost:8080/uploads/alice.jpg',
          'avatar_url': 'http://localhost:8080/uploads/alice.jpg',
          'is_verified': true,
        },
        'actor_is_following': false,
        'friend_request_id': '22222222-2222-2222-2222-222222222222',
        'friend_request_status': 'pending',
        'is_read': false,
        'read_at': null,
        'created_at': '2026-12-30T10:00:00Z',
      };

      final notif = AppNotification.fromJson(json);
      expect(notif.id, '11111111-1111-1111-1111-111111111111');
      expect(notif.normalizedType, 'friend_request');
      expect(notif.isPendingFriendRequest, isTrue);
      expect(notif.canFollowBack, isFalse);
      expect(notif.isRead, isFalse);
      expect(notif.actor?.fullName, 'Alice Sender');
      expect(notif.actor?.isVerified, isTrue);
      expect(notif.actor?.profilePicture, 'http://localhost:8080/uploads/alice.jpg');
      expect(notif.friendRequestId, '22222222-2222-2222-2222-222222222222');
      expect(notif.createdAt, isNotNull);
    });

    test('identifies follow-back eligibility and parses paginated list safely', () {
      final result = NotificationsPageResult.fromJson(
        {
          'status': 200,
          'unread_count': 3,
          'total': 25,
          'data': [
            {
              'id': '44444444-4444-4444-4444-444444444444',
              'type': 'follow',
              'message': 'Bob started following you',
              'actor': {
                'id': '55555555-5555-5555-5555-555555555555',
                'full_name': 'Bob',
                'username': 'bob',
                'avatar_url': 'http://localhost:8080/uploads/bob.jpg',
                'is_verified': false,
              },
              'actor_is_following': false,
              'is_read': false,
            },
          ],
        },
        page: 1,
        limit: 20,
      );

      expect(result.items.length, 1);
      expect(result.unreadCount, 3);
      expect(result.hasMore, isTrue);
      expect(result.items.first.canFollowBack, isTrue);
      expect(result.items.first.actor?.profilePicture, 'http://localhost:8080/uploads/bob.jpg');
    });

    test('formatShortTimeAgo formats 1m, 50m, 2h, 2d, 13d cleanly', () {
      final now = DateTime(2026, 12, 30, 17, 30);
      expect(formatShortTimeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'Just now');
      expect(formatShortTimeAgo(now.subtract(const Duration(minutes: 1)), now: now), '1m');
      expect(formatShortTimeAgo(now.subtract(const Duration(minutes: 50)), now: now), '50m');
      expect(formatShortTimeAgo(now.subtract(const Duration(hours: 2)), now: now), '2h');
      expect(formatShortTimeAgo(now.subtract(const Duration(days: 2)), now: now), '2d');
      expect(formatShortTimeAgo(now.subtract(const Duration(days: 13)), now: now), '13d');
      expect(formatShortTimeAgo(now.subtract(const Duration(days: 65)), now: now), '2mo');
      expect(formatShortTimeAgo(now.subtract(const Duration(days: 400)), now: now), '1y');
    });
  });
}
