import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/albums/data/model/album_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_media_model.dart';
import 'package:limlit_new/modules/social/feed/data/models/feed_post_model.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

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
  final Map<String, String> _coverUrlCache = {};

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
      final albums = data
          .map((json) => AlbumModel.fromJson(json as Map<String, dynamic>))
          .toList();

      for (final a in albums) {
        if (a.coverUrl != null && a.coverUrl!.isNotEmpty) {
          _coverUrlCache[a.id] = a.coverUrl!;
        }
      }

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
      builder: (_) => const _AlbumFormDialog(),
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

  Future<void> _openAlbumDetails(AlbumModel album) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => _AlbumDetailsPage(album: album),
      ),
    );
    if (result == 'deleted' && mounted) {
      setState(() {
        _albums.removeWhere((a) => a.id == album.id);
      });
      _fetchAlbums();
    } else if (result is AlbumModel && mounted) {
      if (result.coverUrl != null && result.coverUrl!.isNotEmpty) {
        _coverUrlCache[result.id] = result.coverUrl!;
      }
      _fetchAlbums();
    } else if (result == true && mounted) {
      _fetchAlbums();
    }
  }

  Future<void> _editAlbumFromList(AlbumModel album) async {
    final result = await showDialog<dynamic>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _AlbumFormDialog(initialAlbum: album),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      setState(() {
        _albums.removeWhere((a) => a.id == album.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF059669),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text('Album "${album.title}" deleted'),
        ),
      );
      _fetchAlbums();
    } else if (result is AlbumModel) {
      if (result.coverUrl != null && result.coverUrl!.isNotEmpty) {
        _coverUrlCache[result.id] = result.coverUrl!;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF059669),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Text('Album updated successfully!'),
        ),
      );
      _fetchAlbums();
    }
  }

  Future<void> _confirmDeleteAlbumFromList(AlbumModel album) async {
    final deleted = await _showDeleteAlbumConfirmDialog(context, album);
    if (deleted == true && mounted) {
      setState(() {
        _albums.removeWhere((a) => a.id == album.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF059669),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text('Album "${album.title}" deleted'),
        ),
      );
      _fetchAlbums();
    }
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
    final effectiveCoverUrl =
        (album.coverUrl != null && album.coverUrl!.isNotEmpty)
            ? album.coverUrl!
            : (_coverUrlCache[album.id] ?? '');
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
                  if (effectiveCoverUrl.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: effectiveCoverUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 400,
                      placeholder: (_, __) => Container(color: Colors.grey[200]),
                      errorWidget: (_, __, ___) => _buildPlaceholder(),
                    )
                  else
                    _buildPlaceholder(),
                  Positioned(
                    top: 8,
                    left: 8,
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
                  if (widget.isOwnProfile)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Tooltip(
                        message: 'Album options',
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.56),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.28),
                              width: 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _showAlbumOptionsModal(
                              album,
                              effectiveCoverUrl,
                            ),
                            child: const SizedBox(
                              width: 28,
                              height: 28,
                              child: Icon(
                                Icons.more_horiz_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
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

  Future<void> _showAlbumOptionsModal(
    AlbumModel album,
    String effectiveCoverUrl,
  ) async {
    final isWide = MediaQuery.of(context).size.width >= 600;
    final visibilityLabel = album.visibility.toLowerCase() == 'private'
        ? 'Only Me'
        : album.visibility.toLowerCase() == 'friends'
            ? 'Friends'
            : 'Public';
    final countLabel =
        '${album.totalMediaCount} ${album.totalMediaCount == 1 ? 'item' : 'items'}';

    Widget buildContent(BuildContext modalCtx, {required bool isSheet}) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(isSheet ? 24 : 22),
          boxShadow: isSheet
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, isSheet ? 12 : 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSheet) ...[
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: effectiveCoverUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: effectiveCoverUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => _buildPlaceholder(),
                            )
                          : _buildPlaceholder(),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F7),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                countLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFF50083),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                visibilityLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: const Color(0xFFF3F4F6),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(modalCtx).pop(),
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
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFF3F4F6)),
              const SizedBox(height: 14),
              _AlbumOptionCardTile(
                icon: Icons.photo_library_outlined,
                iconColor: const Color(0xFF2563EB),
                iconBg: const Color(0xFFDBEAFE),
                cardBg: const Color(0xFFFAFAFC),
                borderColor: const Color(0xFFECEEF3),
                title: 'Open Album',
                subtitle: 'View photos & videos in this album',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  _openAlbumDetails(album);
                },
              ),
              const SizedBox(height: 10),
              _AlbumOptionCardTile(
                icon: Icons.edit_rounded,
                iconColor: const Color(0xFFF50083),
                iconBg: const Color(0xFFFFE4F1),
                cardBg: const Color(0xFFFAFAFC),
                borderColor: const Color(0xFFECEEF3),
                title: 'Edit Album',
                subtitle: 'Update title, cover photo, or privacy',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  _editAlbumFromList(album);
                },
              ),
              const SizedBox(height: 10),
              _AlbumOptionCardTile(
                icon: Icons.delete_outline_rounded,
                iconColor: const Color(0xFFDC2626),
                iconBg: const Color(0xFFFEE2E2),
                cardBg: const Color(0xFFFFF5F5),
                borderColor: const Color(0xFFFECACA),
                title: 'Delete Album',
                titleColor: const Color(0xFFDC2626),
                subtitle: 'Permanently remove this album',
                onTap: () {
                  Navigator.of(modalCtx).pop();
                  _confirmDeleteAlbumFromList(album);
                },
              ),
            ],
          ),
        ),
      );
    }

    if (isWide) {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.45),
        builder: (dialogCtx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: buildContent(dialogCtx, isSheet: false),
          ),
        ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SingleChildScrollView(
              child: buildContent(sheetCtx, isSheet: true),
            ),
          ),
        ),
      );
    }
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
  static const Color _primaryColor = Color(0xfff50083);

  bool _isLoading = true;
  bool _isUploading = false;
  bool _isOwnAlbum = false;
  bool _didMutate = false;
  AlbumModel? _fullAlbum;
  String? _errorMessage;
  int? _errorStatusCode;

  @override
  void initState() {
    super.initState();
    _loadAlbumDetails();
  }

  void _showSnack(String message, {bool isError = false, bool isSuccess = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : isSuccess
                ? const Color(0xFF059669)
                : const Color(0xFF1F2937),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Future<void> _loadAlbumDetails() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _errorStatusCode = null;
      });
    }

    try {
      final authDs = getIt<AuthLocalDataSource>();
      final token = await authDs.getToken();
      final currentUserId = await authDs.getUserId();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'Authentication required';
          });
        }
        return;
      }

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
      if (albumJson['visibility'] == null && widget.album.visibility.isNotEmpty) {
        albumJson['visibility'] = widget.album.visibility;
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
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorStatusCode = e.statusCode;
          _errorMessage = e.statusCode == 404
              ? 'Album not found'
              : e.statusCode == 403
                  ? 'Private album'
                  : (e.message.isNotEmpty
                      ? e.message
                      : 'Failed to load album details');
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load album details';
        });
      }
    }
  }

  Future<void> _uploadFilesToAlbum(List<XFile> files) async {
    if (files.isEmpty || _isUploading) return;
    final token = await getIt<AuthLocalDataSource>().getToken();
    if (token == null || token.isEmpty || !mounted) return;

    setState(() => _isUploading = true);
    try {
      await getIt<ApiClient>().uploadMediaToAlbum(
        accessToken: token,
        albumId: widget.album.id,
        files: files,
      );
      _didMutate = true;
      await _loadAlbumDetails();
      _showSnack(
        files.length == 1
            ? 'Media uploaded to album!'
            : '${files.length} items uploaded to album!',
        isSuccess: true,
      );
    } on ApiException catch (e) {
      _showSnack(
        e.message.isNotEmpty ? e.message : 'Failed to upload media',
        isError: true,
      );
    } catch (e) {
      _showSnack('Failed to upload media. Please try again.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _pickAndUploadPhotos() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickMultiImage(imageQuality: 85);
      if (picked.isNotEmpty) {
        await _uploadFilesToAlbum(picked);
      }
    } catch (e) {
      _showSnack('Could not pick photos: $e', isError: true);
    }
  }

  Future<void> _pickAndUploadVideo() async {
    try {
      final picker = ImagePicker();
      final video = await picker.pickVideo(source: ImageSource.gallery);
      if (video != null) {
        await _uploadFilesToAlbum([video]);
      }
    } catch (e) {
      _showSnack('Could not pick video: $e', isError: true);
    }
  }

  Future<void> _openEditAlbumDialog() async {
    final current = _fullAlbum ?? widget.album;
    final result = await showDialog<dynamic>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _AlbumFormDialog(initialAlbum: current),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      _showSnack('Album "${current.title}" deleted', isSuccess: true);
      Navigator.of(context).pop('deleted');
      return;
    }
    if (result is AlbumModel) {
      final updated = result;
      _didMutate = true;
      setState(() {
        _fullAlbum = AlbumModel(
          id: current.id,
          userId: updated.userId.isNotEmpty ? updated.userId : current.userId,
          user: updated.user ?? current.user,
          title: updated.title,
          description: updated.description,
          coverMediaId: updated.coverMediaId ?? current.coverMediaId,
          coverUrl: (updated.coverUrl != null && updated.coverUrl!.isNotEmpty)
              ? updated.coverUrl
              : current.coverUrl,
          visibility: updated.visibility,
          totalMediaCount: current.totalMediaCount,
          totalLikeCount: current.totalLikeCount,
          totalCommentCount: current.totalCommentCount,
          totalViewCount: current.totalViewCount,
          createdAt: current.createdAt,
          media: current.media,
          username: updated.username ?? current.username,
        );
      });
      _showSnack('Album updated successfully!', isSuccess: true);
      _loadAlbumDetails();
    }
  }

  Future<void> _confirmDeleteCurrentAlbum() async {
    final current = _fullAlbum ?? widget.album;
    final deleted = await _showDeleteAlbumConfirmDialog(context, current);
    if (deleted == true && mounted) {
      _showSnack('Album "${current.title}" deleted', isSuccess: true);
      Navigator.of(context).pop('deleted');
    }
  }

  void _openAddOptionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.85,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(sheetCtx).padding.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add to Album',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Upload directly from your gallery or pick from existing posts',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  _buildAddOptionTile(
                    icon: Icons.photo_library_outlined,
                    iconColor: _primaryColor,
                    iconBg: const Color(0xFFFFF0F6),
                    title: 'Upload Photos from Gallery',
                    subtitle: 'Select one or multiple photos from your device',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _pickAndUploadPhotos();
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildAddOptionTile(
                    icon: Icons.video_library_outlined,
                    iconColor: const Color(0xFF7C3AED),
                    iconBg: const Color(0xFFF5F3FF),
                    title: 'Upload Video from Gallery',
                    subtitle: 'Upload a video clip directly into this album',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _pickAndUploadVideo();
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildAddOptionTile(
                    icon: Icons.collections_outlined,
                    iconColor: const Color(0xFF2563EB),
                    iconBg: const Color(0xFFEFF6FF),
                    title: 'Choose from My Posts Media',
                    subtitle: 'Reuse photos or videos from your existing posts',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _openAddMediaSheet();
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildAddOptionTile(
                    icon: Icons.post_add_outlined,
                    iconColor: const Color(0xFF059669),
                    iconBg: const Color(0xFFECFDF5),
                    title: 'Add Existing Post',
                    subtitle: 'Attach an entire post to this album',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _openAddPostSheet();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddOptionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFF0F1F5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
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
        onAdded: () {
          _didMutate = true;
          _loadAlbumDetails();
        },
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
        onAdded: () {
          _didMutate = true;
          _loadAlbumDetails();
        },
      ),
    );
  }

  Future<void> _setAsAlbumCover(AlbumMediaModel media) async {
    final targetMediaId =
        media.mediaId.isNotEmpty ? media.mediaId : media.id;
    if (targetMediaId.isEmpty || _isUploading) return;

    final token = await getIt<AuthLocalDataSource>().getToken();
    if (token == null || token.isEmpty || !mounted) return;

    setState(() => _isUploading = true);
    try {
      await getIt<ApiClient>().setAlbumCoverMedia(
        accessToken: token,
        albumId: widget.album.id,
        coverMediaId: targetMediaId,
      );
      _didMutate = true;
      await _loadAlbumDetails();
      _showSnack('Album cover updated!', isSuccess: true);
    } on ApiException catch (e) {
      _showSnack(
        e.message.isNotEmpty ? e.message : 'Failed to update album cover',
        isError: true,
      );
    } catch (_) {
      _showSnack('Failed to update album cover. Please try again.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _openMediaPreview(AlbumMediaModel media) {
    final url = media.mediaUrl.isNotEmpty ? media.mediaUrl : media.thumbnailUrl;
    if (url.isEmpty) return;

    final currentAlbum = _fullAlbum ?? widget.album;
    final targetMediaId = media.mediaId.isNotEmpty ? media.mediaId : media.id;
    final isCurrentCover = (currentAlbum.coverMediaId != null &&
            currentAlbum.coverMediaId!.isNotEmpty &&
            currentAlbum.coverMediaId == targetMediaId) ||
        (currentAlbum.coverUrl != null &&
            currentAlbum.coverUrl!.isNotEmpty &&
            currentAlbum.coverUrl == media.mediaUrl);
    final canSetCover =
        _isOwnAlbum && !media.isVideo && targetMediaId.isNotEmpty;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) {
        return Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: CachedNetworkImage(
                  imageUrl: media.isVideo && media.thumbnailUrl.isNotEmpty
                      ? media.thumbnailUrl
                      : url,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const CircularProgressIndicator(
                    color: _primaryColor,
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 56,
                  ),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(ctx).padding.top + 12,
              right: 16,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
            if (canSetCover)
              Positioned(
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).padding.bottom + 24,
                child: Center(
                  child: isCurrentCover
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Current Album Cover',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _setAsAlbumCover(media);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          icon: const Icon(Icons.photo_outlined, size: 18),
                          label: const Text(
                            'Set as Album Cover',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _formatVisibility(String raw) {
    switch (raw.toLowerCase()) {
      case 'friends':
        return 'Friends Only';
      case 'private':
        return 'Private';
      case 'public':
      default:
        return 'Public';
    }
  }

  IconData _visibilityIcon(String raw) {
    switch (raw.toLowerCase()) {
      case 'friends':
        return Icons.group_outlined;
      case 'private':
        return Icons.lock_outline_rounded;
      case 'public':
      default:
        return Icons.public_rounded;
    }
  }

  Widget _buildErrorState() {
    final isPrivate = _errorStatusCode == 403;
    final isNotFound = _errorStatusCode == 404;

    final IconData icon = isPrivate
        ? Icons.lock_outline_rounded
        : isNotFound
            ? Icons.photo_album_outlined
            : Icons.error_outline_rounded;
    final String title = isPrivate
        ? 'Private album'
        : isNotFound
            ? 'Album not found'
            : (_errorMessage ?? 'Something went wrong');
    final String subtitle = isPrivate
        ? "You don't have permission to view this private album."
        : isNotFound
            ? 'This album may have been removed or is no longer available.'
            : 'Please check your connection and try again.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF0F1F5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: (isPrivate ? _primaryColor : Colors.grey[700]!)
                      .withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: isPrivate ? _primaryColor : Colors.grey[700],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 20),
              if (isPrivate || isNotFound)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_didMutate),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Go Back',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: _loadAlbumDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text(
                    'Retry',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final album = _fullAlbum ?? widget.album;
    final mediaList = album.media;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_didMutate ? (_fullAlbum ?? true) : false);
        }
      },
      child: WebPageFrame(
        maxWidth: 840,
        child: Scaffold(
        backgroundColor: const Color(0xFFFAFAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: _primaryColor),
            onPressed: () => Navigator.of(context)
                .pop(_didMutate ? (_fullAlbum ?? true) : false),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                album.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: Color(0xFF111827),
                ),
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
            if (_isOwnAlbum && _errorMessage == null) ...[
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: _primaryColor),
                tooltip: 'Edit Album',
                onPressed: _isUploading ? null : _openEditAlbumDialog,
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_photo_alternate_outlined,
                  color: _primaryColor,
                ),
                tooltip: 'Add Media',
                onPressed: _isUploading ? null : _openAddOptionsSheet,
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFDC2626),
                ),
                tooltip: 'Delete Album',
                onPressed: _isUploading ? null : _confirmDeleteCurrentAlbum,
              ),
            ],
          ],
        ),
        body: Stack(
          children: [
            _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primaryColor),
                  )
                : _errorMessage != null
                    ? _buildErrorState()
                    : RefreshIndicator(
                        color: _primaryColor,
                        onRefresh: _loadAlbumDetails,
                        child: Column(
                          children: [
                            // Album metadata header
                            Container(
                              width: double.infinity,
                              color: Colors.white,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (album.coverUrl != null &&
                                      album.coverUrl!.isNotEmpty) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: CachedNetworkImage(
                                        imageUrl: album.coverUrl!,
                                        width: 54,
                                        height: 54,
                                        fit: BoxFit.cover,
                                        memCacheWidth: 160,
                                        placeholder: (_, __) => Container(
                                          width: 54,
                                          height: 54,
                                          color: Colors.grey[200],
                                        ),
                                        errorWidget: (_, __, ___) => Container(
                                          width: 54,
                                          height: 54,
                                          color: Colors.grey[200],
                                          child: Icon(
                                            Icons.photo_album_outlined,
                                            color: Colors.grey[400],
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (album.description.isNotEmpty) ...[
                                          Text(
                                            album.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              height: 1.4,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                        ],
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFF0F6),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    _visibilityIcon(
                                                        album.visibility),
                                                    size: 13,
                                                    color: _primaryColor,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    _formatVisibility(
                                                        album.visibility),
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: _primaryColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              '${mediaList.length} ${mediaList.length == 1 ? 'item' : 'items'}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.grey[600],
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
                            Divider(height: 1, color: Colors.grey[200]),
                            Expanded(
                              child: mediaList.isEmpty
                                  ? ListView(
                                      physics: const AlwaysScrollableScrollPhysics(),
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 28,
                                            vertical: 64,
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                width: 72,
                                                height: 72,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFFF0F6),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.photo_library_outlined,
                                                  size: 34,
                                                  color: _primaryColor,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              const Text(
                                                'This album has no photos yet',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1F2937),
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                _isOwnAlbum
                                                    ? 'Upload photos or videos directly from your gallery, or add existing posts.'
                                                    : 'No media has been added to this album yet.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                              if (_isOwnAlbum) ...[
                                                const SizedBox(height: 20),
                                                ElevatedButton.icon(
                                                  onPressed: _pickAndUploadPhotos,
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: _primaryColor,
                                                    foregroundColor: Colors.white,
                                                    elevation: 0,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 12,
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(14),
                                                    ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.cloud_upload_outlined,
                                                    size: 19,
                                                  ),
                                                  label: const Text(
                                                    'Upload from Gallery',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                TextButton(
                                                  onPressed: _openAddOptionsSheet,
                                                  style: TextButton.styleFrom(
                                                    foregroundColor: _primaryColor,
                                                  ),
                                                  child: const Text(
                                                    'More add options',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : GridView.builder(
                                      physics: const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.all(8),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 6,
                                        mainAxisSpacing: 6,
                                      ),
                                      itemCount: mediaList.length,
                                      itemBuilder: (context, idx) {
                                        final media = mediaList[idx];
                                        final thumbUrl = media.isVideo
                                            ? (media.thumbnailUrl.isNotEmpty
                                                ? media.thumbnailUrl
                                                : '')
                                            : (media.mediaUrl.isNotEmpty
                                                ? media.mediaUrl
                                                : media.thumbnailUrl);

                                        return GestureDetector(
                                          onTap: () => _openMediaPreview(media),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                if (thumbUrl.isNotEmpty)
                                                  CachedNetworkImage(
                                                    imageUrl: thumbUrl,
                                                    fit: BoxFit.cover,
                                                    memCacheWidth: 400,
                                                    placeholder: (_, __) =>
                                                        Container(
                                                      color: Colors.grey[200],
                                                    ),
                                                    errorWidget: (_, __, ___) =>
                                                        Container(
                                                      color: Colors.grey[200],
                                                      child: const Icon(
                                                        Icons.broken_image_outlined,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  )
                                                else
                                                  Container(
                                                    color: media.isVideo
                                                        ? Colors.black87
                                                        : Colors.grey[200],
                                                    child: Icon(
                                                      media.isVideo
                                                          ? Icons
                                                              .play_circle_outline
                                                          : Icons
                                                              .image_not_supported_outlined,
                                                      color: media.isVideo
                                                          ? Colors.white70
                                                          : Colors.grey,
                                                      size: 30,
                                                    ),
                                                  ),
                                                if (media.isVideo)
                                                  Positioned(
                                                    top: 6,
                                                    right: 6,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.all(3),
                                                      decoration: BoxDecoration(
                                                        color: Colors.black
                                                            .withValues(alpha: 0.6),
                                                        borderRadius:
                                                            BorderRadius.circular(6),
                                                      ),
                                                      child: const Icon(
                                                        Icons.play_arrow_rounded,
                                                        color: Colors.white,
                                                        size: 16,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
            if (_isUploading)
              Container(
                color: Colors.black.withValues(alpha: 0.35),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: _primaryColor),
                        SizedBox(height: 14),
                        Text(
                          'Uploading media...',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

class _AlbumOptionCardTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color cardBg;
  final Color borderColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final VoidCallback onTap;

  const _AlbumOptionCardTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.cardBg,
    required this.borderColor,
    required this.title,
    this.titleColor,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: titleColor?.withValues(alpha: 0.7) ??
                    const Color(0xFF9CA3AF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> _showDeleteAlbumConfirmDialog(
  BuildContext context,
  AlbumModel album,
) async {
  bool isDeleting = false;
  String? inlineError;
  final hasCover = album.coverUrl != null && album.coverUrl!.isNotEmpty;

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFFECACA),
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: hasCover
                              ? CachedNetworkImage(
                                  imageUrl: album.coverUrl!,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.photo_album_outlined,
                                    color: Color(0xFFDC2626),
                                    size: 28,
                                  ),
                                )
                              : const Icon(
                                  Icons.photo_album_outlined,
                                  color: Color(0xFFDC2626),
                                  size: 28,
                                ),
                        ),
                      ),
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Delete Album?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '"${album.title}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Are you sure you want to permanently delete this album? This action cannot be undone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        inlineError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isDeleting
                              ? null
                              : () => Navigator.pop(dialogCtx, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF374151),
                            backgroundColor: const Color(0xFFF9FAFB),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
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
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          onPressed: isDeleting
                              ? null
                              : () async {
                                  final token =
                                      await getIt<AuthLocalDataSource>()
                                          .getToken();
                                  if (token == null || token.isEmpty) {
                                    setDialogState(
                                      () => inlineError =
                                          'Please sign in again.',
                                    );
                                    return;
                                  }
                                  setDialogState(() {
                                    isDeleting = true;
                                    inlineError = null;
                                  });
                                  try {
                                    final ok = await getIt<ApiClient>()
                                        .deleteAlbum(token, album.id);
                                    if (!dialogCtx.mounted) return;
                                    if (ok) {
                                      Navigator.pop(dialogCtx, true);
                                    } else {
                                      setDialogState(() {
                                        isDeleting = false;
                                        inlineError =
                                            'Failed to delete album. Try again.';
                                      });
                                    }
                                  } catch (e) {
                                    if (!dialogCtx.mounted) return;
                                    setDialogState(() {
                                      isDeleting = false;
                                      inlineError =
                                          'Could not delete album: $e';
                                    });
                                  }
                                },
                          icon: isDeleting
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                ),
                          label: Text(
                            isDeleting ? 'Deleting...' : 'Delete Album',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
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
        final uuidRegex = RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        );
        final allPosts = res is List<PostModel> ? res : <PostModel>[];
        setState(() {
          _posts = allPosts
              .where(
                (p) =>
                    p.id.trim().isNotEmpty &&
                    p.id.trim() != '00000000-0000-0000-0000-000000000000' &&
                    uuidRegex.hasMatch(p.id.trim()),
              )
              .toList();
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
    final trimmedPostId = post.id.trim();
    if (_submittingPostId != null ||
        trimmedPostId.isEmpty ||
        trimmedPostId == '00000000-0000-0000-0000-000000000000') {
      return;
    }
    setState(() => _submittingPostId = trimmedPostId);
    try {
      await getIt<ApiClient>().addPostToAlbum(
        accessToken: widget.accessToken,
        albumId: widget.albumId,
        postId: trimmedPostId,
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

class _AlbumFormDialog extends StatefulWidget {
  final AlbumModel? initialAlbum;

  const _AlbumFormDialog({this.initialAlbum});

  @override
  State<_AlbumFormDialog> createState() => _AlbumFormDialogState();
}

class _AlbumFormDialogState extends State<_AlbumFormDialog> {
  static const Color _primaryColor = Color(0xfff50083);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late String _visibility;
  bool _isSubmitting = false;
  String? _errorText;
  XFile? _pickedCoverFile;
  Uint8List? _pickedCoverBytes;

  bool get _isEditMode => widget.initialAlbum != null;

  Future<void> _pickCoverPhoto() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (mounted) {
          setState(() {
            _pickedCoverFile = picked;
            _pickedCoverBytes = bytes;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorText = 'Could not select cover photo');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAlbum;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _descController = TextEditingController(text: initial?.description ?? '');
    final initialVis = (initial?.visibility ?? 'public').toLowerCase();
    _visibility =
        (initialVis == 'public' || initialVis == 'friends' || initialVis == 'private')
            ? initialVis
            : 'public';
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

      final Map<String, dynamic> response;
      if (_isEditMode) {
        response = await getIt<ApiClient>().updateAlbum(
          accessToken: token,
          albumId: widget.initialAlbum!.id,
          title: title,
          description: _descController.text.trim(),
          visibility: _visibility,
          coverFile: _pickedCoverFile,
        );
      } else {
        response = await getIt<ApiClient>().createAlbum(
          accessToken: token,
          title: title,
          description: _descController.text.trim(),
          visibility: _visibility,
          coverFile: _pickedCoverFile,
        );
      }

      final rawData = response['data'];
      final AlbumModel resultAlbum = rawData is Map
          ? AlbumModel.fromJson(Map<String, dynamic>.from(rawData))
          : AlbumModel(
              id: widget.initialAlbum?.id ?? '',
              userId: widget.initialAlbum?.userId ?? '',
              title: title,
              description: _descController.text.trim(),
              visibility: _visibility,
              media: widget.initialAlbum?.media ?? const [],
              username: widget.initialAlbum?.username,
            );

      if (mounted) {
        Navigator.of(context).pop(resultAlbum);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorText = e.message.isNotEmpty
              ? e.message
              : (_isEditMode
                  ? 'Failed to update album. Please try again.'
                  : 'Failed to create album. Please try again.');
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorText = _isEditMode
              ? 'Failed to update album. Please try again.'
              : 'Failed to create album. Please try again.';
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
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
                      child: Icon(
                        _isEditMode
                            ? Icons.edit_outlined
                            : Icons.photo_album_outlined,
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
                            _isEditMode ? 'Edit Album' : 'Create New Album',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditMode
                                ? 'Update album title, details, or privacy'
                                : 'Collect your favorite photos in one place',
                            style: const TextStyle(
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
                const SizedBox(height: 18),
                // Optional Custom Cover Photo Picker
                GestureDetector(
                  onTap: _isSubmitting ? null : _pickCoverPhoto,
                  child: Container(
                    height: 168,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFFBCFE8),
                        width: 1.2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_pickedCoverBytes != null)
                          Image.memory(
                            _pickedCoverBytes!,
                            fit: BoxFit.cover,
                          )
                        else if (widget.initialAlbum?.coverUrl != null &&
                            widget.initialAlbum!.coverUrl!.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: widget.initialAlbum!.coverUrl!,
                            fit: BoxFit.cover,
                            memCacheWidth: 500,
                            placeholder: (_, __) =>
                                Container(color: Colors.grey[200]),
                            errorWidget: (_, __, ___) => const SizedBox.shrink(),
                          )
                        else
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: _primaryColor.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: _primaryColor,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Add Cover Photo (Optional)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tap to select a cover from gallery',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        if (_pickedCoverBytes != null ||
                            (widget.initialAlbum?.coverUrl != null &&
                                widget.initialAlbum!.coverUrl!.isNotEmpty))
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Change Cover',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_pickedCoverBytes != null && !_isSubmitting)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _pickedCoverFile = null;
                                  _pickedCoverBytes = null;
                                });
                              },
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                            : Text(
                                _isEditMode ? 'Save Changes' : 'Create',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                if (_isEditMode) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              final navigator = Navigator.of(context);
                              final deleted = await _showDeleteAlbumConfirmDialog(
                                context,
                                widget.initialAlbum!,
                              );
                              if (deleted == true && mounted) {
                                navigator.pop('deleted');
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        backgroundColor: const Color(0xFFFEF2F2),
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text(
                        'Delete Album',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
