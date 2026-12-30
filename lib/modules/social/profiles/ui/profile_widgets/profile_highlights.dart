import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/data/model/highlight_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/ui/create_highlight_page.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/stories/ui/story_player_page.dart';

class ProfileHighlights extends StatelessWidget {
  final String userId;
  final String? currentUserId;
  final ProfileState state;
  final ProfileModel user;

  const ProfileHighlights({
    super.key,
    required this.userId,
    required this.currentUserId,
    required this.state,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    if (state is! ProfileLoaded) {
      return const SizedBox.shrink();
    }
    final loadedState = state as ProfileLoaded;

    final isOwnProfile =
        userId.isEmpty ||
        userId == currentUserId ||
        loadedState.user.id == currentUserId;
    final List<HighlightData> highlights = loadedState.highlights ?? [];
    print("Rendering Highlights Section with ${highlights.length} highlights");

    if (!isOwnProfile && highlights.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 105,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 25.0),
        itemCount: highlights.length + (isOwnProfile ? 1 : 0),
        itemBuilder: (context, index) {
          if (isOwnProfile && index == 0) {
            return _buildNewHighlightButton(context, loadedState.userStories);
          }

          final highlight = highlights[isOwnProfile ? index - 1 : index];
          return _buildHighlightCircle(
            context,
            highlight,
            user,
            isOwnProfile: isOwnProfile,
          );
        },
      ),
    );
  }

  Future<void> _refreshProfile(BuildContext context) async {
    ProfileBloc.clearCache();
    final currentUserIdLocal = await getIt<AuthLocalDataSource>().getUserId();
    if (!context.mounted) return;
    final isOwn = userId.isEmpty || userId == currentUserIdLocal;
    if (isOwn) {
      context.read<ProfileBloc>().add(FetchProfileData(forceRefresh: true));
    } else {
      context.read<ProfileBloc>().add(
        FetchProfileDataById(userId, forceRefresh: true),
      );
    }
  }

  void _handleHighlightNotFound(BuildContext context, String highlightId) {
    if (context.mounted) {
      context.read<ProfileBloc>().add(RemoveProfileHighlight(highlightId));
      _refreshProfile(context);
    }
    Fluttertoast.showToast(msg: 'Highlight was already deleted');
  }

  Widget _buildCardContainer({
    required Widget child,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 75,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withValues(alpha: 0.04),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: Colors.grey.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: child,
        ),
      ),
    );
  }

  Widget _buildNewHighlightButton(
    BuildContext context,
    List<StoryModel?>? availableStories,
  ) {
    return _buildCardContainer(
      onTap: () async {
        final created = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => BlocProvider(
              create: (context) => HighlightBloc(getIt()),
              child: CreateHighlightPage(
                availableStories: (availableStories ?? [])
                    .whereType<StoryModel>()
                    .toList(),
              ),
            ),
          ),
        );

        if (created == true && context.mounted) {
          await _refreshProfile(context);
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey[100],
            child: const Icon(Icons.add, size: 24, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          const Text(
            "New",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            "",
            style: TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }

  Future<void> _showHighlightActionsSheet(
    BuildContext context,
    HighlightData highlight,
    VoidCallback onPlay,
  ) async {
    await showHighlightOptionsModal(
      context: context,
      highlight: highlight,
      onPlay: onPlay,
      onEdit: () => _showEditHighlightDialog(context, highlight),
      onDelete: () => _confirmDeleteHighlight(context, highlight),
    );
  }

  Future<void> _showEditHighlightDialog(
    BuildContext context,
    HighlightData highlight,
  ) async {
    await showRichEditHighlightDialog(
      context: context,
      highlight: highlight,
      onUpdated: (newTitle) async {
        if (context.mounted) {
          context.read<ProfileBloc>().add(
            UpdateProfileHighlightTitle(
              highlightId: highlight.id,
              title: newTitle,
            ),
          );
          await _refreshProfile(context);
        }
      },
      onNotFound: () => _handleHighlightNotFound(context, highlight.id),
    );
  }

  Future<void> _confirmDeleteHighlight(
    BuildContext context,
    HighlightData highlight,
  ) async {
    await showRichDeleteHighlightDialog(
      context: context,
      highlight: highlight,
      onDeleted: () async {
        if (context.mounted) {
          context.read<ProfileBloc>().add(RemoveProfileHighlight(highlight.id));
          await _refreshProfile(context);
        }
      },
      onNotFound: () => _handleHighlightNotFound(context, highlight.id),
    );
  }

  Widget _buildHighlightCircle(
    BuildContext context,
    HighlightData highlight,
    ProfileModel user, {
    bool isOwnProfile = false,
  }) {
    final hasCover =
        highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;

    Future<void> playHighlight() async {
      try {
        Fluttertoast.showToast(msg: "Loading highlight...");

        final details = await getIt<HighlightRepository>()
            .fetchHighlightDetails(highlight.id);
        if (details.stories.isEmpty) {
          Fluttertoast.showToast(msg: "This highlight is empty");
          return;
        }

        final List<StoryModel> storiesToPlay = details.stories.map((s) {
          return StoryModel(
            id: s.id,
            type: s.type,
            mediaUrl: s.media,
            thumbnailUrl: s.thumbnail,
            textMetadata: '',
            isViewed: true,
            allowComments: true,
            allowReactions: true,
            hasReacted: false,
            totalComments: 0,
            totalReactions: 0,
            totalViews: 0,
            videoDuration: 5,
            createdAt: s.createdAt,
            expiredAt: s.createdAt.add(const Duration(hours: 24)),
          );
        }).toList();

        final group = UserStoryGroup(
          user: StoryUser(
            id: user.id,
            username: user.username,
            fullName: user.fullName,
            avatarUrl: user.profilePicture,
            isVerified: user.isVerified,
          ),
          latestStory: Story(
            id: storiesToPlay.first.id,
            isViewed: storiesToPlay.first.isViewed,
            thumbnailUrl: storiesToPlay.first.thumbnailUrl,
            type: storiesToPlay.first.type,
          ),
        );

        if (context.mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StoryPlayerPage(
                stories: storiesToPlay,
                group: group,
                isHighlight: true,
              ),
            ),
          );
        }
      } on ApiException catch (e) {
        if (!context.mounted) return;
        if (e.statusCode == 404) {
          _handleHighlightNotFound(context, highlight.id);
        } else if (e.statusCode == 403) {
          Fluttertoast.showToast(
            msg: 'You do not have permission to view this highlight',
          );
        } else {
          Fluttertoast.showToast(msg: e.message);
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to play highlight");
      }
    }

    return _buildCardContainer(
      onLongPress: isOwnProfile
          ? () => _showHighlightActionsSheet(context, highlight, playHighlight)
          : null,
      onTap: playHighlight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: hasCover
                      ? CachedNetworkImageProvider(
                          highlight.coverMedia!,
                          maxWidth: 200,
                        )
                      : null,
                  child: !hasCover
                      ? const Icon(Icons.history, color: Colors.grey, size: 24)
                      : null,
                ),
                const SizedBox(height: 8),
                Text(
                  highlight.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  highlight.storyCount > 0
                      ? "${highlight.storyCount} items"
                      : "Story",
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          if (isOwnProfile)
            Positioned(
              top: 0,
              right: 0,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showHighlightActionsSheet(
                  context,
                  highlight,
                  playHighlight,
                ),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.more_horiz_rounded,
                    size: 13,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const Color _kHighlightBrandPink = Color(0xFFF50083);

/// Responsive, modern Highlight Options modal (centered dialog on Web/desktop,
/// sleek rounded bottom sheet on Mobile).
Future<void> showHighlightOptionsModal({
  required BuildContext context,
  required HighlightData highlight,
  required VoidCallback onPlay,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) async {
  final isWide = MediaQuery.of(context).size.width >= 600;
  final hasCover =
      highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
  final titleText =
      highlight.title.trim().isNotEmpty ? highlight.title.trim() : 'Highlight';
  final countLabel = highlight.storyCount > 0
      ? '${highlight.storyCount} ${highlight.storyCount == 1 ? 'story' : 'stories'}'
      : 'Story Highlight';

  Widget buildModalContent(BuildContext modalCtx, {required bool isSheet}) {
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
            // Header with Highlight cover preview
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFFF4FA3), _kHighlightBrandPink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: hasCover
                          ? CachedNetworkImage(
                              imageUrl: highlight.coverMedia!,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Container(
                                color: const Color(0xFFFFF1F7),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: _kHighlightBrandPink,
                                  size: 20,
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFFFFF1F7),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: _kHighlightBrandPink,
                                size: 20,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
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
                            color: _kHighlightBrandPink,
                          ),
                        ),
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
            _HighlightOptionTile(
              icon: Icons.play_arrow_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBg: const Color(0xFFF3E8FF),
              cardBg: const Color(0xFFFAFAFC),
              borderColor: const Color(0xFFECEEF3),
              title: 'Play Highlight',
              subtitle: 'Watch stories inside this highlight',
              onTap: () {
                Navigator.of(modalCtx).pop();
                onPlay();
              },
            ),
            const SizedBox(height: 10),
            _HighlightOptionTile(
              icon: Icons.edit_rounded,
              iconColor: _kHighlightBrandPink,
              iconBg: const Color(0xFFFFE4F1),
              cardBg: const Color(0xFFFAFAFC),
              borderColor: const Color(0xFFECEEF3),
              title: 'Edit Highlight',
              subtitle: 'Rename how this appears on your profile',
              onTap: () {
                Navigator.of(modalCtx).pop();
                onEdit();
              },
            ),
            const SizedBox(height: 10),
            _HighlightOptionTile(
              icon: Icons.delete_outline_rounded,
              iconColor: const Color(0xFFDC2626),
              iconBg: const Color(0xFFFEE2E2),
              cardBg: const Color(0xFFFFF5F5),
              borderColor: const Color(0xFFFECACA),
              title: 'Delete Highlight',
              titleColor: const Color(0xFFDC2626),
              subtitle: 'Remove this highlight permanently',
              onTap: () {
                Navigator.of(modalCtx).pop();
                onDelete();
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: buildModalContent(dialogCtx, isSheet: false),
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
            child: buildModalContent(sheetCtx, isSheet: true),
          ),
        ),
      ),
    );
  }
}

class _HighlightOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color cardBg;
  final Color borderColor;
  final String title;
  final Color? titleColor;
  final String subtitle;
  final VoidCallback onTap;

  const _HighlightOptionTile({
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

/// Rich custom Edit Highlight modal with live circular preview & inline loading.
Future<void> showRichEditHighlightDialog({
  required BuildContext context,
  required HighlightData highlight,
  required Future<void> Function(String newTitle) onUpdated,
  required VoidCallback onNotFound,
}) async {
  final controller = TextEditingController(text: highlight.title);
  final hasCover =
      highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
  bool isSaving = false;
  String? inlineError;

  final updatedTitle = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final previewTitle = controller.text.trim().isNotEmpty
            ? controller.text.trim()
            : 'Highlight Name';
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
            constraints: const BoxConstraints(maxWidth: 410),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4F1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: _kHighlightBrandPink,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit Highlight',
                              style: TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Update how it appears on your profile',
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
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: isSaving
                              ? null
                              : () => Navigator.of(dialogCtx).pop(),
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
                  // Live Preview Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF5FA), Color(0xFFF9FAFB)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFCE7F3)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFFFF4FA3), _kHighlightBrandPink],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: hasCover
                                  ? CachedNetworkImage(
                                      imageUrl: highlight.coverMedia!,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => Container(
                                        color: const Color(0xFFFFF1F7),
                                        child: const Icon(
                                          Icons.auto_awesome_rounded,
                                          color: _kHighlightBrandPink,
                                          size: 26,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: const Color(0xFFFFF1F7),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: _kHighlightBrandPink,
                                        size: 26,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          previewTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: controller.text.trim().isNotEmpty
                                ? const Color(0xFF111827)
                                : const Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Highlight Name',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    enabled: !isSaving,
                    maxLength: 30,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setDialogState(() => inlineError = null),
                    decoration: InputDecoration(
                      hintText: 'e.g. Travel, Memories, Favorites',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      counterStyle: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9CA3AF),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: _kHighlightBrandPink,
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 6),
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
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isSaving
                              ? null
                              : () => Navigator.of(dialogCtx).pop(),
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
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final trimmed = controller.text.trim();
                                  if (trimmed.isEmpty) {
                                    setDialogState(
                                      () => inlineError =
                                          'Please enter a highlight name.',
                                    );
                                    return;
                                  }
                                  if (trimmed == highlight.title.trim()) {
                                    Navigator.of(dialogCtx).pop();
                                    return;
                                  }
                                  setDialogState(() {
                                    isSaving = true;
                                    inlineError = null;
                                  });
                                  try {
                                    final details =
                                        await getIt<HighlightRepository>()
                                            .fetchHighlightDetails(
                                              highlight.id,
                                            );
                                    final storyIds = details.stories
                                        .map((s) => s.id)
                                        .toList();
                                    await getIt<HighlightRepository>()
                                        .updateHighlight(
                                          highlight.id,
                                          trimmed,
                                          storyIds,
                                        );
                                    if (!dialogCtx.mounted) return;
                                    Navigator.of(dialogCtx).pop(trimmed);
                                  } on ApiException catch (e) {
                                    if (!dialogCtx.mounted) return;
                                    if (e.statusCode == 404) {
                                      Navigator.of(dialogCtx).pop('__404__');
                                    } else if (e.statusCode == 403) {
                                      setDialogState(() {
                                        isSaving = false;
                                        inlineError =
                                            'You do not have permission to edit this highlight.';
                                      });
                                    } else {
                                      setDialogState(() {
                                        isSaving = false;
                                        inlineError = e.message;
                                      });
                                    }
                                  } catch (_) {
                                    if (!dialogCtx.mounted) return;
                                    setDialogState(() {
                                      isSaving = false;
                                      inlineError =
                                          'Failed to update highlight. Please try again.';
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kHighlightBrandPink,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Save Changes',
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
        );
      },
    ),
  );
  controller.dispose();

  if (updatedTitle == null) return;
  if (updatedTitle == '__404__') {
    onNotFound();
    return;
  }
  await onUpdated(updatedTitle);
  Fluttertoast.showToast(msg: 'Highlight updated');
}

/// Rich custom Delete Highlight confirmation dialog with cover thumbnail preview.
Future<void> showRichDeleteHighlightDialog({
  required BuildContext context,
  required HighlightData highlight,
  required Future<void> Function() onDeleted,
  required VoidCallback onNotFound,
}) async {
  final hasCover =
      highlight.coverMedia != null && highlight.coverMedia!.isNotEmpty;
  final titleText =
      highlight.title.trim().isNotEmpty ? highlight.title.trim() : 'Highlight';
  bool isDeleting = false;
  String? inlineError;

  final outcome = await showDialog<String>(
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
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFEF2F2),
                          border: Border.all(
                            color: const Color(0xFFFECACA),
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: hasCover
                              ? CachedNetworkImage(
                                  imageUrl: highlight.coverMedia!,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFFDC2626),
                                    size: 28,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 28,
                                ),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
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
                    'Delete Highlight?',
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
                      '"$titleText"',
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
                    'This highlight will be removed from your profile. Your original stories will not be affected.',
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
                              : () => Navigator.of(dialogCtx).pop(),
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
                          onPressed: isDeleting
                              ? null
                              : () async {
                                  setDialogState(() {
                                    isDeleting = true;
                                    inlineError = null;
                                  });
                                  try {
                                    await getIt<HighlightRepository>()
                                        .deleteHighlight(highlight.id);
                                    if (!dialogCtx.mounted) return;
                                    Navigator.of(dialogCtx).pop('deleted');
                                  } on ApiException catch (e) {
                                    if (!dialogCtx.mounted) return;
                                    if (e.statusCode == 404) {
                                      Navigator.of(dialogCtx).pop('__404__');
                                    } else if (e.statusCode == 403) {
                                      setDialogState(() {
                                        isDeleting = false;
                                        inlineError =
                                            'You do not have permission to delete this highlight.';
                                      });
                                    } else {
                                      setDialogState(() {
                                        isDeleting = false;
                                        inlineError = e.message;
                                      });
                                    }
                                  } catch (_) {
                                    if (!dialogCtx.mounted) return;
                                    setDialogState(() {
                                      isDeleting = false;
                                      inlineError =
                                          'Failed to delete highlight. Try again.';
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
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
                            isDeleting ? 'Deleting...' : 'Delete',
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

  if (outcome == null) return;
  if (outcome == '__404__') {
    onNotFound();
    return;
  }
  if (outcome == 'deleted') {
    Fluttertoast.showToast(msg: 'Highlight deleted');
    await onDeleted();
  }
}
