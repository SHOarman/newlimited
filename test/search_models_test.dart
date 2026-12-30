import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/modules/social/search/data/models/search_models.dart';

void main() {
  group('UnifiedSearchResponse & Search Models', () {
    test('parses unified /api/search?type=all response accurately', () {
      final json = <String, dynamic>{
        'status': 200,
        'query': 'sylhet',
        'type': 'all',
        'data': {
          'users': [
            {
              'id': '11111111-1111-1111-1111-111111111111',
              'full_name': 'Ahmed Arman',
              'username': 'ahmedarman',
              'avatar_url': 'http://localhost:8080/uploads/a.jpg',
              'is_verified': true,
              'mutual_friends_count': 4,
              'is_following': true,
              'friendship_status': 'PENDING',
              'friend_request_direction': 'SENT',
              'friend_request_id': '22222222-2222-2222-2222-222222222222',
            },
          ],
          'posts': [],
          'groups': [
            {
              'id': '33333333-3333-3333-3333-333333333333',
              'name': 'Sylhet Travelers',
              'privacy_level': 'PUBLIC',
              'members_count': 42,
              'is_member': false,
              'can_join': true,
            },
          ],
          'hashtags': [
            {
              'id': '44444444-4444-4444-4444-444444444444',
              'name': '#sylhet',
              'post_count': 3,
              'usage_count': 5,
            },
          ],
        },
        'counts': {
          'users': 2,
          'posts': 5,
          'groups': 1,
          'hashtags': 3,
          'total': 11,
        },
      };

      final parsed = UnifiedSearchResponse.fromJson(json);
      expect(parsed.query, 'sylhet');
      expect(parsed.type, 'all');
      expect(parsed.counts.users, 2);
      expect(parsed.counts.posts, 5);
      expect(parsed.counts.groups, 1);
      expect(parsed.counts.hashtags, 3);
      expect(parsed.counts.total, 11);

      expect(parsed.users.length, 1);
      final user = parsed.users.first;
      expect(user.fullName, 'Ahmed Arman');
      expect(user.profilePicture, 'http://localhost:8080/uploads/a.jpg');
      expect(user.isVerified, isTrue);
      expect(user.mutualFriendsCount, 4);
      expect(user.isFollowing, isTrue);
      expect(user.normalizedFriendshipStatus, 'pending');
      expect(user.normalizedDirection, 'sent');
      expect(user.friendRequestId, '22222222-2222-2222-2222-222222222222');

      expect(parsed.groups.length, 1);
      expect(parsed.groups.first.name, 'Sylhet Travelers');
      expect(parsed.groups.first.canJoin, isTrue);

      expect(parsed.hashtags.length, 1);
      expect(parsed.hashtags.first.cleanName, 'sylhet');
      expect(parsed.hashtags.first.displayTag, '#sylhet');
      expect(parsed.hashtags.first.effectiveCount, 3);
    });

    test('handles empty query response and null fields without crashing', () {
      final parsed = UnifiedSearchResponse.fromJson({
        'status': 200,
        'query': '',
        'type': 'all',
        'data': {
          'users': null,
          'posts': [],
          'groups': [],
          'hashtags': [],
        },
        'counts': null,
      });

      expect(parsed.isEmpty, isTrue);
      expect(parsed.counts.total, 0);
    });
  });
}
