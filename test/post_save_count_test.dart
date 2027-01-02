import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

void main() {
  group('PostModel save_count parsing', () {
    test('parses stats.save_count accurately and defaults to 0 when missing', () {
      final withStats = PostModel.fromJson({
        'id': 'post-1',
        'caption': 'Hello',
        'stats': {
          'comment_count': 2,
          'view_count': 15,
          'share_count': 1,
          'save_count': 7,
        },
        'user_interaction': {
          'is_saved': true,
        },
      });
      expect(withStats.totalSaveCount, equals(7));
      expect(withStats.isSaved, isTrue);

      final missingStats = PostModel.fromJson({
        'id': 'post-2',
        'caption': 'No stats',
      });
      expect(missingStats.totalSaveCount, equals(0));
      expect(missingStats.isSaved, isFalse);

      final negativeClamped = PostModel.fromJson({
        'id': 'post-3',
        'stats': {'save_count': -4},
      });
      expect(negativeClamped.totalSaveCount, equals(0));
    });

    test('copyWith updates isSaved and totalSaveCount cleanly', () {
      final post = PostModel(id: 'p1', isSaved: false, totalSaveCount: 2);
      final updated = post.copyWith(isSaved: true, totalSaveCount: 3);
      expect(updated.isSaved, isTrue);
      expect(updated.totalSaveCount, equals(3));
    });
  });

  group('PostSaveResult.fromResponse', () {
    test('parses POST /api/posts/{id}/save response', () {
      final result = PostSaveResult.fromResponse({
        'status': 200,
        'message': 'Post saved successfully',
        'data': {
          'post_id': '11111111-1111-1111-1111-111111111111',
          'action': 'saved',
          'is_saved': true,
          'save_count': 3,
        },
      });

      expect(result.isSaved, isTrue);
      expect(result.saveCount, equals(3));
    });

    test('parses DELETE /api/posts/{id}/save response', () {
      final result = PostSaveResult.fromResponse({
        'status': 200,
        'message': 'Post unsaved successfully',
        'data': {
          'post_id': '11111111-1111-1111-1111-111111111111',
          'action': 'unsaved',
          'is_saved': false,
          'save_count': 2,
        },
      });

      expect(result.isSaved, isFalse);
      expect(result.saveCount, equals(2));
    });
  });
}
