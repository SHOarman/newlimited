import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/feed/bloc/feed_block.dart';
import 'package:limlit_new/modules/social/moderation/block/data/model/blocked_user.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class BlockedUsersPage extends StatefulWidget {
  const BlockedUsersPage({super.key});

  @override
  State<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<BlockedUsersPage> {
  static const Color _primaryColor = Color(0xFFF50083);

  bool _isLoading = true;
  String? _errorMessage;
  List<BlockedUser> _blockedUsers = [];
  final Set<String> _unblockingIds = {};
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchBlockedUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showNotice(String message, {bool isError = false}) {
    try {
      Fluttertoast.showToast(msg: message);
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _fetchBlockedUsers({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Please sign in again to view blocked users.';
          });
        }
        return;
      }
      final users = await getIt<ApiClient>().getBlockedUsers(token);
      if (mounted) {
        setState(() {
          _blockedUsers = users;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.message.isNotEmpty
              ? e.message
              : 'Failed to load blocked users.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not load blocked users. Please try again.';
        });
      }
    }
  }

  Future<void> _handleUnblock(BlockedUser user) async {
    if (_unblockingIds.contains(user.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Unblock ${user.fullName}?',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        content: Text(
          '${user.fullName} will be able to view your profile and public posts again. Previous connections and follows are not restored automatically.',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: Color(0xFF4B5563),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF4B5563)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text(
              'Unblock',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final token = await getIt<AuthLocalDataSource>().getToken();
    if (token == null || token.isEmpty) {
      _showNotice('Please sign in again.', isError: true);
      return;
    }

    setState(() => _unblockingIds.add(user.id));

    try {
      await getIt<ApiClient>().unblockUser(token, user.id);
      ProfileBloc.clearCache();
      FeedBloc.syncUserUnblocked(user.id);
      if (mounted) {
        setState(() {
          _unblockingIds.remove(user.id);
          _blockedUsers.removeWhere((item) => item.id == user.id);
        });
      }
      _showNotice('User unblocked');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _unblockingIds.remove(user.id));
      }
      if (e.statusCode == 404) {
        _showNotice('User is no longer in your blocked list');
        _fetchBlockedUsers(showSpinner: false);
      } else {
        _showNotice(
          e.message.isNotEmpty ? e.message : 'Failed to unblock user',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _unblockingIds.remove(user.id));
      }
      _showNotice('Could not unblock user. Please try again.', isError: true);
    }
  }

  List<BlockedUser> get _filteredUsers {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _blockedUsers;
    return _blockedUsers.where((u) {
      return u.fullName.toLowerCase().contains(q) ||
          u.username.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleUsers = _filteredUsers;

    return WebPageFrame(
      maxWidth: 720,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _primaryColor,
              size: 22,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.settings);
              }
            },
          ),
          title: const Text(
            'Blocked Users',
            style: TextStyle(
              color: Color(0xFF111827),
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFF4B5563),
              ),
              onPressed: _isLoading ? null : () => _fetchBlockedUsers(),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _primaryColor),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : _blockedUsers.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        color: _primaryColor,
                        onRefresh: () => _fetchBlockedUsers(showSpinner: false),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            // Summary + Search Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_blockedUsers.length} blocked ${_blockedUsers.length == 1 ? 'account' : 'accounts'}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4B5563),
                                  ),
                                ),
                                const Text(
                                  'Blocked users cannot see your profile',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                            if (_blockedUsers.length >= 4) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _searchCtrl,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                decoration: InputDecoration(
                                  hintText: 'Search blocked users...',
                                  hintStyle: const TextStyle(fontSize: 13.5),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    size: 19,
                                    color: Color(0xFF6B7280),
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 17,
                                          ),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        )
                                      : null,
                                  filled: true,
                                  fillColor: Colors.white,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFE5E7EB),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFE5E7EB),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        const BorderSide(color: _primaryColor),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (visibleUsers.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: Text(
                                    'No blocked users match "$_searchQuery".',
                                    style: const TextStyle(
                                      color: Color(0xFF6B7280),
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ...visibleUsers.map(_buildBlockedUserCard),
                          ],
                        ),
                      ),
      ),
    );
  }

  Widget _buildBlockedUserCard(BlockedUser user) {
    final isUnblocking = _unblockingIds.contains(user.id);
    final hasAvatar = user.avatarUrl != null && user.avatarUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFF3F4F6),
                backgroundImage:
                    hasAvatar ? CachedNetworkImageProvider(user.avatarUrl!) : null,
                child: !hasAvatar
                    ? Text(
                        user.fullName.isNotEmpty
                            ? user.fullName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6B7280),
                        ),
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
                            user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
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
                      const SizedBox(height: 2),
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
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: isUnblocking ? null : () => _handleUnblock(user),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  backgroundColor: const Color(0xFFFFF0F6),
                  side: BorderSide(color: _primaryColor.withValues(alpha: 0.35)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: isUnblocking
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _primaryColor,
                        ),
                      )
                    : const Text(
                        'Unblock',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: () => _fetchBlockedUsers(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 72),
        children: [
          Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F6),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _primaryColor.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(
                Icons.block_rounded,
                size: 36,
                color: _primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'No blocked users',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Users you block won\'t be able to find your profile, posts, or stories. You can manage or unblock them here anytime.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _fetchBlockedUsers(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
