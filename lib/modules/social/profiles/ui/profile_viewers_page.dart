import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_views_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';
import 'package:limlit_new/shared/widgets/verified_badge.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class ProfileViewersPage extends StatefulWidget {
  final String profileId;
  final String userName;

  const ProfileViewersPage({
    super.key,
    required this.profileId,
    this.userName = '',
  });

  @override
  State<ProfileViewersPage> createState() => _ProfileViewersPageState();
}

class _ProfileViewersPageState extends State<ProfileViewersPage> {
  static const Color _primaryColor = Color(0xFFF50083);
  bool _isLoading = true;
  String? _error;
  bool _isForbidden = false;
  bool _isNotFound = false;
  ProfileViewsResponse? _viewsData;
  ProfileViewStats? _statsData;

  @override
  void initState() {
    super.initState();
    _fetchViewers();
  }

  Future<void> _fetchViewers() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
        _isForbidden = false;
        _isNotFound = false;
      });
    }
    try {
      final repo = getIt<ProfileRepository>();
      ApiException? statsCriticalError;

      final results = await Future.wait<dynamic>([
        repo.getProfileViews(widget.profileId),
        repo
            .getProfileViewStats(widget.profileId)
            .then<ProfileViewStats?>((s) => s)
            .catchError((Object e) {
              if (e is ApiException &&
                  (e.statusCode == 404 || e.statusCode == 403)) {
                statsCriticalError = e;
              }
              return null;
            }),
      ]);

      if (statsCriticalError != null && statsCriticalError!.statusCode == 404) {
        throw statsCriticalError!;
      }

      final viewsResult = results[0] as ProfileViewsResponse;
      final ProfileViewStats? stats =
          statsCriticalError == null ? results[1] as ProfileViewStats? : null;

      if (mounted) {
        setState(() {
          _viewsData = viewsResult;
          _statsData = stats;
          _isLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isForbidden = e.statusCode == 403;
          _isNotFound = e.statusCode == 404;
          _error = e.statusCode == 404
              ? 'Profile not found'
              : e.statusCode == 403
                  ? 'Only the profile owner can view profile viewers.'
                  : (e.message.isNotEmpty
                      ? e.message
                      : 'Failed to load profile viewers.');
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load profile viewers.';
          _isLoading = false;
        });
      }
    }
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final parsed = DateTime.parse(raw.replaceFirst(' ', 'T'));
      return DateFormat('MMM d, yyyy • h:mm a').format(parsed.toLocal());
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebPageFrame(
      maxWidth: 700,
      child: Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: _primaryColor,
            size: 22,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.userName.isNotEmpty
              ? '${widget.userName} • Viewers'
              : 'Profile Viewers',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _primaryColor),
            )
          : _error != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _fetchViewers,
                  color: _primaryColor,
                  child: Column(
                    children: [
                      _buildSummaryBanner(),
                      Expanded(
                        child: (_viewsData?.viewers.isEmpty ?? true)
                            ? _buildEmptyState()
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  14,
                                  14,
                                  24,
                                ),
                                itemCount: _viewsData!.viewers.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final viewer = _viewsData!.viewers[index];
                                  return _buildViewerCard(viewer);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
    ),
    );
  }

  Widget _buildErrorState() {
    final hideRetry = _isForbidden || _isNotFound;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _isForbidden
                    ? const Color(0xFFFFF0F6)
                    : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isForbidden
                    ? Icons.lock_outline_rounded
                    : _isNotFound
                        ? Icons.person_off_outlined
                        : Icons.error_outline_rounded,
                color: _isForbidden ? _primaryColor : Colors.grey[600],
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!hideRetry) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchViewers,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 11,
                  ),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 90),
        Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.visibility_outlined,
                color: _primaryColor,
                size: 32,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No profile viewers yet',
              style: TextStyle(
                color: Color(0xFF1F2937),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'When people visit this profile, they will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryBanner() {
    final total = _statsData?.totalViews ?? _viewsData?.totalViewCount ?? 0;
    final unique = _statsData?.uniqueUsers ?? _viewsData?.uniqueViewers ?? 0;
    final guestViews = _statsData?.guestViews ?? 0;
    final manualViews = _statsData?.manualViews ?? 0;
    final recentViewAt = _statsData?.mostRecentViewAt;
    final recentLabel = recentViewAt != null
        ? DateFormat('MMM d, yyyy • h:mm a').format(recentViewAt)
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF0F6), Color(0xFFFFF8FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _primaryColor.withValues(alpha: 0.14)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatTile(
                    'Total Views',
                    total.toString(),
                    Icons.visibility_outlined,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: _primaryColor.withValues(alpha: 0.16),
                ),
                Expanded(
                  child: _buildStatTile(
                    'Unique Users',
                    unique.toString(),
                    Icons.people_outline_rounded,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: _primaryColor.withValues(alpha: 0.16),
                ),
                Expanded(
                  child: _buildStatTile(
                    'Guest Views',
                    guestViews.toString(),
                    Icons.person_outline_rounded,
                  ),
                ),
              ],
            ),
            if (recentLabel != null || manualViews > 0) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: _primaryColor.withValues(alpha: 0.12)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (recentLabel != null)
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Last viewed: $recentLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  if (manualViews > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '+$manualViews boost',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _primaryColor, size: 19),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildViewerAvatar(ProfileViewer viewer) {
    final showNetworkImage =
        viewer.profilePicture.isNotEmpty &&
        !viewer.isGuest &&
        !viewer.manualAdded;

    if (showNetworkImage) {
      return ClipOval(
        child: SizedBox(
          width: 48,
          height: 48,
          child: CachedNetworkImage(
            imageUrl: viewer.profilePicture,
            memCacheWidth: 160,
            fit: BoxFit.cover,
            placeholder: (_, __) => _defaultAvatarCircle(isGuest: false),
            errorWidget: (_, __, ___) => _defaultAvatarCircle(isGuest: false),
          ),
        ),
      );
    }

    return _defaultAvatarCircle(isGuest: viewer.isGuest || viewer.manualAdded);
  }

  Widget _defaultAvatarCircle({required bool isGuest}) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: isGuest
          ? const Color(0xFFF3F4F6)
          : const Color(0xFFFFF0F6),
      child: Icon(
        isGuest ? Icons.person_outline_rounded : Icons.person_rounded,
        color: isGuest ? Colors.grey[500] : _primaryColor,
        size: 24,
      ),
    );
  }

  Widget _buildViewerCard(ProfileViewer viewer) {
    final canOpenProfile = viewer.canOpenProfile;
    final formattedDate = _formatDate(viewer.lastViewedAt);
    final viewSummary =
        'Viewed ${viewer.viewCount} ${viewer.viewCount == 1 ? 'time' : 'times'}'
        '${formattedDate.isNotEmpty ? ' • $formattedDate' : ''}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canOpenProfile
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfilePage(userId: viewer.viewerId),
                  ),
                );
              }
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF4)),
          ),
          child: Row(
            children: [
              _buildViewerAvatar(viewer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            viewer.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (viewer.isVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBadge(size: 16),
                        ],
                        if (viewer.isGuest) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Guest',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (viewer.username.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '@${viewer.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      viewSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              if (canOpenProfile) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey[400],
                  size: 22,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
