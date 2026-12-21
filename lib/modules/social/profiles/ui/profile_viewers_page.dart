import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_views_model.dart';
import 'package:limlit_new/modules/social/profiles/domain/profile_repository.dart';
import 'package:limlit_new/modules/social/profiles/ui/profile_page.dart';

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
  final Color _primaryColor = const Color(0xFFE91E63);
  bool _isLoading = true;
  String? _error;
  ProfileViewsResponse? _viewsData;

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
      });
    }
    try {
      final repo = getIt<ProfileRepository>();
      final result = await repo.getProfileViews(widget.profileId);
      if (mounted) {
        setState(() {
          _viewsData = result;
          _isLoading = false;
        });
      }
    } catch (e) {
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.userName.isNotEmpty ? '${widget.userName} • Viewers' : 'Profile Viewers',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, style: const TextStyle(color: Colors.black54)),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchViewers,
                          style: ElevatedButton.styleFrom(backgroundColor: _primaryColor),
                          child: const Text('Retry', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchViewers,
                  color: _primaryColor,
                  child: Column(
                    children: [
                      _buildSummaryBanner(),
                      Expanded(
                        child: (_viewsData?.viewers.isEmpty ?? true)
                            ? ListView(
                                children: const [
                                  SizedBox(height: 120),
                                  Center(
                                    child: Text(
                                      'No profile viewers yet.',
                                      style: TextStyle(color: Colors.black54, fontSize: 15),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                itemCount: _viewsData!.viewers.length,
                                separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                                itemBuilder: (context, index) {
                                  final viewer = _viewsData!.viewers[index];
                                  return _buildViewerTile(viewer);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummaryBanner() {
    final total = _viewsData?.totalViewCount ?? 0;
    final unique = _viewsData?.uniqueViewers ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF0F5),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatChip('Total Views', total.toString(), Icons.visibility_outlined),
          Container(width: 1, height: 32, color: Colors.pink.withValues(alpha: 0.2)),
          _buildStatChip('Unique Viewers', unique.toString(), Icons.people_outline),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _primaryColor, size: 22),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildViewerTile(ProfileViewer viewer) {
    final canOpenProfile = viewer.viewerId.isNotEmpty && !viewer.isGuest;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: Colors.pink[100],
        backgroundImage: viewer.profilePicture.isNotEmpty
            ? CachedNetworkImageProvider(viewer.profilePicture, maxWidth: 160)
            : null,
        child: viewer.profilePicture.isEmpty
            ? Icon(Icons.person, color: _primaryColor)
            : null,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              viewer.fullName,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (viewer.isGuest) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('Guest', style: TextStyle(fontSize: 10, color: Colors.black54)),
            ),
          ],
        ],
      ),
      subtitle: Text(
        'Viewed ${viewer.viewCount} ${viewer.viewCount == 1 ? 'time' : 'times'}'
        '${viewer.lastViewedAt.isNotEmpty ? ' • ${_formatDate(viewer.lastViewedAt)}' : ''}',
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
      trailing: canOpenProfile
          ? const Icon(Icons.chevron_right, color: Colors.black38)
          : null,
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
    );
  }
}
