import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/albums/data/model/album_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';

class ProfileAlbumTab extends StatefulWidget {
  final String userId;
  final bool isOwnProfile;
  final ScrollPhysics? physics;

  const ProfileAlbumTab({
    super.key,
    required this.userId,
    required this.isOwnProfile,
    this.physics,
  });

  @override
  State<ProfileAlbumTab> createState() => _ProfileAlbumTabState();
}

class _ProfileAlbumTabState extends State<ProfileAlbumTab> {
  bool _isLoading = true;
  String? _errorMessage;
  List<AlbumModel> _albums = [];

  @override
  void initState() {
    super.initState();
    _fetchAlbums();
  }

  Future<void> _fetchAlbums() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Authentication required";
        });
        return;
      }

      final response = await getIt<ApiClient>().getUserAlbums(token, widget.userId);
      final List<dynamic> data = response['data'] ?? [];
      final albums = data.map((json) => AlbumModel.fromJson(json as Map<String, dynamic>)).toList();

      if (mounted) {
        setState(() {
          _albums = albums;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Failed to load albums: $e";
        });
      }
    }
  }

  void _showCreateAlbumDialog() {
    showDialog<AlbumModel>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const _CreateAlbumDialog(),
    ).then((createdAlbum) {
      if (createdAlbum != null && mounted) {
        setState(() {
          _albums = [
            createdAlbum,
            ..._albums.where((a) => a.id != createdAlbum.id),
          ];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF059669),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Text('Album "${createdAlbum.title}" created!'),
          ),
        );
        _fetchAlbums();
      }
    });
  }

  void _openAlbumDetails(AlbumModel album) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _AlbumDetailsPage(album: album),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(color: Color(0xfff50083)),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _fetchAlbums,
                icon: const Icon(Icons.refresh),
                label: const Text("Try Again"),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xfff50083),
      onRefresh: _fetchAlbums,
      child: SingleChildScrollView(
        physics: widget.physics ?? const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Albums (${_albums.length})",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (widget.isOwnProfile)
                  ElevatedButton.icon(
                    onPressed: _showCreateAlbumDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xfff50083),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("New Album", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_albums.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48.0),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.photo_album_outlined, size: 54, color: Colors.grey[400]),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "No albums created yet",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.isOwnProfile
                            ? "Organize your favorite photos and memories into albums!"
                            : "This user hasn't created any albums yet.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                      ),
                      if (widget.isOwnProfile) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _showCreateAlbumDialog,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xfff50083),
                            side: const BorderSide(color: Color(0xfff50083)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                          label: const Text("Create Album"),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _albums.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  final album = _albums[index];
                  return _buildAlbumCard(album);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumCard(AlbumModel album) {
    return InkWell(
      onTap: () => _openAlbumDetails(album),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (album.coverUrl != null && album.coverUrl!.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: album.coverUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey[200]),
                      errorWidget: (_, __, ___) => _buildPlaceholder(),
                    )
                  else
                    _buildPlaceholder(),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo_library, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            "${album.totalMediaCount}",
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    album.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    album.description.isNotEmpty ? album.description : "Album",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[100],
      child: Center(
        child: Icon(Icons.photo_album, size: 40, color: Colors.grey[400]),
      ),
    );
  }
}

class _AlbumDetailsPage extends StatefulWidget {
  final AlbumModel album;

  const _AlbumDetailsPage({required this.album});

  @override
  State<_AlbumDetailsPage> createState() => _AlbumDetailsPageState();
}

class _AlbumDetailsPageState extends State<_AlbumDetailsPage> {
  bool _isLoading = true;
  bool _isOwnAlbum = false;
  AlbumModel? _fullAlbum;

  @override
  void initState() {
    super.initState();
    _loadAlbumDetails();
  }

