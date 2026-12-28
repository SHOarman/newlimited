import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_bloc.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_event.dart';
import 'package:limlit_new/modules/social/groups/bloc/group_state.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class CreateGroupPage extends StatelessWidget {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rulesController = TextEditingController();
  final _locationController = TextEditingController();
  final _customCategoryController = TextEditingController();

  final ValueNotifier<String> _privacyLevelNotifier = ValueNotifier<String>('PUBLIC');
  final ValueNotifier<bool> _allowPostApprovalNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<List<String>> _selectedCategoriesNotifier =
      ValueNotifier<List<String>>(['Technology']);

  final List<String> _categories = const [
    'Technology',
    'Programming',
    'Design',
    'Business',
    'Startup',
    'Networking',
    'Community',
    'Education',
    'Sports',
    'Entertainment',
    'Gaming',
    'General',
  ];

  CreateGroupPage({super.key});

  void _toggleCategory(String cat) {
    final current = List<String>.from(_selectedCategoriesNotifier.value);
    final existingIdx = current.indexWhere((c) => c.toLowerCase() == cat.toLowerCase());
    if (existingIdx != -1) {
      if (current.length > 1) {
        current.removeAt(existingIdx);
      }
    } else {
      current.add(cat);
    }
    _selectedCategoriesNotifier.value = current;
  }

  void _addCustomCategory() {
    final raw = _customCategoryController.text.trim();
    if (raw.isEmpty) return;

    final parts = raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;

    final current = List<String>.from(_selectedCategoriesNotifier.value);
    for (final part in parts) {
      final exists = current.any((c) => c.toLowerCase() == part.toLowerCase());
      if (!exists) {
        current.add(part);
      }
    }
    _selectedCategoriesNotifier.value = current;
    _customCategoryController.clear();
  }

  String _buildCategoryString(List<String> categories, {int maxLength = 100}) {
    final buffer = StringBuffer();
    for (final raw in categories) {
      final item = raw.trim();
      if (item.isEmpty) continue;
      if (buffer.isEmpty) {
        buffer.write(
          item.length > maxLength ? item.substring(0, maxLength) : item,
        );
      } else if (buffer.length + 2 + item.length <= maxLength) {
        buffer.write(', ');
        buffer.write(item);
      } else {
        break;
      }
    }
    return buffer.isEmpty ? 'General' : buffer.toString();
  }

  Future<void> _submitForm(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      // Include any typed custom category even if user didn't tap Add
      _addCustomCategory();

      final privacyLevel = _privacyLevelNotifier.value;
      final selectedCategories = _selectedCategoriesNotifier.value.isNotEmpty
          ? _selectedCategoriesNotifier.value
          : ['General'];
      final categoryString = _buildCategoryString(selectedCategories);
      final tagsList = selectedCategories
          .map((c) => c.trim().toLowerCase())
          .where((c) => c.isNotEmpty)
          .toSet()
          .toList();

      final groupData = {
        "name": _nameController.text.trim(),
        "description": _descriptionController.text.trim(),
        "privacy_level": privacyLevel,
        "category": categoryString,
        "location": _locationController.text.trim(),
        "tags": tagsList,
        "rules": _rulesController.text.trim(),
        "allow_post_approval": _allowPostApprovalNotifier.value,
        "invite_only": privacyLevel == 'PRIVATE',
        "group_cover_path": null,
        "avatar_path": null,
      };

      if (context.mounted) {
        context.read<GroupBloc>().add(CreateGroupEvent(groupData));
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
            const SnackBar(content: Text("Group created successfully!"), backgroundColor: Colors.green),
          );
          Navigator.pop(context, true); // Pop back to listing and trigger refresh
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
              "Create Group",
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
                      // Info box explaining cover photo can be added later
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.pink.withValues(alpha: 0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.pink.withValues(alpha: 0.1), width: 1.5),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: primaryColor, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "No Cover Photo Required",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "You can add a cover photo later when updating the group settings.",
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text("Public", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text(
                                          "Anyone can see who's in the group and what they post",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'PRIVATE',
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text("Private", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text(
                                          "Only members can see who's in the group and what they post",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: Colors.grey),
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

                      // Categories (Multi-select + Custom text input)
                      _buildSectionTitle("Categories", Icons.label_outline),
                      const SizedBox(height: 4),
                      Text(
                        "Select one or more categories, or type your own",
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 10),
                      ValueListenableBuilder<List<String>>(
                        valueListenable: _selectedCategoriesNotifier,
                        builder: (context, selected, _) {
                          final customSelected = selected
                              .where((c) => !_categories.any(
                                  (p) => p.toLowerCase() == c.toLowerCase()))
                              .toList();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ..._categories.map((cat) {
                                    final isSelected = selected.any(
                                      (c) => c.toLowerCase() == cat.toLowerCase(),
                                    );
                                    return FilterChip(
                                      label: Text(
                                        cat,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: isSelected
                                              ? primaryColor
                                              : Colors.black87,
                                        ),
                                      ),
                                      selected: isSelected,
                                      onSelected: (_) => _toggleCategory(cat),
                                      selectedColor:
                                          primaryColor.withValues(alpha: 0.12),
                                      checkmarkColor: primaryColor,
                                      backgroundColor: Colors.white,
                                      side: BorderSide(
                                        color: isSelected
                                            ? primaryColor
                                            : Colors.grey[300]!,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    );
                                  }),
                                  ...customSelected.map((customCat) {
                                    return InputChip(
                                      label: Text(
                                        customCat,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: primaryColor,
                                        ),
                                      ),
                                      selected: true,
                                      selectedColor:
                                          primaryColor.withValues(alpha: 0.12),
                                      deleteIconColor: primaryColor,
                                      onDeleted: () => _toggleCategory(customCat),
                                      side: const BorderSide(color: primaryColor),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _customCategoryController,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _addCustomCategory(),
                                      decoration: InputDecoration(
                                        hintText: "Add custom category (e.g. Travel, Photography)...",
                                        hintStyle: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[500],
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                            color: Colors.grey[300]!,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: const BorderSide(
                                            color: primaryColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 46,
                                    child: ElevatedButton(
                                      onPressed: _addCustomCategory,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primaryColor,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                      ),
                                      child: const Text(
                                        "Add",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
                              Icon(Icons.add, size: 20),
                              SizedBox(width: 6),
                              Text("Create Group", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
