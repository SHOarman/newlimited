import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/number_formatter.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_state.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/post_card.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/modules/social/search/data/models/search_models.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class _TabBucket<T> {
  List<T> items = [];
  int page = 0;
  int total = 0;
  bool hasMore = false;
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasLoaded = false;
  String? error;

  void reset() {
    items = [];
    page = 0;
    total = 0;
    hasMore = false;
    isLoading = false;
    isLoadingMore = false;
    hasLoaded = false;
    error = null;
  }
}

class UnifiedSearchPage extends StatefulWidget {
  final String initialQuery;
  final String initialType;

  const UnifiedSearchPage({
    super.key,
    this.initialQuery = '',
    this.initialType = 'all',
  });

  @override
  State<UnifiedSearchPage> createState() => _UnifiedSearchPageState();
}

class _UnifiedSearchPageState extends State<UnifiedSearchPage>
    with SingleTickerProviderStateMixin {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _softPinkBg = Color(0xFFFFF0F6);
  static const Color _pageBg = Color(0xFFF6F7FB);

  static const List<String> _tabTypes = [
    'all',
    'users',
    'posts',
    'reels',
    'photos',
    'groups',
    'hashtags',
  ];

  static const List<String> _tabLabels = [
    'All',
    'People',
    'Posts',
    'Reels',
    'Photos',
    'Groups',
    'Hashtags',
  ];

  static final List<String> _recentSearches = [];

  late final TabController _tabController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  Timer? _debounce;
  String _activeQuery = '';
  String? _activeHashtagFilter;
  String _currentUserId = '';
  int _queryEpoch = 0;

  // All tab state
  UnifiedSearchResponse? _allResponse;
  bool _isLoadingAll = false;
  bool _hasLoadedAll = false;
  String? _allError;
  SearchCounts _counts = const SearchCounts();

  // Paginated buckets
  final _TabBucket<SearchUserItem> _usersBucket = _TabBucket();
  final _TabBucket<PostModel> _postsBucket = _TabBucket();
  final _TabBucket<PostModel> _reelsBucket = _TabBucket();
  final _TabBucket<PostModel> _photosBucket = _TabBucket();
  final _TabBucket<GroupModel> _groupsBucket = _TabBucket();
  final _TabBucket<SearchHashtagItem> _hashtagsBucket = _TabBucket();

  // In-flight action trackers (keyed by userId / groupId)
  final Set<String> _busyFollowIds = {};
  final Set<String> _busyFriendIds = {};
  final Set<String> _busyGroupIds = {};

  int _tabIndexForType(String rawType) {
    final normalized = rawType.trim().toLowerCase();
    final idx = _tabTypes.indexOf(normalized);
    return idx >= 0 ? idx : 0;
  }

  @override
  void initState() {
    super.initState();
    _currentUserId = getIt<AuthLocalDataSource>().getUserIdSync() ?? '';
    _loadCurrentUserId();

    final initialIdx = _tabIndexForType(widget.initialType);
    _tabController = TabController(
      length: _tabTypes.length,
      vsync: this,
      initialIndex: initialIdx,
    );
    _tabController.addListener(_onTabChanged);

    _searchController = TextEditingController(text: widget.initialQuery.trim());
    _searchFocusNode = FocusNode();
    _activeQuery = widget.initialQuery.trim();

    if (_activeQuery.isNotEmpty) {
      _rememberQuery(_activeQuery);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _executeSearchForCurrentTab(resetAllBuckets: true);
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  Future<void> _loadCurrentUserId() async {
    if (_currentUserId.isNotEmpty) return;
    final id = await getIt<AuthLocalDataSource>().getUserId();
    if (mounted && id != null && id.isNotEmpty) {
      setState(() => _currentUserId = id);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _rememberQuery(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;
    _recentSearches.removeWhere(
      (item) => item.toLowerCase() == clean.toLowerCase(),
    );
    _recentSearches.insert(0, clean);
    if (_recentSearches.length > 8) {
      _recentSearches.removeRange(8, _recentSearches.length);
    }
  }

  void _onSearchInputChanged(String raw) {
    _debounce?.cancel();
    setState(() {
      if (_activeHashtagFilter != null &&
          raw.trim().toLowerCase() != '#${_activeHashtagFilter!.toLowerCase()}') {
        _activeHashtagFilter = null;
      }
    });
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final trimmed = raw.trim();
      if (trimmed == _activeQuery && _hasAnyLoadedForActiveTab()) return;
      _activeQuery = trimmed;
      if (trimmed.isEmpty) {
        _resetAllData();
      } else {
        _rememberQuery(trimmed);
        _executeSearchForCurrentTab(resetAllBuckets: true);
      }
    });
  }

  void _onSearchSubmitted(String raw) {
    _debounce?.cancel();
    final trimmed = raw.trim();
    _activeQuery = trimmed;
    if (trimmed.isEmpty) {
      _resetAllData();
      return;
    }
    _rememberQuery(trimmed);
    _executeSearchForCurrentTab(resetAllBuckets: true);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    if (_activeQuery.isEmpty) {
      setState(() {});
      return;
    }
    if (!_hasAnyLoadedForActiveTab()) {
      _executeSearchForCurrentTab(resetAllBuckets: false);
    } else {
      setState(() {});
    }
  }

  void _switchToTab(int index, {bool forceReload = false}) {
    if (index < 0 || index >= _tabTypes.length) return;
    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }
    if (_activeQuery.isNotEmpty) {
      if (forceReload || !_hasLoadedForIndex(index)) {
        _fetchTabByIndex(index, loadMore: false);
      }
    }
  }

  void _openHashtagPosts(SearchHashtagItem tag) {
    final clean = tag.cleanName;
    if (clean.isEmpty) return;
    _debounce?.cancel();
    final hashQuery = '#$clean';
    setState(() {
      _activeHashtagFilter = clean;
      _activeQuery = hashQuery;
      _searchController.text = hashQuery;
      _searchController.selection = TextSelection.collapsed(
        offset: hashQuery.length,
      );
    });
    _rememberQuery(hashQuery);
    _resetAllBucketsOnly();
    _queryEpoch++;
    if (_tabController.index != 2) {
      _tabController.animateTo(2);
    }
    _fetchTabByIndex(2, loadMore: false);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _activeQuery = '';
    _activeHashtagFilter = null;
    _resetAllData();
    _searchFocusNode.requestFocus();
  }

  void _resetAllBucketsOnly() {
    _allResponse = null;
    _isLoadingAll = false;
    _hasLoadedAll = false;
    _allError = null;
    _usersBucket.reset();
    _postsBucket.reset();
    _reelsBucket.reset();
    _photosBucket.reset();
    _groupsBucket.reset();
    _hashtagsBucket.reset();
  }

  void _resetAllData() {
    _queryEpoch++;
    setState(() {
      _counts = const SearchCounts();
      _resetAllBucketsOnly();
    });
  }

  bool _hasLoadedForIndex(int index) {
    switch (index) {
      case 0:
        return _hasLoadedAll;
      case 1:
        return _usersBucket.hasLoaded;
      case 2:
        return _postsBucket.hasLoaded;
      case 3:
        return _reelsBucket.hasLoaded;
      case 4:
        return _photosBucket.hasLoaded;
      case 5:
        return _groupsBucket.hasLoaded;
      case 6:
        return _hashtagsBucket.hasLoaded;
      default:
        return false;
    }
  }

  bool _hasAnyLoadedForActiveTab() => _hasLoadedForIndex(_tabController.index);

  Future<void> _executeSearchForCurrentTab({
    required bool resetAllBuckets,
  }) async {
    if (resetAllBuckets) {
      _queryEpoch++;
      setState(() {
        _counts = const SearchCounts();
        _resetAllBucketsOnly();
      });
    }
    final activeIdx = _tabController.index;
    await _fetchTabByIndex(activeIdx, loadMore: false);
    // If the user started on a specific tab (e.g. People), also fetch All counts
    // silently in the background so other tab badges populate smoothly.
    if (resetAllBuckets && activeIdx != 0 && _activeQuery.isNotEmpty) {
      unawaited(_fetchAllOverview(silentForBadges: true));
    }
  }

  Future<String?> _getToken() async {
    return getIt<AuthLocalDataSource>().getToken();
  }

  Future<void> _fetchTabByIndex(int index, {required bool loadMore}) async {
    switch (index) {
      case 0:
        await _fetchAllOverview(silentForBadges: false);
        break;
      case 1:
        await _fetchUsers(loadMore: loadMore);
        break;
      case 2:
        await _fetchPostsBucket(_postsBucket, type: 'posts', loadMore: loadMore);
        break;
      case 3:
        await _fetchPostsBucket(_reelsBucket, type: 'reels', loadMore: loadMore);
        break;
      case 4:
        await _fetchPostsBucket(_photosBucket, type: 'photos', loadMore: loadMore);
        break;
      case 5:
        await _fetchGroups(loadMore: loadMore);
        break;
      case 6:
        await _fetchHashtags(loadMore: loadMore);
        break;
    }
  }

  Future<void> _fetchAllOverview({required bool silentForBadges}) async {
    final epoch = _queryEpoch;
    final query = _activeQuery;
    if (!silentForBadges) {
      setState(() {
        _isLoadingAll = true;
        _allError = null;
      });
    }
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().searchUnified(
        accessToken: token,
        query: query,
        limit: 10,
      );
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        _allResponse = res;
        _counts = res.counts;
        _hasLoadedAll = true;
        _isLoadingAll = false;
        _allError = null;
      });
    } catch (e) {
      if (!mounted || epoch != _queryEpoch) return;
      if (!silentForBadges) {
        setState(() {
          _isLoadingAll = false;
          _allError = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _fetchUsers({required bool loadMore}) async {
    final bucket = _usersBucket;
    if (loadMore && (bucket.isLoadingMore || !bucket.hasMore)) return;
    if (!loadMore && bucket.isLoading) return;

    final epoch = _queryEpoch;
    final query = _activeQuery;
    final nextPage = loadMore ? bucket.page + 1 : 1;

    setState(() {
      if (loadMore) {
        bucket.isLoadingMore = true;
      } else {
        bucket.isLoading = true;
        bucket.error = null;
      }
    });

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().searchUsers(
        accessToken: token,
        query: query,
        page: nextPage,
        limit: 15,
      );
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        if (loadMore) {
          final existingIds = bucket.items.map((e) => e.id).toSet();
          bucket.items.addAll(
            res.items.where((u) => !existingIds.contains(u.id)),
          );
        } else {
          bucket.items = List<SearchUserItem>.from(res.items);
        }
        bucket.page = nextPage;
        bucket.total = res.total;
        bucket.hasMore = res.hasMore && res.items.isNotEmpty;
        bucket.hasLoaded = true;
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        bucket.error = null;
        if (res.counts != null) {
          _counts = res.counts!;
        } else if (res.total > _counts.users) {
          _counts = SearchCounts(
            users: res.total,
            posts: _counts.posts,
            reels: _counts.reels,
            photos: _counts.photos,
            groups: _counts.groups,
            hashtags: _counts.hashtags,
            total: _counts.total,
          );
        }
      });
    } catch (e) {
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        if (!loadMore) {
          bucket.error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  Future<void> _fetchPostsBucket(
    _TabBucket<PostModel> bucket, {
    required String type,
    required bool loadMore,
  }) async {
    if (loadMore && (bucket.isLoadingMore || !bucket.hasMore)) return;
    if (!loadMore && bucket.isLoading) return;

    final epoch = _queryEpoch;
    final query = _activeQuery;
    final nextPage = loadMore ? bucket.page + 1 : 1;

    setState(() {
      if (loadMore) {
        bucket.isLoadingMore = true;
      } else {
        bucket.isLoading = true;
        bucket.error = null;
      }
    });

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().searchPosts(
        accessToken: token,
        query: query,
        type: type,
        page: nextPage,
        limit: 15,
      );
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        if (loadMore) {
          final existingIds = bucket.items.map((e) => e.id).toSet();
          bucket.items.addAll(
            res.items.where((p) => !existingIds.contains(p.id)),
          );
        } else {
          bucket.items = List<PostModel>.from(res.items);
        }
        bucket.page = nextPage;
        bucket.total = res.total;
        bucket.hasMore = res.hasMore && res.items.isNotEmpty;
        bucket.hasLoaded = true;
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        bucket.error = null;
        if (res.counts != null) {
          _counts = res.counts!;
        } else if (type == 'reels' && res.total > 0) {
          _counts = SearchCounts(
            users: _counts.users,
            posts: _counts.posts,
            reels: res.total,
            photos: _counts.photos,
            groups: _counts.groups,
            hashtags: _counts.hashtags,
            total: _counts.total,
          );
        } else if (type == 'photos' && res.total > 0) {
          _counts = SearchCounts(
            users: _counts.users,
            posts: _counts.posts,
            reels: _counts.reels,
            photos: res.total,
            groups: _counts.groups,
            hashtags: _counts.hashtags,
            total: _counts.total,
          );
        }
      });
    } catch (e) {
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        if (!loadMore) {
          bucket.error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  Future<void> _fetchGroups({required bool loadMore}) async {
    final bucket = _groupsBucket;
    if (loadMore && (bucket.isLoadingMore || !bucket.hasMore)) return;
    if (!loadMore && bucket.isLoading) return;

    final epoch = _queryEpoch;
    final query = _activeQuery;
    final nextPage = loadMore ? bucket.page + 1 : 1;

    setState(() {
      if (loadMore) {
        bucket.isLoadingMore = true;
      } else {
        bucket.isLoading = true;
        bucket.error = null;
      }
    });

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().searchGroups(
        accessToken: token,
        query: query,
        page: nextPage,
        limit: 15,
      );
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        if (loadMore) {
          final existingIds = bucket.items.map((e) => e.id).toSet();
          bucket.items.addAll(
            res.items.where((g) => !existingIds.contains(g.id)),
          );
        } else {
          bucket.items = List<GroupModel>.from(res.items);
        }
        bucket.page = nextPage;
        bucket.total = res.total;
        bucket.hasMore = res.hasMore && res.items.isNotEmpty;
        bucket.hasLoaded = true;
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        bucket.error = null;
        if (res.counts != null) {
          _counts = res.counts!;
        }
      });
    } catch (e) {
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        if (!loadMore) {
          bucket.error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  Future<void> _fetchHashtags({required bool loadMore}) async {
    final bucket = _hashtagsBucket;
    if (loadMore && (bucket.isLoadingMore || !bucket.hasMore)) return;
    if (!loadMore && bucket.isLoading) return;

    final epoch = _queryEpoch;
    final query = _activeQuery;
    final nextPage = loadMore ? bucket.page + 1 : 1;

    setState(() {
      if (loadMore) {
        bucket.isLoadingMore = true;
      } else {
        bucket.isLoading = true;
        bucket.error = null;
      }
    });

    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again.');
      }
      final res = await getIt<ApiClient>().searchHashtags(
        accessToken: token,
        query: query,
        page: nextPage,
        limit: 15,
      );
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        if (loadMore) {
          final existingNames =
              bucket.items.map((e) => e.cleanName.toLowerCase()).toSet();
          bucket.items.addAll(
            res.items.where(
              (h) => !existingNames.contains(h.cleanName.toLowerCase()),
            ),
          );
        } else {
          bucket.items = List<SearchHashtagItem>.from(res.items);
        }
        bucket.page = nextPage;
        bucket.total = res.total;
        bucket.hasMore = res.hasMore && res.items.isNotEmpty;
        bucket.hasLoaded = true;
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        bucket.error = null;
        if (res.counts != null) {
          _counts = res.counts!;
        }
      });
    } catch (e) {
      if (!mounted || epoch != _queryEpoch) return;
      setState(() {
        bucket.isLoading = false;
        bucket.isLoadingMore = false;
        if (!loadMore) {
          bucket.error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  // ================= USER FOLLOW / CONNECT ACTIONS =================

  void _updateUserEverywhere(
    String userId,
    SearchUserItem Function(SearchUserItem current) updater,
  ) {
    setState(() {
      for (int i = 0; i < _usersBucket.items.length; i++) {
        if (_usersBucket.items[i].id == userId) {
          _usersBucket.items[i] = updater(_usersBucket.items[i]);
        }
      }
      if (_allResponse != null) {
        final updatedUsers = _allResponse!.users
            .map((u) => u.id == userId ? updater(u) : u)
            .toList();
        _allResponse = UnifiedSearchResponse(
          query: _allResponse!.query,
          type: _allResponse!.type,
          users: updatedUsers,
          posts: _allResponse!.posts,
          groups: _allResponse!.groups,
          hashtags: _allResponse!.hashtags,
          counts: _allResponse!.counts,
        );
      }
    });
  }

  Future<void> _toggleFollow(SearchUserItem user) async {
    if (_busyFollowIds.contains(user.id)) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    final wasFollowing = user.isFollowing;
    setState(() => _busyFollowIds.add(user.id));
    _updateUserEverywhere(user.id, (u) => u.copyWith(isFollowing: !wasFollowing));

    try {
      if (wasFollowing) {
        await getIt<ApiClient>().sendUnfollowRequest(token, user.id);
      } else {
        await getIt<ApiClient>().sendFollowRequest(token, user.id);
      }
    } catch (e) {
      if (mounted) {
        _updateUserEverywhere(
          user.id,
          (u) => u.copyWith(isFollowing: wasFollowing),
        );
      }
      Fluttertoast.showToast(
        msg: e is ApiException ? e.message : 'Could not update follow status',
      );
    } finally {
      if (mounted) {
        setState(() => _busyFollowIds.remove(user.id));
      }
    }
  }

  Future<void> _handleConnectAction(
    SearchUserItem user, {
    required String action, // 'send' | 'cancel' | 'accept' | 'decline' | 'unfriend'
  }) async {
    if (_busyFriendIds.contains(user.id)) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    if (action == 'unfriend') {
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Remove Connection?',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: Text(
            'Remove ${user.displayName} from your connections?',
            style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }

    setState(() => _busyFriendIds.add(user.id));
    final targetReqId =
        user.friendRequestId.isNotEmpty ? user.friendRequestId : user.id;

    try {
      if (action == 'send') {
        final res = await getIt<ApiClient>().sendFriendRequest(token, user.id);
        String newReqId = user.friendRequestId;
        if (res is Map) {
          final data = res['data'];
          if (data is Map && data['id'] != null) {
            newReqId = data['id'].toString();
          }
        }
        if (mounted) {
          _updateUserEverywhere(
            user.id,
            (u) => u.copyWith(
              friendshipStatus: 'pending',
              friendRequestDirection: 'sent',
              friendRequestId: newReqId,
              isFollowing: true, // Auto-follow sync
            ),
          );
        }
        Fluttertoast.showToast(msg: 'Connection request sent');
      } else if (action == 'cancel' || action == 'decline' || action == 'unfriend') {
        await getIt<ApiClient>().sendCancleFriendRequest(token, targetReqId);
        if (mounted) {
          _updateUserEverywhere(
            user.id,
            (u) => u.copyWith(
              friendshipStatus: 'none',
              friendRequestDirection: '',
              friendRequestId: '',
            ),
          );
        }
        Fluttertoast.showToast(
          msg: action == 'cancel'
              ? 'Request cancelled'
              : action == 'decline'
                  ? 'Request declined'
                  : 'Connection removed',
        );
      } else if (action == 'accept') {
        await getIt<ApiClient>().sendFriendRequestAccept(
          token,
          targetReqId,
          user.id,
          'PUBLIC',
        );
        if (mounted) {
          _updateUserEverywhere(
            user.id,
            (u) => u.copyWith(
              friendshipStatus: 'accepted',
              friendRequestDirection: '',
              isFollowing: true, // Auto-follow sync
            ),
          );
        }
        Fluttertoast.showToast(msg: 'Connection accepted');
      }
    } on ApiException catch (e) {
      if (e.statusCode == 409 && action == 'send') {
        final msgLower = e.message.toLowerCase();
        final alreadyConnected =
            msgLower.contains('connected') || msgLower.contains('already friend');
        if (mounted) {
          _updateUserEverywhere(
            user.id,
            (u) => u.copyWith(
              friendshipStatus: alreadyConnected ? 'accepted' : 'pending',
              friendRequestDirection: alreadyConnected ? '' : 'sent',
              isFollowing: true,
            ),
          );
        }
        Fluttertoast.showToast(msg: e.message);
      } else {
        Fluttertoast.showToast(msg: e.message);
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Action failed. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busyFriendIds.remove(user.id));
      }
    }
  }

  // ================= GROUP JOIN ACTION =================

  void _updateGroupEverywhere(
    String groupId,
    GroupModel Function(GroupModel current) updater,
  ) {
    setState(() {
      for (int i = 0; i < _groupsBucket.items.length; i++) {
        if (_groupsBucket.items[i].id == groupId) {
          _groupsBucket.items[i] = updater(_groupsBucket.items[i]);
        }
      }
      if (_allResponse != null) {
        final updatedGroups = _allResponse!.groups
            .map((g) => g.id == groupId ? updater(g) : g)
            .toList();
        _allResponse = UnifiedSearchResponse(
          query: _allResponse!.query,
          type: _allResponse!.type,
          users: _allResponse!.users,
          posts: _allResponse!.posts,
          groups: updatedGroups,
          hashtags: _allResponse!.hashtags,
          counts: _allResponse!.counts,
        );
      }
    });
  }

  Future<void> _joinGroup(GroupModel group) async {
    if (_busyGroupIds.contains(group.id)) return;
    final token = await _getToken();
    if (token == null || token.isEmpty) {
      Fluttertoast.showToast(msg: 'Please sign in again');
      return;
    }

    setState(() => _busyGroupIds.add(group.id));
    try {
      await getIt<ApiClient>().joinGroup(token, group.id);
      if (mounted) {
        _updateGroupEverywhere(
          group.id,
          (g) => g.copyWith(
            isMember: true,
            canJoin: false,
            canLeave: !g.isOwner,
            membersCount: g.membersCount + 1,
          ),
        );
        try {
          context.read<GroupBloc>().add(FetchGroupsListEvent());
        } catch (_) {}
      }
      Fluttertoast.showToast(msg: 'Joined ${group.name}');
    } catch (e) {
      Fluttertoast.showToast(
        msg: e is ApiException ? e.message : 'Failed to join group',
      );
    } finally {
      if (mounted) {
        setState(() => _busyGroupIds.remove(group.id));
      }
    }
  }

  // ================= BUILD =================

  int _badgeCountForTab(int index) {
    if (_activeQuery.isEmpty) return 0;
    switch (index) {
      case 0:
        return _counts.total;
      case 1:
        return _counts.users > 0 ? _counts.users : _usersBucket.total;
      case 2:
        return _counts.posts > 0 ? _counts.posts : _postsBucket.total;
      case 3:
        return _counts.reels > 0 ? _counts.reels : _reelsBucket.total;
      case 4:
        return _counts.photos > 0 ? _counts.photos : _photosBucket.total;
      case 5:
        return _counts.groups > 0 ? _counts.groups : _groupsBucket.total;
      case 6:
        return _counts.hashtags > 0 ? _counts.hashtags : _hashtagsBucket.total;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return WebPageFrame(
      maxWidth: 900,
      child: Scaffold(
        backgroundColor: _pageBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _primaryColor,
              size: 21,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.home);
              }
            },
          ),
          title: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _searchFocusNode.hasFocus
                      ? _primaryColor.withValues(alpha: 0.5)
                      : const Color(0xFFE5E7EB),
                ),
              ),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                onChanged: _onSearchInputChanged,
                onSubmitted: _onSearchSubmitted,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: Color(0xFF111827),
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Search people, posts, reels, groups, #tags...',
                  hintStyle: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _primaryColor,
                    size: 21,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF6B7280),
                            size: 19,
                          ),
                          onPressed: _clearSearch,
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: _primaryColor,
                unselectedLabelColor: const Color(0xFF6B7280),
                indicatorColor: _primaryColor,
                indicatorWeight: 2.6,
                dividerColor: Colors.transparent,
                padding: EdgeInsets.symmetric(horizontal: isWide ? 16 : 8),
                labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
                tabs: List.generate(_tabLabels.length, (i) {
                  final count = _badgeCountForTab(i);
                  final isSelected = _tabController.index == i;
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_tabLabels[i]),
                        if (count > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _softPinkBg
                                  : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              formatCompactCount(count),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? _primaryColor
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
        body: _activeQuery.isEmpty
            ? _buildDiscoveryEmptyState()
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(),
                  _buildUsersTab(),
                  _buildPostsTab(),
                  _buildReelsTab(),
                  _buildPhotosTab(),
                  _buildGroupsTab(),
                  _buildHashtagsTab(),
                ],
              ),
      ),
    );
  }

  // ================= EMPTY / DISCOVERY STATE =================

  Widget _buildDiscoveryEmptyState() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_recentSearches.isNotEmpty) ...[
          Row(
            children: [
              const Text(
                'Recent Searches',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _recentSearches.clear()),
                child: const Text(
                  'Clear all',
                  style: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recentSearches.map((term) {
              return Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    _searchController.text = term;
                    _searchController.selection = TextSelection.collapsed(
                      offset: term.length,
                    );
                    _onSearchSubmitted(term);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 15,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          term,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF374151),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            setState(() => _recentSearches.remove(term));
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: _softPinkBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.search_rounded,
                  size: 32,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Search Limlat',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Find people, posts, reels, photos, groups, and trending #hashtags in one place.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _QuickCategoryChip(
                    icon: Icons.people_outline_rounded,
                    label: 'People',
                    onTap: () => _tabController.animateTo(1),
                  ),
                  _QuickCategoryChip(
                    icon: Icons.article_outlined,
                    label: 'Posts',
                    onTap: () => _tabController.animateTo(2),
                  ),
                  _QuickCategoryChip(
                    icon: Icons.play_circle_outline_rounded,
                    label: 'Reels',
                    onTap: () => _tabController.animateTo(3),
                  ),
                  _QuickCategoryChip(
                    icon: Icons.photo_outlined,
                    label: 'Photos',
                    onTap: () => _tabController.animateTo(4),
                  ),
                  _QuickCategoryChip(
                    icon: Icons.groups_outlined,
                    label: 'Groups',
                    onTap: () => _tabController.animateTo(5),
                  ),
                  _QuickCategoryChip(
                    icon: Icons.tag_rounded,
                    label: 'Hashtags',
                    onTap: () => _tabController.animateTo(6),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ================= TAB 0: ALL =================

  Widget _buildAllTab() {
    if (_isLoadingAll && _allResponse == null) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (_allError != null && _allResponse == null) {
      return _buildErrorState(
        message: _allError!,
        onRetry: () => _fetchAllOverview(silentForBadges: false),
      );
    }
    final res = _allResponse;
    if (res == null || res.isEmpty) {
      return _buildNoResultsState('No results found for "$_activeQuery"');
    }

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: () => _fetchAllOverview(silentForBadges: false),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        children: [
          if (res.users.isNotEmpty) ...[
            _buildSectionCard(
              title: 'People',
              count: _counts.users > 0 ? _counts.users : res.users.length,
              icon: Icons.people_alt_outlined,
              onSeeAll: () => _switchToTab(1),
              child: Column(
                children: [
                  for (int i = 0; i < res.users.take(4).length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: Color(0xFFF3F4F6)),
                    _buildUserRow(res.users[i], embedded: true),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (res.hashtags.isNotEmpty) ...[
            _buildSectionCard(
              title: 'Hashtags',
              count: _counts.hashtags > 0 ? _counts.hashtags : res.hashtags.length,
              icon: Icons.tag_rounded,
              onSeeAll: () => _switchToTab(6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: res.hashtags.take(8).map((tag) {
                    return Material(
                      color: _softPinkBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _primaryColor.withValues(alpha: 0.22),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _openHashtagPosts(tag),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tag.displayTag,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: _primaryColor,
                                ),
                              ),
                              if (tag.effectiveCount > 0) ...[
                                const SizedBox(width: 6),
                                Text(
                                  formatCompactCount(tag.effectiveCount),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _primaryColor.withValues(alpha: 0.72),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (res.groups.isNotEmpty) ...[
            _buildSectionCard(
              title: 'Groups',
              count: _counts.groups > 0 ? _counts.groups : res.groups.length,
              icon: Icons.groups_rounded,
              onSeeAll: () => _switchToTab(5),
              child: Column(
                children: [
                  for (int i = 0; i < res.groups.take(4).length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: Color(0xFFF3F4F6)),
                    _buildGroupRow(res.groups[i], embedded: true),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (res.posts.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.article_outlined,
                    size: 19,
                    color: _primaryColor,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Posts',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _softPinkBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      formatCompactCount(
                        _counts.posts > 0 ? _counts.posts : res.posts.length,
                      ),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _primaryColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _switchToTab(2),
                    child: const Text(
                      'See all',
                      style: TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            ...res.posts.map(_buildSafePostCard),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required int count,
    required IconData icon,
    required VoidCallback onSeeAll,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
            child: Row(
              children: [
                Icon(icon, size: 19, color: _primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _softPinkBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    formatCompactCount(count),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _primaryColor,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: _primaryColor,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'See all',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  // ================= TAB 1: PEOPLE =================

  Widget _buildUsersTab() {
    final bucket = _usersBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () => _fetchUsers(loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No people found for "$_activeQuery"');
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchUsers(loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () => _fetchUsers(loadMore: false),
        child: ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: bucket.items.length + (bucket.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index >= bucket.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: _primaryColor,
                    strokeWidth: 2.4,
                  ),
                ),
              );
            }
            return _buildUserRow(bucket.items[index], embedded: false);
          },
        ),
      ),
    );
  }

  Widget _buildUserRow(SearchUserItem user, {required bool embedded}) {
    final isSelf = _currentUserId.isNotEmpty && user.id == _currentUserId;
    final isFollowBusy = _busyFollowIds.contains(user.id);
    final isFriendBusy = _busyFriendIds.contains(user.id);
    final status = user.normalizedFriendshipStatus;
    final direction = user.normalizedDirection;

    String subtitleLine = '';
    if (user.mutualFriendsCount > 0) {
      subtitleLine =
          '${formatCompactCount(user.mutualFriendsCount)} mutual ${user.mutualFriendsCount == 1 ? 'connection' : 'connections'}';
    } else if (user.locationLabel.isNotEmpty) {
      subtitleLine = user.locationLabel;
    } else if (user.bio.isNotEmpty) {
      subtitleLine = user.bio;
    }

    final content = InkWell(
      onTap: () {
        FeedMediaView.pauseAll();
        context.push(AppRoutes.profilePath(user.id));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFFF3F4F6),
                  backgroundImage: user.profilePicture.isNotEmpty
                      ? CachedNetworkImageProvider(user.profilePicture)
                      : null,
                  child: user.profilePicture.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          color: Color(0xFF9CA3AF),
                          size: 26,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                          if (user.isVerified) ...[
                            const SizedBox(width: 4),
                            const VerifiedBadge(size: 16),
                          ],
                        ],
                      ),
                      if (user.username.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          '@${user.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (subtitleLine.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitleLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isSelf)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'You',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ),
              ],
            ),
            if (!isSelf) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Connect / Friend button(s)
                  if (status == 'pending' && direction == 'received') ...[
                    _CompactActionButton(
                      label: 'Accept',
                      icon: Icons.check_rounded,
                      filled: true,
                      busy: isFriendBusy,
                      onTap: () => _handleConnectAction(user, action: 'accept'),
                    ),
                    _CompactActionButton(
                      label: 'Decline',
                      icon: Icons.close_rounded,
                      filled: false,
                      busy: isFriendBusy,
                      onTap: () => _handleConnectAction(user, action: 'decline'),
                    ),
                  ] else if (status == 'pending' && direction == 'sent') ...[
                    _CompactActionButton(
                      label: 'Cancel Request',
                      icon: Icons.schedule_rounded,
                      filled: false,
                      busy: isFriendBusy,
                      onTap: () => _handleConnectAction(user, action: 'cancel'),
                    ),
                  ] else if (status == 'accepted') ...[
                    _CompactActionButton(
                      label: 'Connected',
                      icon: Icons.how_to_reg_rounded,
                      filled: false,
                      accentColor: const Color(0xFF059669),
                      busy: isFriendBusy,
                      onTap: () =>
                          _handleConnectAction(user, action: 'unfriend'),
                    ),
                  ] else ...[
                    _CompactActionButton(
                      label: 'Connect',
                      icon: Icons.person_add_alt_1_rounded,
                      filled: true,
                      busy: isFriendBusy,
                      onTap: () => _handleConnectAction(user, action: 'send'),
                    ),
                  ],

                  // Follow / Following button
                  _CompactActionButton(
                    label: user.isFollowing ? 'Following' : 'Follow',
                    icon: user.isFollowing
                        ? Icons.check_rounded
                        : Icons.add_rounded,
                    filled: false,
                    accentColor: user.isFollowing
                        ? const Color(0xFF374151)
                        : _primaryColor,
                    busy: isFollowBusy,
                    onTap: () => _toggleFollow(user),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    if (embedded) {
      return Material(color: Colors.transparent, child: content);
    }

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }

  // ================= TAB 2: POSTS =================

  Widget _buildPostsTab() {
    final bucket = _postsBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () => _fetchPostsBucket(bucket, type: 'posts', loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No posts found for "$_activeQuery"');
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 260 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchPostsBucket(bucket, type: 'posts', loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () =>
            _fetchPostsBucket(bucket, type: 'posts', loadMore: false),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 10),
          itemCount: bucket.items.length +
              (_activeHashtagFilter != null ? 1 : 0) +
              (bucket.isLoadingMore ? 1 : 0),
          itemBuilder: (context, rawIndex) {
            int index = rawIndex;
            if (_activeHashtagFilter != null) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _softPinkBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _primaryColor.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.tag_rounded,
                          color: _primaryColor,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Showing posts tagged #$_activeHashtagFilter',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            final plain = _activeHashtagFilter!;
                            setState(() {
                              _activeHashtagFilter = null;
                              _searchController.text = plain;
                            });
                            _onSearchSubmitted(plain);
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: _primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              index -= 1;
            }
            if (index >= bucket.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: _primaryColor,
                    strokeWidth: 2.4,
                  ),
                ),
              );
            }
            return _buildSafePostCard(bucket.items[index]);
          },
        ),
      ),
    );
  }

  Widget _buildSafePostCard(PostModel post) {
    final safePost = post.user != null
        ? post
        : post.copyWith(
            user: UserModel(
              id: post.userId,
              fullName: 'User',
              username: '',
            ),
          );
    FeedState feedState = FeedInitial();
    try {
      feedState = context.watch<FeedBloc>().state;
    } catch (_) {}
    return PostCard(
      post: safePost,
      primaryColor: _primaryColor,
      state: feedState,
    );
  }

  // ================= TAB 3: REELS / CLIPS =================

  Widget _buildReelsTab() {
    final bucket = _reelsBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () => _fetchPostsBucket(bucket, type: 'reels', loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No reels found for "$_activeQuery"');
    }

    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 720 ? 3 : 2;

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchPostsBucket(bucket, type: 'reels', loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () =>
            _fetchPostsBucket(bucket, type: 'reels', loadMore: false),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(14),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.65,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildReelGridCard(bucket.items[index]),
                  childCount: bucket.items.length,
                ),
              ),
            ),
            if (bucket.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _primaryColor,
                      strokeWidth: 2.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReelGridCard(PostModel post) {
    final thumbUrl = _extractThumbnailUrl(post);
    final authorName = post.user?.fullName.isNotEmpty == true
        ? post.user!.fullName
        : (post.user?.username ?? 'User');
    final views = post.totalViewCount.round();

    return Material(
      color: const Color(0xFF111827),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          FeedMediaView.pauseAll();
          context.push(AppRoutes.postPath(post.id), extra: {'post': post});
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: thumbUrl,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => _reelFallbackBg(),
              )
            else
              _reelFallbackBg(),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.12),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
            if (views > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        formatCompactCount(views),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (post.caption.isNotEmpty) ...[
                    HashtagText(
                      post.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      enableTap: false,
                      hashtagColor: kDarkBgHashtagColor,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.white24,
                        backgroundImage:
                            (post.user?.profilePicture.isNotEmpty == true)
                                ? CachedNetworkImageProvider(
                                    post.user!.profilePicture,
                                  )
                                : null,
                        child: (post.user?.profilePicture.isEmpty ?? true)
                            ? const Icon(
                                Icons.person,
                                size: 11,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (post.user?.isVerified == true) ...[
                              const SizedBox(width: 3),
                              const VerifiedBadge(size: 13),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reelFallbackBg() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F2937), Color(0xFF374151)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  // ================= TAB 4: PHOTOS =================

  Widget _buildPhotosTab() {
    final bucket = _photosBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () =>
            _fetchPostsBucket(bucket, type: 'photos', loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No photos found for "$_activeQuery"');
    }

    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 720 ? 4 : 3;

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchPostsBucket(bucket, type: 'photos', loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () =>
            _fetchPostsBucket(bucket, type: 'photos', loadMore: false),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(14),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildPhotoGridCard(bucket.items[index]),
                  childCount: bucket.items.length,
                ),
              ),
            ),
            if (bucket.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _primaryColor,
                      strokeWidth: 2.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoGridCard(PostModel post) {
    final imageUrl = _extractImageUrl(post);
    final isMulti = post.media.length > 1;

    return Material(
      color: const Color(0xFFE5E7EB),
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          FeedMediaView.pauseAll();
          context.push(AppRoutes.postPath(post.id), extra: {'post': post});
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                memCacheWidth: 400,
                errorWidget: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined,
                  color: Color(0xFF9CA3AF),
                ),
              )
            else
              const Icon(
                Icons.photo_outlined,
                color: Color(0xFF9CA3AF),
                size: 28,
              ),
            if (isMulti)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.collections_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${post.media.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _extractImageUrl(PostModel post) {
    for (final m in post.media) {
      if (m.mediaType != 'video' && m.url.isNotEmpty) return m.url;
    }
    for (final m in post.media) {
      final thumb = m.thumbnailUrl ?? '';
      if (thumb.isNotEmpty) return thumb;
      if (m.url.isNotEmpty) return m.url;
    }
    return '';
  }

  String _extractThumbnailUrl(PostModel post) {
    for (final m in post.media) {
      final thumb = m.thumbnailUrl ?? '';
      if (thumb.isNotEmpty) return thumb;
    }
    for (final m in post.media) {
      if (m.mediaType != 'video' && m.url.isNotEmpty) return m.url;
    }
    return '';
  }

  // ================= TAB 5: GROUPS =================

  Widget _buildGroupsTab() {
    final bucket = _groupsBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () => _fetchGroups(loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No groups found for "$_activeQuery"');
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchGroups(loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () => _fetchGroups(loadMore: false),
        child: ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: bucket.items.length + (bucket.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index >= bucket.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: _primaryColor,
                    strokeWidth: 2.4,
                  ),
                ),
              );
            }
            return _buildGroupRow(bucket.items[index], embedded: false);
          },
        ),
      ),
    );
  }

  Widget _buildGroupRow(GroupModel group, {required bool embedded}) {
    final isBusy = _busyGroupIds.contains(group.id);
    final imageUrl = group.avatarUrl.isNotEmpty
        ? group.avatarUrl
        : group.coverPhotoUrl;
    final isPrivate = group.privacyLevel.toUpperCase() == 'PRIVATE';

    final content = InkWell(
      onTap: () {
        context.push(
          AppRoutes.groupPath(group.id),
          extra: {'group': group},
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 54,
                height: 54,
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _groupFallbackAvatar(),
                      )
                    : _groupFallbackAvatar(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name.isNotEmpty ? group.name : 'Group',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        isPrivate ? Icons.lock_outline : Icons.public_rounded,
                        size: 13,
                        color: const Color(0xFF6B7280),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPrivate ? 'Private' : 'Public',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Text(
                        ' • ',
                        style: TextStyle(color: Color(0xFF9CA3AF)),
                      ),
                      Flexible(
                        child: Text(
                          '${formatCompactCount(group.membersCount)} ${group.membersCount == 1 ? 'member' : 'members'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (group.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      group.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (group.isUserOwner)
              _GroupStatusPill(
                label: 'Owner',
                bgColor: _softPinkBg,
                fgColor: _primaryColor,
              )
            else if (group.isMember)
              const _GroupStatusPill(
                label: 'Joined',
                bgColor: Color(0xFFECFDF5),
                fgColor: Color(0xFF059669),
              )
            else if (group.canJoin)
              _CompactActionButton(
                label: 'Join',
                icon: Icons.add_rounded,
                filled: true,
                busy: isBusy,
                onTap: () => _joinGroup(group),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9CA3AF),
              ),
          ],
        ),
      ),
    );

    if (embedded) {
      return Material(color: Colors.transparent, child: content);
    }

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }

  Widget _groupFallbackAvatar() {
    return Container(
      color: _softPinkBg,
      child: const Icon(
        Icons.groups_rounded,
        color: _primaryColor,
        size: 26,
      ),
    );
  }

  // ================= TAB 6: HASHTAGS =================

  Widget _buildHashtagsTab() {
    final bucket = _hashtagsBucket;
    if (bucket.isLoading && bucket.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (bucket.error != null && bucket.items.isEmpty) {
      return _buildErrorState(
        message: bucket.error!,
        onRetry: () => _fetchHashtags(loadMore: false),
      );
    }
    if (bucket.hasLoaded && bucket.items.isEmpty) {
      return _buildNoResultsState('No hashtags found for "$_activeQuery"');
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240 &&
            bucket.hasMore &&
            !bucket.isLoadingMore) {
          _fetchHashtags(loadMore: true);
        }
        return false;
      },
      child: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () => _fetchHashtags(loadMore: false),
        child: ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: bucket.items.length + (bucket.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index >= bucket.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: CircularProgressIndicator(
                    color: _primaryColor,
                    strokeWidth: 2.4,
                  ),
                ),
              );
            }
            final tag = bucket.items[index];
            return Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openHashtagPosts(tag),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _softPinkBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.tag_rounded,
                          color: _primaryColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tag.displayTag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatCompactCount(tag.effectiveCount)} ${tag.effectiveCount == 1 ? 'post' : 'posts'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF9CA3AF),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ================= SHARED EMPTY / ERROR STATES =================

  Widget _buildNoResultsState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 30,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try a different keyword or switch to another tab.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF4B5563),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickCategoryChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF9FAFB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: const Color(0xFFF50083)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final bool busy;
  final Color? accentColor;
  final VoidCallback onTap;

  const _CompactActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    this.busy = false,
    this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFF50083);
    final accent = accentColor ?? primary;

    return Material(
      color: filled ? accent : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: filled
            ? BorderSide.none
            : BorderSide(color: accent.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: filled ? Colors.white : accent,
                  ),
                )
              else
                Icon(
                  icon,
                  size: 15,
                  color: filled ? Colors.white : accent,
                ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: filled ? Colors.white : accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupStatusPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _GroupStatusPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );
  }
}
