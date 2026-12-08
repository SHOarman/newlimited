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
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String visibility = 'public';
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text("Create New Album", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: "Album Title",
                        hintText: "e.g. Vacation 2026",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(
                        labelText: "Description (optional)",
                        hintText: "Add details about this album",
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: visibility,
                      decoration: const InputDecoration(
                        labelText: "Privacy",
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: "public", child: Text("Public")),
                        DropdownMenuItem(value: "friends", child: Text("Friends Only")),
                        DropdownMenuItem(value: "private", child: Text("Private")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => visibility = val);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
                  child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xfff50083),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) return;

                          setDialogState(() => isSubmitting = true);
                          try {
                            final token = await getIt<AuthLocalDataSource>().getToken();
                            if (token != null) {
                              await getIt<ApiClient>().createAlbum(
                                accessToken: token,
                                title: title,
                                description: descController.text.trim(),
                                visibility: visibility,
                              );
                              if (dialogCtx.mounted) {
                                Navigator.pop(dialogCtx);
                              }
                              _fetchAlbums();
                            }
                          } catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Error creating album: $e")),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text("Create"),
                ),
              ],
            );
          },
        );
      },
    );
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
        if (albumJson['media'] == null && rawData is Map && rawData['media'] is List) {
          albumJson['media'] = rawData['media'];
        }
        final parsed = AlbumModel.fromJson(albumJson);
        final ownerId = parsed.userId.isNotEmpty ? parsed.userId : widget.album.userId;
        if (mounted) {
          setState(() {
            _fullAlbum = parsed;
            _isOwnAlbum = currentUserId != null && (ownerId.isEmpty || ownerId == currentUserId);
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
        title: Text(album.title, style: const TextStyle(fontWeight: FontWeight.bold)),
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
