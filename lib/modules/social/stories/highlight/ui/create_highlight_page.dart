import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/modules/social/stories/create_stories_page.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/domain/hightlight_repository.dart';
import 'package:limlit_new/modules/social/stories/highlight/ui/widgets/create_highlight_popup.dart';

class CreateHighlightPage extends StatefulWidget {
  final List<StoryModel> availableStories;
  const CreateHighlightPage({super.key, required this.availableStories});

  @override
  State<CreateHighlightPage> createState() => _CreateHighlightPageState();
}

class _CreateHighlightPageState extends State<CreateHighlightPage> {
  static const Color _primaryColor = Color(0xFFF50083);
  static const Color _accentColor = Color(0xFFFF6B9D);

  final List<String> _selectedIds = [];

  List<StoryModel> get _selectedStories {
    final byId = {for (final s in widget.availableStories) s.id: s};
    return _selectedIds.map((id) => byId[id]).whereType<StoryModel>().toList();
  }

  Future<void> _openCreatePopup() async {
    if (_selectedIds.isEmpty) {
      Fluttertoast.showToast(msg: 'Select at least one story first');
      return;
    }

    final created = await showCreateHighlightPopup(
      context: context,
      selectedStories: _selectedStories,
      onCreate: ({
        required String title,
        required String coverStoryId,
        required bool isPublic,
      }) async {
        await getIt<HighlightRepository>().createHighlight(
          title,
          List<String>.from(_selectedIds),
          coverStoryId: coverStoryId,
          isPublic: isPublic,
        );
        Fluttertoast.showToast(msg: "Highlight '$title' created!");
      },
    );

    if (created == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = _selectedIds.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: _primaryColor,
            size: 22,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        iconTheme: const IconThemeData(color: _primaryColor),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "New Highlight",
              style: TextStyle(
                color: Color(0xFF111827),
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              hasSelection
                  ? "${_selectedIds.length} selected"
                  : "Select stories for your highlight",
              style: TextStyle(
                color: hasSelection ? _primaryColor : Colors.grey[600],
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton(
              onPressed: hasSelection ? _openCreatePopup : null,
              child: Text(
                "Next",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: hasSelection ? _primaryColor : Colors.grey[400],
                ),
              ),
            ),
          ),
        ],
      ),
      body: widget.availableStories.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(6),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: widget.availableStories.length,
                    itemBuilder: (context, index) {
                      final story = widget.availableStories[index];
                      final selectedIndex = _selectedIds.indexOf(story.id);
                      final isSelected = selectedIndex >= 0;
                      final previewUrl = story.thumbnailUrl.isNotEmpty
                          ? story.thumbnailUrl
                          : story.mediaUrl;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(story.id);
                            } else {
                              _selectedIds.add(story.id);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? _primaryColor
                                  : Colors.grey.shade200,
                              width: isSelected ? 2.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (previewUrl.isNotEmpty)
                                CachedNetworkImage(
                                  imageUrl: previewUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) =>
                                      Container(color: Colors.grey[200]),
                                  errorWidget: (context, url, error) =>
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
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFF833AB4),
                                        Color(0xFFFD1D1D),
                                        Color(0xFFFCB045),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    story.textMetadata.isNotEmpty
                                        ? story.textMetadata
                                        : 'Story',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              if (isSelected)
                                Container(
                                  color: _primaryColor.withValues(alpha: 0.16),
                                ),
                              if (story.type == 'video')
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.55,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: 7,
                                right: 7,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? _primaryColor
                                        : Colors.black.withValues(alpha: 0.35),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.8,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: isSelected
                                      ? Text(
                                          '${selectedIndex + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: hasSelection
                                ? const [_primaryColor, _accentColor]
                                : [
                                    _primaryColor.withValues(alpha: 0.35),
                                    _accentColor.withValues(alpha: 0.35),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ElevatedButton(
                          onPressed: hasSelection ? _openCreatePopup : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            hasSelection
                                ? 'Continue (${_selectedIds.length} Selected)'
                                : 'Select Stories to Continue',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_stories_rounded,
                size: 36,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "No stories yet",
              style: TextStyle(
                color: Color(0xFF111827),
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Post a story first, then you can group your favorite moments into a Highlight.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CreateStoryPage()),
                );
                if (mounted) {
                  Navigator.of(context).pop(true);
                }
              },
              icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
              label: const Text(
                "Create a Story",
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
