import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class GroupPostsStorage {
  static const String _keyPrefix = 'group_posts_';
  static const String _allGroupPostIdsKey = 'known_group_post_ids_set';
  static final Set<String> _cachedGroupPostIds = {};
  static bool _hasLoadedCachedIds = false;

  static Future<void> ensureLoaded() async {
    if (_hasLoadedCachedIds) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList(_allGroupPostIdsKey) ?? [];
      _cachedGroupPostIds.addAll(savedList);

      // Scan all group_posts_ keys to load any existing group posts into cache
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_keyPrefix)) {
          final jsonStr = prefs.getString(key);
          if (jsonStr != null && jsonStr.isNotEmpty) {
            try {
              final decoded = jsonDecode(jsonStr);
              if (decoded is List) {
                for (final item in decoded) {
                  if (item is Map && item['id'] != null) {
                    final id = item['id'].toString();
                    if (!id.startsWith('group_post_')) {
                      _cachedGroupPostIds.add(id);
                    }
                  }
                }
              }
            } catch (_) {}
          }
        }
      }
      _hasLoadedCachedIds = true;
    } catch (e) {
      print('GroupPostsStorage ensureLoaded error: $e');
    }
  }

  static bool isGroupPostSync(String postId) {
    if (postId.isEmpty) return false;
    return _cachedGroupPostIds.contains(postId);
  }

  static Future<void> recordGroupPostIds(Iterable<String> postIds) async {
    final validIds = postIds.where((id) => id.isNotEmpty && !id.startsWith('group_post_')).toList();
    if (validIds.isEmpty) return;
    _cachedGroupPostIds.addAll(validIds);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_allGroupPostIdsKey, _cachedGroupPostIds.toList());
    } catch (_) {}
  }

  static Future<List<PostModel>> getPosts(String groupId) async {
    await ensureLoaded();
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('$_keyPrefix$groupId');
      if (jsonStr == null || jsonStr.isEmpty) return [];

      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        final list = decoded
            .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
            .where((p) => !p.id.startsWith('group_post_'))
            .toList();
        recordGroupPostIds(list.map((p) => p.id));
        return list;
      }
    } catch (e) {
      print('GroupPostsStorage getPosts error: $e');
    }
    return [];
  }

  static Future<void> savePost(String groupId, PostModel newPost) async {
    try {
      final posts = await getPosts(groupId);
      // Avoid duplicate post IDs
      posts.removeWhere((p) => p.id == newPost.id);
      posts.insert(0, newPost);

      if (newPost.id.isNotEmpty && !newPost.id.startsWith('group_post_')) {
        await recordGroupPostIds([newPost.id]);
      }

      final prefs = await SharedPreferences.getInstance();
      final jsonList = posts.map((p) => p.toJson()).toList();
      await prefs.setString('$_keyPrefix$groupId', jsonEncode(jsonList));
    } catch (e) {
      print('GroupPostsStorage savePost error: $e');
    }
  }

  static Future<void> mergePosts(String groupId, List<PostModel> remotePosts) async {
    try {
      final localPosts = await getPosts(groupId);
      final Map<String, PostModel> map = {};

      // Remote posts take precedence
      for (final p in remotePosts) {
        if (p.id.isNotEmpty) map[p.id] = p;
      }
      // Local posts added if not in remote
      for (final p in localPosts) {
        if (p.id.isNotEmpty && !map.containsKey(p.id)) {
          map[p.id] = p;
        }
      }

      final merged = map.values.toList()
        ..sort((a, b) {
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

      await recordGroupPostIds(merged.map((p) => p.id));

      final prefs = await SharedPreferences.getInstance();
      final jsonList = merged.map((p) => p.toJson()).toList();
      await prefs.setString('$_keyPrefix$groupId', jsonEncode(jsonList));
    } catch (e) {
      print('GroupPostsStorage mergePosts error: $e');
    }
  }
}
