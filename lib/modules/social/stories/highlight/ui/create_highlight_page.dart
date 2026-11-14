import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/stories/data/model/story_model.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_bloc.dart';
import 'package:limlit_new/modules/social/stories/highlight/bloc/highlight_event.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CreateHighlightPage extends StatefulWidget {
  final List<StoryModel> availableStories;
  const CreateHighlightPage({super.key, required this.availableStories});

  @override
  State<CreateHighlightPage> createState() => _CreateHighlightPageState();
}

class _CreateHighlightPageState extends State<CreateHighlightPage> {
  final List<String> selectedIds = [];
  final TextEditingController titleController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        iconTheme: const IconThemeData(color: Color(0xfff50083)),
        title: const Text(
          "New Highlight",
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton(
            onPressed: selectedIds.isEmpty
                ? null
                : () => _showTitleDialog(context),
            child: Text(
              "Next",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selectedIds.isEmpty ? Colors.grey : Colors.blue,
              ),
            ),
          ),
        ],
      ),
      // 🔹 Check if stories exist. If not, show a message instead of a blank screen
      body: widget.availableStories.isEmpty
          ? _buildEmptyState()
          : GridView.builder(
              padding: const EdgeInsets.all(2),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: widget.availableStories.length,
              itemBuilder: (context, index) {
                final story = widget.availableStories[index];
                final isSelected = selectedIds.contains(story.id);

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      isSelected
                          ? selectedIds.remove(story.id)
                          : selectedIds.add(story.id);
                    });
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Use CachedNetworkImage for better reliability
                      CachedNetworkImage(
                        imageUrl: story.mediaUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Container(color: Colors.grey[200]),
                        errorWidget: (context, url, error) =>
                            const Icon(Icons.error),
                      ),
                      if (isSelected)
                        Container(color: Colors.white.withValues(alpha: 0.4)),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          isSelected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: isSelected
                              ? Colors.blue
                              : Colors.white.withValues(alpha: 0.8),
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            "No stories in your archive yet.",
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  void _showTitleDialog(BuildContext parentContext) {
    // Capture the Bloc before opening the dialog
    final highlightBloc = parentContext.read<HighlightBloc>();

    // Auto-cover: use the first selected story's mediaUrl
    final firstSelectedStory = widget.availableStories.firstWhere(
      (s) => selectedIds.contains(s.id),
      orElse: () => widget.availableStories.first,
    );
    final autoCoverUrl = firstSelectedStory.mediaUrl;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Highlight Name"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Auto cover preview
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: autoCoverUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 120,
                      color: Colors.grey[200],
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 120,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported, color: Colors.grey),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                  ),
                  child: const Text(
                    "Auto Cover",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: titleController,
              autofocus: true,
              decoration: const InputDecoration(hintText: "e.g. Vacation, Food..."),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              if (titleController.text.trim().isNotEmpty) {
                highlightBloc.add(
                  CreateHighlightRequested(titleController.text, selectedIds),
                );
                Navigator.pop(context); // Close dialog
                Navigator.pop(parentContext); // Close page
              }
            },
            child: const Text(
              "Add",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
