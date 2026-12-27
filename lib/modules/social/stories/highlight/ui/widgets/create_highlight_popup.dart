import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';

/// Shows a unified, polished Create Highlight modal popup used across both
/// Profile ("New" highlight) and Story Player ("Highlight -> New Highlight").
///
/// Returns `true` if a highlight was successfully created, `false`/null otherwise.
Future<bool?> showCreateHighlightPopup({
  required BuildContext context,
  required List<StoryModel> selectedStories,
  required Future<void> Function({
    required String title,
    required String coverStoryId,
    required bool isPublic,
  })
  onCreate,
  String initialTitle = '',
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Create Highlight',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, __) {
      return _CreateHighlightPopup(
        selectedStories: selectedStories,
        onCreate: onCreate,
        initialTitle: initialTitle,
      );
    },
    transitionBuilder: (dialogCtx, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _CreateHighlightPopup extends StatefulWidget {
  final List<StoryModel> selectedStories;
  final Future<void> Function({
    required String title,
    required String coverStoryId,
    required bool isPublic,
  })
  onCreate;
  final String initialTitle;

  const _CreateHighlightPopup({
    required this.selectedStories,
    required this.onCreate,
    this.initialTitle = '',
  });

  @override
  State<_CreateHighlightPopup> createState() => _CreateHighlightPopupState();
}

class _CreateHighlightPopupState extends State<_CreateHighlightPopup> {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _accentColor = Color(0xFFFF6B9D);
  static const List<String> _suggestions = [
    'Memories',
    'Travel',
    'Favorites',
    'Vibes',
    'Friends',
  ];

  late final TextEditingController _titleController;
  late String _selectedCoverId;
  bool _isPublic = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _selectedCoverId = widget.selectedStories.isNotEmpty
        ? widget.selectedStories.first.id
        : '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  StoryModel? get _coverStory {
    if (widget.selectedStories.isEmpty) return null;
    for (final s in widget.selectedStories) {
      if (s.id == _selectedCoverId) return s;
    }
    return widget.selectedStories.first;
  }

  String _previewUrlFor(StoryModel? story) {
    if (story == null) return '';
    if (story.thumbnailUrl.isNotEmpty) return story.thumbnailUrl;
    return story.mediaUrl;
  }

  Future<void> _submit() async {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) {
      Fluttertoast.showToast(msg: 'Please enter a highlight name');
      return;
    }
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.onCreate(
        title: trimmed,
        coverStoryId: _selectedCoverId,
        isPublic: _isPublic,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
      Fluttertoast.showToast(msg: e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
      Fluttertoast.showToast(msg: 'Failed to create highlight');
    }
  }

  @override
  Widget build(BuildContext context) {
    final coverStory = _coverStory;
    final coverUrl = _previewUrlFor(coverStory);
    final storyCount = widget.selectedStories.length;
    final liveTitle = _titleController.text.trim();
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = (screenWidth - 40).clamp(280.0, 360.0);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          elevation: 16,
          shadowColor: Colors.black.withValues(alpha: 0.25),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: dialogWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top decorative header with close button
                Container(
                  width: dialogWidth,
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFF0F6), Color(0xFFFFFFFF)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_primaryColor, _accentColor],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'New Highlight',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            Text(
                              storyCount == 1
                                  ? '1 story selected'
                                  : '$storyCount stories selected',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        icon: Icon(
                          Icons.close_rounded,
                          color: Colors.grey[600],
                          size: 22,
                        ),
                        splashRadius: 20,
                      ),
                    ],
                  ),
                ),

                // Live circular Highlight preview (just like on Profile!)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(3.5),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  _primaryColor,
                                  _accentColor,
                                  Color(0xFFFF9A44),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: _buildCoverPreview(
                                  coverUrl,
                                  coverStory?.textMetadata ?? '',
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF111827),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: const Text(
                                'Cover',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        liveTitle.isNotEmpty ? liveTitle : 'Highlight Name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: liveTitle.isNotEmpty
                              ? const Color(0xFF111827)
                              : Colors.grey[400],
                        ),
                      ),

                      // Cover switcher when multiple stories are selected
                      if (widget.selectedStories.length > 1) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 46,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            shrinkWrap: true,
                            itemCount: widget.selectedStories.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final item = widget.selectedStories[index];
                              final url = _previewUrlFor(item);
                              final isCover = item.id == _selectedCoverId;
                              return GestureDetector(
                                onTap: _isSubmitting
                                    ? null
                                    : () => setState(
                                        () => _selectedCoverId = item.id,
                                      ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 44,
                                  height: 44,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: isCover
                                          ? _primaryColor
                                          : Colors.grey.shade300,
                                      width: isCover ? 2 : 1,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: _buildCoverPreview(
                                      url,
                                      item.textMetadata,
                                      compact: true,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Name input
                      TextField(
                        controller: _titleController,
                        autofocus: true,
                        enabled: !_isSubmitting,
                        maxLength: 30,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111827),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: 'e.g. Vacation, Memories...',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontWeight: FontWeight.w400,
                          ),
                          prefixIcon: const Icon(
                            Icons.edit_outlined,
                            color: _primaryColor,
                            size: 20,
                          ),
                          suffixIcon: liveTitle.isNotEmpty && !_isSubmitting
                              ? IconButton(
                                  onPressed: () {
                                    _titleController.clear();
                                    setState(() {});
                                  },
                                  icon: Icon(
                                    Icons.cancel_rounded,
                                    color: Colors.grey[400],
                                    size: 18,
                                  ),
                                )
                              : null,
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: _primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Quick name chips
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _suggestions.map((label) {
                            final isPicked =
                                liveTitle.toLowerCase() == label.toLowerCase();
                            return GestureDetector(
                              onTap: _isSubmitting
                                  ? null
                                  : () {
                                      _titleController.text = label;
                                      _titleController.selection =
                                          TextSelection.fromPosition(
                                            TextPosition(offset: label.length),
                                          );
                                      setState(() {});
                                    },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isPicked
                                      ? _primaryColor.withValues(alpha: 0.12)
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: isPicked
                                        ? _primaryColor
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isPicked
                                        ? _primaryColor
                                        : Colors.grey[700],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Visibility toggle row
                      Material(
                        color: const Color(0xFFF8F9FC),
                        borderRadius: BorderRadius.circular(13),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _isSubmitting
                              ? null
                              : () => setState(() => _isPublic = !_isPublic),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isPublic
                                      ? Icons.public_rounded
                                      : Icons.lock_outline_rounded,
                                  size: 18,
                                  color: _primaryColor,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isPublic
                                            ? 'Public Highlight'
                                            : 'Private Highlight',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1F2937),
                                        ),
                                      ),
                                      Text(
                                        _isPublic
                                            ? 'Visible on your profile'
                                            : 'Only visible to you',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _isPublic,
                                  activeThumbColor: _primaryColor,
                                  onChanged: _isSubmitting
                                      ? null
                                      : (val) =>
                                            setState(() => _isPublic = val),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.grey[700],
                                side: BorderSide(color: Colors.grey.shade300),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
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
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: (liveTitle.isEmpty || _isSubmitting)
                                      ? [
                                          _primaryColor.withValues(alpha: 0.45),
                                          _accentColor.withValues(alpha: 0.45),
                                        ]
                                      : [_primaryColor, _accentColor],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: liveTitle.isNotEmpty && !_isSubmitting
                                    ? [
                                        BoxShadow(
                                          color: _primaryColor.withValues(
                                            alpha: 0.28,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 19,
                                        height: 19,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Create Highlight',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                              ),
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
        ),
      ),
    );
  }

  Widget _buildCoverPreview(
    String imageUrl,
    String textFallback, {
    bool compact = false,
  }) {
    if (imageUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: Colors.grey[200]),
        errorWidget: (_, __, ___) => Container(
          color: const Color(0xFFFFF0F6),
          child: Icon(
            Icons.auto_stories_rounded,
            color: _primaryColor,
            size: compact ? 18 : 30,
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      padding: EdgeInsets.all(compact ? 4 : 10),
      child: textFallback.isNotEmpty
          ? Text(
              textFallback,
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 8 : 11,
                fontWeight: FontWeight.w700,
              ),
            )
          : Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: compact ? 18 : 28,
            ),
    );
  }
}
