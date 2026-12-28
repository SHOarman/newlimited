import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/modules/social/groups/data/models/group_model.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class EditGroupPage extends StatelessWidget {
  final GroupModel group;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _rulesController;
  late final TextEditingController _locationController;

  late final ValueNotifier<String> _privacyLevelNotifier;
  late final ValueNotifier<bool> _allowPostApprovalNotifier;
  late final ValueNotifier<String> _categoryNotifier;
  final ValueNotifier<XFile?> _coverImageNotifier = ValueNotifier<XFile?>(null);

  final List<String> _categories = const [
    'Technology',
    'Programming',
    'Design',
    'Business',
    'Startup',
    'Networking',
    'General'
  ];

  EditGroupPage({super.key, required this.group}) {
    _nameController = TextEditingController(text: group.name);
    _descriptionController = TextEditingController(text: group.description);
    _rulesController = TextEditingController(text: group.rules);
    _locationController = TextEditingController(text: group.location);

    final groupPrivacy = group.privacyLevel.toUpperCase();
    final initialPrivacy = (groupPrivacy == 'PRIVATE' || groupPrivacy == 'PUBLIC') ? groupPrivacy : 'PUBLIC';
    _privacyLevelNotifier = ValueNotifier<String>(initialPrivacy);
    _allowPostApprovalNotifier = ValueNotifier<bool>(group.allowPostApproval);

    final groupCategory = group.category;
    final initialCategory = _categories.firstWhere(
      (c) => c.toLowerCase() == groupCategory.toLowerCase(),
      orElse: () => _categories.contains(groupCategory) ? groupCategory : 'General',
    );
    _categoryNotifier = ValueNotifier<String>(initialCategory);
  }

  Future<void> _pickCoverImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file != null) {
      _coverImageNotifier.value = file;
    }
  }

  Future<void> _submitForm(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final privacyLevel = _privacyLevelNotifier.value;
      final category = _categoryNotifier.value;
      final coverImage = _coverImageNotifier.value;

      final updateData = {
        "name": _nameController.text.trim(),
        "description": _descriptionController.text.trim(),
        "privacy_level": privacyLevel,
        "category": category,
        "location": _locationController.text.trim(),
        "tags": [category.toLowerCase()],
        "rules": _rulesController.text.trim(),
        "allow_post_approval": _allowPostApprovalNotifier.value,
        "invite_only": privacyLevel == 'PRIVATE',
      };

      if (coverImage != null) {
        updateData["cover_photo_path"] = coverImage.path;
      }

      if (context.mounted) {
        context.read<GroupBloc>().add(UpdateGroupEvent(group.id, updateData));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xfff50083);

    return BlocConsumer<GroupBloc, GroupState>(
      listener: (context, state) {
        if (state is GroupDetailsLoaded) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Group updated successfully!"), backgroundColor: Colors.green),
          );
          Navigator.pop(context, true); // Pop back to details and trigger refresh
        } else if (state is GroupFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error), backgroundColor: Colors.red),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is GroupLoading;

        return WebPageFrame(
          maxWidth: 700,
          child: Scaffold(
          backgroundColor: Colors.grey[50],
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              "Edit Group",
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            centerTitle: true,
          ),
          body: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cover photo uploader/editor
                      GestureDetector(
                        onTap: _pickCoverImage,
                        child: ValueListenableBuilder<XFile?>(
                          valueListenable: _coverImageNotifier,
                          builder: (context, coverImage, _) {
                            return Container(
                              height: 180,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.pink.withValues(alpha: 0.02),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.pink.withValues(alpha: 0.1), width: 1.5),
                              ),
                              child: coverImage != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(15),
                                      child: Image.file(
                                        File(coverImage.path),
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: double.infinity,
                                      ),
                                    )
                                  : (group.coverPhotoUrl.isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(15),
                                          child: Image.network(
                                            group.coverPhotoUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                            errorBuilder: (_, __, ___) => _buildPlaceholder(primaryColor),
                                          ),
                                        )
                                      : _buildPlaceholder(primaryColor)),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Group Name Input
                      _buildSectionTitle("Group Name", Icons.people_outline),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        maxLength: 100,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter group name';
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          hintText: "Enter group name...",
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Privacy Picker
                      _buildSectionTitle("Privacy", Icons.shield_outlined),
                      const SizedBox(height: 4),
                      Text(
                        "Choose who can see and join your group",
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<String>(
                        valueListenable: _privacyLevelNotifier,
                        builder: (context, privacyLevel, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: privacyLevel,
                                isExpanded: true,
                                itemHeight: 60,
                                onChanged: (val) {
                                  if (val != null) _privacyLevelNotifier.value = val;
                                },
                                items: const [
                                  DropdownMenuItem(
                                    value: 'PUBLIC',
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text("Public", style: TextStyle(fontWeight: FontWeight.bold)),
                                        Text(
                                          "Anyone can see who's in the group and what they post",
                                          style: TextStyle(fontSize: 11, color: Colors.grey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'PRIVATE',
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text("Private", style: TextStyle(fontWeight: FontWeight.bold)),
                                        Text(
                                          "Only members can see who's in the group and what they post",
                                          style: TextStyle(fontSize: 11, color: Colors.grey),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Description Input
                      _buildSectionTitle("Description", Icons.description_outlined),
                      const SizedBox(height: 4),
                      Text(
                        "Tell people what your group is about",
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        maxLength: 500,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter description';
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          hintText: "Describe this group...",
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Group Rules Input
                      _buildSectionTitle("Group Rules", Icons.gavel_outlined),
                      const SizedBox(height: 4),
                      Text(
                        "Set rules to keep your group a safe and positive space",
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _rulesController,
                        maxLines: 3,
                        maxLength: 1000,
                        decoration: InputDecoration(
                          hintText: "Write group rules...",
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Category Dropdown
                      _buildSectionTitle("Category", Icons.label_outline),
                      const SizedBox(height: 4),
                      Text(
                        "Help people find your group by choosing a category",
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<String>(
                        valueListenable: _categoryNotifier,
                        builder: (context, category, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: category,
                                isExpanded: true,
                                onChanged: (val) {
                                  if (val != null) _categoryNotifier.value = val;
                                },
                                items: _categories.map((cat) {
                                  return DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat),
                                  );
                                }).toList(),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Location Input
                      _buildSectionTitle("Location", Icons.location_on_outlined),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _locationController,
                        maxLength: 100,
                        decoration: InputDecoration(
                          hintText: "Enter location...",
                          counterText: '',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: primaryColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Post Approval Toggle
                      _buildSectionTitle("Post Approval", Icons.verified_user_outlined),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<bool>(
                        valueListenable: _allowPostApprovalNotifier,
                        builder: (context, allowPostApproval, _) {
                          return Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.grey[300]!),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              activeThumbColor: primaryColor,
                              title: const Text(
                                "Require Post Approval",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                "Admins must approve member posts before they appear in the group",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              value: allowPostApproval,
                              onChanged: (val) =>
                                  _allowPostApprovalNotifier.value = val,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 32),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : () => _submitForm(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.save, size: 20),
                              SizedBox(width: 6),
                              Text("Save Changes", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
              if (isLoading)
                Container(
                  color: Colors.black.withValues(alpha: 0.15),
                  child: const Center(
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                ),
            ],
          ),
        ),
        );
      },
    );
  }

  Widget _buildPlaceholder(Color primaryColor) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_rounded, size: 48, color: primaryColor.withValues(alpha: 0.8)),
        const SizedBox(height: 8),
        const Text(
          "Update Cover Photo",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
        ),
        const SizedBox(height: 4),
        Text(
          "Recommended size: 1280x720",
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    const Color primaryColor = Color(0xfff50083);
    return Row(
      children: [
        Icon(icon, size: 20, color: primaryColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
        ),
      ],
    );
  }
}