  Future<void> _loadAlbumDetails() async {
    try {
      final authDs = getIt<AuthLocalDataSource>();
      final token = await authDs.getToken();
      final currentUserId = await authDs.getUserId();
      if (token != null) {
        final res = await getIt<ApiClient>().getAlbumDetails(token, widget.album.id);
        final rawData = res['data'];
        final Map<String, dynamic> albumJson = Map<String, dynamic>.from(
          (rawData is Map && rawData['album'] is Map)
              ? rawData['album'] as Map
              : (rawData is Map ? rawData : {}),
        );
        if (albumJson['album_media'] == null &&
            rawData is Map &&
            rawData['album_media'] is List) {
          albumJson['album_media'] = rawData['album_media'];
        }
        if (albumJson['media'] == null && rawData is Map && rawData['media'] is List) {
          albumJson['media'] = rawData['media'];
        }
        final parsed = AlbumModel.fromJson(albumJson);
        final ownerId = parsed.userId.isNotEmpty ? parsed.userId : widget.album.userId;
        if (mounted) {
          setState(() {
            _fullAlbum = parsed;
            _isOwnAlbum = currentUserId != null &&
                ownerId.isNotEmpty &&
                ownerId == currentUserId;
            _isLoading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openAddMediaSheet() async {
    final authDs = getIt<AuthLocalDataSource>();
    final token = await authDs.getToken();
    final userId = await authDs.getUserId();
    if (token == null || userId == null || !mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => _AddAlbumMediaSheet(
        accessToken: token,
        userId: userId,
        albumId: widget.album.id,
        onAdded: _loadAlbumDetails,
      ),
    );
  }

  Future<void> _openAddPostSheet() async {
    final authDs = getIt<AuthLocalDataSource>();
    final token = await authDs.getToken();
    final userId = await authDs.getUserId();
    if (token == null || userId == null || !mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => _AddAlbumPostSheet(
        accessToken: token,
        userId: userId,
        albumId: widget.album.id,
        onAdded: _loadAlbumDetails,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final album = _fullAlbum ?? widget.album;
    final mediaList = album.media;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              album.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            if (album.username != null && album.username!.isNotEmpty)
              Text(
                '@${album.username}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [
          if (_isOwnAlbum) ...[
            IconButton(
              icon: const Icon(Icons.post_add_outlined, color: Color(0xfff50083)),
              tooltip: 'Add Post',
              onPressed: _openAddPostSheet,
            ),
            IconButton(
              icon: const Icon(Icons.add_photo_alternate_outlined, color: Color(0xfff50083)),
              tooltip: 'Add Media',
              onPressed: _openAddMediaSheet,
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xfff50083)))
          : mediaList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_library_outlined, size: 60, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      const Text("This album has no photos yet", style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: mediaList.length,
                  itemBuilder: (context, idx) {
                    final media = mediaList[idx];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CachedNetworkImage(
                        imageUrl: media.mediaUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: Colors.grey[200]),
                        errorWidget: (_, __, ___) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image)),
                      ),
                    );
                  },
                ),
    );
  }
}

class _AddAlbumMediaSheet extends StatefulWidget {
  final String accessToken;
  final String userId;
  final String albumId;
  final VoidCallback onAdded;

  const _AddAlbumMediaSheet({
    required this.accessToken,
    required this.userId,
    required this.albumId,
    required this.onAdded,
  });

  @override
  State<_AddAlbumMediaSheet> createState() => _AddAlbumMediaSheetState();
}

class _AddAlbumMediaSheetState extends State<_AddAlbumMediaSheet> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  List<MediaModel> _availableMedia = [];
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadUserMedia();
  }

  Future<void> _loadUserMedia() async {
    try {
      final res = await getIt<ApiClient>().getUserPosts(
        accessToken: widget.accessToken,
        userId: widget.userId,
        page: 1,
        limit: 50,
      );
      final List<MediaModel> items = [];
      if (res is List<PostModel>) {
        for (final post in res) {
          for (final m in post.media) {
            if (m.id.isNotEmpty) items.add(m);
          }
        }
      }
      if (mounted) {
        setState(() {
          _availableMedia = items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_selectedIds.isEmpty || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await getIt<ApiClient>().addMediaToAlbum(
        accessToken: widget.accessToken,
        albumId: widget.albumId,
        mediaIds: _selectedIds.toList(),
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onAdded();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Media added to album successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add media: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.65,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Media to Add',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ElevatedButton(
                  onPressed: _selectedIds.isEmpty || _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xfff50083),
                    foregroundColor: Colors.white,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Add (${_selectedIds.length})'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xfff50083)))
                : _availableMedia.isEmpty
                    ? const Center(
                        child: Text('No post media available to add.', style: TextStyle(color: Colors.grey)),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                        ),
                        itemCount: _availableMedia.length,
                        itemBuilder: (context, idx) {
                          final media = _availableMedia[idx];
                          final isSelected = _selectedIds.contains(media.id);
                          final thumb = (media.thumbnailUrl != null && media.thumbnailUrl!.isNotEmpty)
                              ? media.thumbnailUrl!
                              : media.url;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(media.id);
                                } else {
                                  _selectedIds.add(media.id);
                                }
                              });
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: CachedNetworkImage(
                                    imageUrl: thumb,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(color: Colors.grey[200]),
                                    errorWidget: (_, __, ___) =>
                                        Container(color: Colors.grey[200], child: const Icon(Icons.broken_image)),
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: isSelected ? const Color(0xfff50083) : Colors.black45,
                                    child: Icon(
                                      isSelected ? Icons.check : Icons.add,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _AddAlbumPostSheet extends StatefulWidget {
  final String accessToken;
  final String userId;
  final String albumId;
  final VoidCallback onAdded;

  const _AddAlbumPostSheet({
    required this.accessToken,
    required this.userId,
    required this.albumId,
    required this.onAdded,
  });

  @override
  State<_AddAlbumPostSheet> createState() => _AddAlbumPostSheetState();
}

class _AddAlbumPostSheetState extends State<_AddAlbumPostSheet> {
  bool _isLoading = true;
  String? _submittingPostId;
  List<PostModel> _posts = [];

  @override
  void initState() {
    super.initState();
    _loadUserPosts();
  }

  Future<void> _loadUserPosts() async {
    try {
      final res = await getIt<ApiClient>().getUserPosts(
        accessToken: widget.accessToken,
        userId: widget.userId,
        page: 1,
        limit: 50,
      );
      if (mounted) {
        setState(() {
          _posts = res is List<PostModel> ? res : [];
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addPost(PostModel post) async {
    if (_submittingPostId != null || post.id.isEmpty) return;
    setState(() => _submittingPostId = post.id);
    try {
      await getIt<ApiClient>().addPostToAlbum(
        accessToken: widget.accessToken,
        albumId: widget.albumId,
        postId: post.id,
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onAdded();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post added to album successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submittingPostId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add post: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.65,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Select Post to Add',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xfff50083)))
                : _posts.isEmpty
                    ? const Center(
                        child: Text('No posts available to add.', style: TextStyle(color: Colors.grey)),
                      )
                    : ListView.separated(
                        itemCount: _posts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final post = _posts[idx];
                          final isBusy = _submittingPostId == post.id;
                          final title = post.caption.trim().isNotEmpty
                              ? post.caption.trim()
                              : 'Post (${post.type})';
                          final thumbUrl = post.media.isNotEmpty
                              ? ((post.media.first.thumbnailUrl != null && post.media.first.thumbnailUrl!.isNotEmpty)
                                  ? post.media.first.thumbnailUrl!
                                  : post.media.first.url)
                              : '';

                          return ListTile(
                            leading: thumbUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: CachedNetworkImage(
                                      imageUrl: thumbUrl,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => const Icon(Icons.article_outlined),
                                    ),
                                  )
                                : const Icon(Icons.article_outlined),
                            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${post.media.length} media item(s)', style: const TextStyle(fontSize: 12)),
                            trailing: isBusy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xfff50083)),
                                  )
                                : const Icon(Icons.add_circle_outline, color: Color(0xfff50083)),
                            onTap: isBusy ? null : () => _addPost(post),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _CreateAlbumDialog extends StatefulWidget {
  const _CreateAlbumDialog();

  @override
  State<_CreateAlbumDialog> createState() => _CreateAlbumDialogState();
}

class _CreateAlbumDialogState extends State<_CreateAlbumDialog> {
  static const Color _primaryColor = Color(0xfff50083);

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _visibility = 'public';
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_onTitleChanged);
  }

  void _onTitleChanged() {
    if (mounted) {
      setState(() {
        if (_errorText != null && _titleController.text.trim().isNotEmpty) {
          _errorText = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Please enter an album title');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Authentication required');
      }

      final response = await getIt<ApiClient>().createAlbum(
        accessToken: token,
        title: title,
        description: _descController.text.trim(),
        visibility: _visibility,
      );

      final rawData = response['data'];
      final AlbumModel createdAlbum = rawData is Map
          ? AlbumModel.fromJson(Map<String, dynamic>.from(rawData))
          : AlbumModel(
              id: '',
              userId: '',
              title: title,
              description: _descController.text.trim(),
              visibility: _visibility,
              media: const [],
            );

      if (mounted) {
        Navigator.of(context).pop(createdAlbum);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorText = e.message.isNotEmpty
              ? e.message
              : 'Failed to create album. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorText = 'Failed to create album. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_isSubmitting && _titleController.text.trim().isNotEmpty;

    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F6),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.photo_album_outlined,
                        color: _primaryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create New Album',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Color(0xFF111827),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Collect your favorite photos in one place',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: const Color(0xFFF3F4F6),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isSubmitting,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Album title is required';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Album Title *',
                    hintText: 'e.g. Summer Memories',
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: _primaryColor, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'Add details about this album',
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: _primaryColor, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _visibility,
                  decoration: InputDecoration(
                    labelText: 'Privacy',
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: _primaryColor, width: 1.5),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'public', child: Text('Public')),
                    DropdownMenuItem(
                        value: 'friends', child: Text('Friends Only')),
                    DropdownMenuItem(value: 'private', child: Text('Private')),
                  ],
                  onChanged: _isSubmitting
                      ? null
                      : (val) {
                          if (val != null) {
                            setState(() => _visibility = val);
                          }
                        },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFFDC2626),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF3F4F6),
                          foregroundColor: const Color(0xFF374151),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: canSubmit ? _submit : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          disabledBackgroundColor:
                              _primaryColor.withValues(alpha: 0.35),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
