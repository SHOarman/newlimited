import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';

class EditProfilePage extends StatelessWidget {
  final ProfileModel user;

  late final TextEditingController _nameController = TextEditingController(text: user.fullName);
  late final TextEditingController _emailController = TextEditingController(text: user.email);
  late final TextEditingController _phoneController = TextEditingController(text: user.phone);
  late final TextEditingController _bioController = TextEditingController(text: user.bio);
  late final TextEditingController _aboutController = TextEditingController(text: user.about);
  late final TextEditingController _cityController = TextEditingController(text: user.city);
  late final TextEditingController _countryController = TextEditingController(text: user.country);
  late final TextEditingController _usernameController = TextEditingController(text: user.username);
  late final TextEditingController _familyMembersController = TextEditingController(text: user.familyMembers);

  static const List<String> _genderOptions = ["male", "female", "other"];
  static const List<String> _relationshipOptions = [
    "single",
    "in_a_relationship",
    "engaged",
    "married",
    "complicated",
  ];

  late final ValueNotifier<String?> _selectedGenderNotifier = ValueNotifier<String?>(
    _genderOptions.contains(user.gender.toLowerCase())
        ? user.gender.toLowerCase()
        : null,
  );
  late final ValueNotifier<String?> _selectedRelationshipNotifier = ValueNotifier<String?>(
    _relationshipOptions.contains(user.relationshipStatus.toLowerCase())
        ? user.relationshipStatus.toLowerCase()
        : null,
  );
  late final ValueNotifier<DateTime?> _dobNotifier = ValueNotifier<DateTime?>(user.dob);
  late final ValueNotifier<bool> _isProfileLockedNotifier = ValueNotifier<bool>(user.isProfileLocked);
  late final ValueNotifier<List<WorkExperienceModel>> _workExperienceNotifier =
      ValueNotifier<List<WorkExperienceModel>>(List<WorkExperienceModel>.from(user.workExperience));
  late final ValueNotifier<List<EducationDetailModel>> _educationDetailsNotifier =
      ValueNotifier<List<EducationDetailModel>>(List<EducationDetailModel>.from(user.educationDetails));
  late final ValueNotifier<dynamic> _profileImageNotifier = ValueNotifier<dynamic>(null);
  late final ValueNotifier<dynamic> _coverImageNotifier = ValueNotifier<dynamic>(null);

  final Color primaryColor = const Color(0xfff50083);
  final ImagePicker _picker = ImagePicker();

  EditProfilePage({super.key, required this.user});

  Future<void> _pickImage(BuildContext context, bool isProfile) async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 30,
    );
    if (image != null) {
      if (isProfile) {
        if (kIsWeb) {
          _profileImageNotifier.value = image;
        } else {
          final safePath = await ensureJpegPath(image.path, maxDimension: 800, quality: 80);
          _profileImageNotifier.value = File(safePath);
        }
      } else {
        final safePath = kIsWeb
            ? image.path
            : await ensureJpegPath(image.path, maxDimension: 1280, quality: 82);
        if (context.mounted) {
          final croppedFile = await Navigator.push<dynamic>(
            context,
            MaterialPageRoute(
              builder: (_) => CoverFitEditor(imagePath: safePath),
            ),
          );
          if (croppedFile != null) {
            _coverImageNotifier.value = croppedFile;
          }
        }
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is UpdateProfileSuccess) {
          print("Profile update successful!");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Profile updated successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          if (context.canPop()) {
            context.pop(true);
          } else {
            context.go(AppRoutes.home);
          }
        }

        // 🔹 Handle Delete Error
        if (state is DeleteError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error), backgroundColor: Colors.red),
          );
        }

        if (state is UpdateProfileFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error), backgroundColor: Colors.red),
          );
        }
      },
      builder: (context, state) {
        final double screenWidth = MediaQuery.of(context).size.width;
        final bool isWeb = screenWidth > 900;

        Widget buildFormContent(BuildContext context, {bool isWebLayout = false}) {
          return Column(
            children: [
              _buildImageSection(context),

              const SizedBox(height: 20),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: isWebLayout ? 32.0 : 20.0, vertical: isWebLayout ? 16.0 : 0.0),
                child: AutofillGroup(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      "Full Name",
                      _nameController,
                      autofillHints: const [AutofillHints.name],
                    ),
                    _buildTextField(
                      "Username",
                      _usernameController,
                      autofillHints: const [AutofillHints.username],
                    ),
                    _buildTextField(
                      "Email",
                      _emailController,
                      enabled: false,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                    ),
                    _buildTextField(
                      "Phone Number",
                      _phoneController,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                    ),
                    _buildTextField("Bio", _bioController, maxLines: 3, maxLength: 200),
                    _buildTextField(
                      "About",
                      _aboutController,
                      maxLines: 4,
                    ),

                    // Date of Birth picker
                    ValueListenableBuilder<DateTime?>(
                      valueListenable: _dobNotifier,
                      builder: (context, dob, _) {
                        final dobText = dob != null
                            ? "${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}"
                            : "Select Date of Birth";
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Date of Birth"),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: dob ?? DateTime(2000, 1, 1),
                                  firstDate: DateTime(1920),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  _dobNotifier.value = picked;
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.cake_outlined, size: 18, color: primaryColor),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        dobText,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: dob != null ? Colors.black87 : Colors.grey[500],
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.grey),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                        );
                      },
                    ),

                    ValueListenableBuilder<String?>(
                      valueListenable: _selectedGenderNotifier,
                      builder: (context, gender, _) {
                        return _buildDropdown(
                          "Gender",
                          _genderOptions,
                          gender,
                          (val) {
                            _selectedGenderNotifier.value = val;
                          },
                          hint: "Select gender",
                        );
                      },
                    ),

                    ValueListenableBuilder<String?>(
                      valueListenable: _selectedRelationshipNotifier,
                      builder: (context, relStatus, _) {
                        return _buildDropdown(
                          "Relationship Status",
                          _relationshipOptions,
                          relStatus,
                          (val) {
                            _selectedRelationshipNotifier.value = val;
                          },
                          hint: "Select relationship status",
                        );
                      },
                    ),

                    Row(
                      children: [
                        _buildTextField(
                          "City",
                          _cityController,
                          flex: 1,
                          autofillHints: const [AutofillHints.addressCity],
                        ),
                        const SizedBox(width: 15),
                        _buildTextField(
                          "Country",
                          _countryController,
                          flex: 1,
                          autofillHints: const [AutofillHints.countryName],
                        ),
                      ],
                    ),

                    _buildTextField(
                      "Family Members",
                      _familyMembersController,
                      maxLines: 1,
                    ),

                    // Work Experience (Job) Section
                    _buildWorkExperienceEditor(context),
                    const SizedBox(height: 18),

                    // Education Details Section
                    _buildEducationEditor(context),
                    const SizedBox(height: 18),

                    // Profile Lock Switch
                    ValueListenableBuilder<bool>(
                      valueListenable: _isProfileLockedNotifier,
                      builder: (context, isLocked, _) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 22),
                          child: Material(
                            color: const Color(0xFFF9FAFB),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: SwitchListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              activeThumbColor: primaryColor,
                              secondary: Icon(
                                isLocked ? Icons.lock_outline : Icons.lock_open_outlined,
                                color: primaryColor,
                              ),
                              title: const Text(
                                "Lock Profile",
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                "Only accepted friends can see your bio, about details, and posts",
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                              ),
                              value: isLocked,
                              onChanged: (val) => _isProfileLockedNotifier.value = val,
                            ),
                          ),
                        );
                      },
                    ),

                    _buildUpdateProfileButton(context, state),
                    const SizedBox(height: 40),
                  ],
                  ),
                ),
              ),
            ],
          );
        }

        if (isWeb) {
          return Stack(
            children: [
              Scaffold(
                backgroundColor: const Color(0xFFFAFAFA),
                appBar: AppBar(
                  backgroundColor: Colors.white,
                  elevation: 0.5,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: const Text(
                    "Edit Profile",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                body: Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40.0),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 800),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: buildFormContent(context, isWebLayout: true),
                      ),
                    ),
                  ),
                ),
              ),

              // Show Loading Overlay
              if (state is UpdateProfileLoading)
                Container(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        }

        return Stack(
          children: [
            Scaffold(
              backgroundColor: Colors.white,
              appBar: AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083), size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  "Edit Profile",
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              body: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SafeArea(
                  top: false,
                  bottom: true,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    child: buildFormContent(context, isWebLayout: false),
                  ),
                ),
              ),
            ),

            // Show Loading Overlay
            if (state is UpdateProfileLoading)
              Container(
                color: Colors.black26,
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        );
      },
    );
  }



  void _submitForm(BuildContext context) {
    context.read<ProfileBloc>().add(
      UpdateProfileSubmitted(
        fullName: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        email: null,
        phone: _phoneController.text.trim(),
        bio: _bioController.text.trim(),
        about: _aboutController.text.trim(),
        city: _cityController.text.trim(),
        country: _countryController.text.trim(),
        gender: _selectedGenderNotifier.value,
        relationshipStatus: _selectedRelationshipNotifier.value,
        familyMembers: _familyMembersController.text.trim(),
        workExperience: _workExperienceNotifier.value,
        educationDetails: _educationDetailsNotifier.value,
        isProfileLocked: _isProfileLockedNotifier.value,
        dob: _dobNotifier.value,
        profilePicture: _profileImageNotifier.value,
        coverPhoto: _coverImageNotifier.value,
      ),
    );
  }

  Widget _buildWorkExperienceEditor(BuildContext context) {
    return ValueListenableBuilder<List<WorkExperienceModel>>(
      valueListenable: _workExperienceNotifier,
      builder: (context, items, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLabel("Work Experience / Jobs"),
                TextButton.icon(
                  onPressed: () => _showWorkDialog(context),
                  icon: Icon(Icons.add, size: 18, color: primaryColor),
                  label: Text("Add", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  "No work experience added yet",
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
              )
            else
              ...items.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.work_outline, color: primaryColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.role.isNotEmpty ? item.role : "Role",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            if (item.company.isNotEmpty)
                              Text(item.company, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                            if (item.startDate.isNotEmpty || item.endDate.isNotEmpty)
                              Text(
                                "${item.startDate}${item.endDate.isNotEmpty ? ' - ${item.endDate}' : ''}",
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                        onPressed: () => _showWorkDialog(context, existing: item, index: idx),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () {
                          final next = List<WorkExperienceModel>.from(items)..removeAt(idx);
                          _workExperienceNotifier.value = next;
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  String _formatDateYmd(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  InputDecoration _modalInputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
      prefixIcon: Icon(icon, size: 19, color: primaryColor),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  Future<void> _showWorkDialog(
    BuildContext context, {
    WorkExperienceModel? existing,
    int? index,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final companyCtrl = TextEditingController(text: existing?.company ?? '');
    final roleCtrl = TextEditingController(text: existing?.role ?? '');
    final startCtrl = TextEditingController(text: existing?.startDate ?? '');
    final isCurrentlyWorking =
        (existing?.endDate ?? '').toLowerCase() == 'present';
    final endCtrl = TextEditingController(
      text: isCurrentlyWorking ? '' : (existing?.endDate ?? ''),
    );
    bool isPresent = isCurrentlyWorking;

    final saved = await showModalBottomSheet<WorkExperienceModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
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
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.work_outline, color: primaryColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          existing == null ? "Add Work Experience" : "Edit Work Experience",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildLabel("Company"),
                  const SizedBox(height: 6),
                  TextField(
                    controller: companyCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: _modalInputDecoration("e.g. Limlat Inc", Icons.business_outlined),
                  ),
                  const SizedBox(height: 14),
                  _buildLabel("Role / Job Title"),
                  const SizedBox(height: 6),
                  TextField(
                    controller: roleCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: _modalInputDecoration("e.g. Flutter Developer", Icons.badge_outlined),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Start Date"),
                            const SizedBox(height: 6),
                            TextField(
                              controller: startCtrl,
                              readOnly: true,
                              onTap: () async {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final picked = await showDatePicker(
                                  context: sheetCtx,
                                  initialDate: DateTime.tryParse(startCtrl.text) ?? DateTime.now(),
                                  firstDate: DateTime(1970),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
                                );
                                if (picked != null) {
                                  setSheetState(() => startCtrl.text = _formatDateYmd(picked));
                                }
                              },
                              decoration: _modalInputDecoration("YYYY-MM-DD", Icons.calendar_today_outlined),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("End Date"),
                            const SizedBox(height: 6),
                            TextField(
                              controller: endCtrl,
                              readOnly: true,
                              enabled: !isPresent,
                              onTap: isPresent
                                  ? null
                                  : () async {
                                      FocusManager.instance.primaryFocus?.unfocus();
                                      final picked = await showDatePicker(
                                        context: sheetCtx,
                                        initialDate: DateTime.tryParse(endCtrl.text) ?? DateTime.now(),
                                        firstDate: DateTime(1970),
                                        lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                                      );
                                      if (picked != null) {
                                        setSheetState(() => endCtrl.text = _formatDateYmd(picked));
                                      }
                                    },
                              decoration: _modalInputDecoration(
                                isPresent ? "Present" : "YYYY-MM-DD",
                                Icons.event_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: primaryColor,
                    title: const Text(
                      "I currently work here (Present)",
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    value: isPresent,
                    onChanged: (val) {
                      setSheetState(() {
                        isPresent = val ?? false;
                        if (isPresent) endCtrl.clear();
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text("Cancel", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            if (companyCtrl.text.trim().isEmpty && roleCtrl.text.trim().isEmpty) return;
                            Navigator.pop(
                              sheetCtx,
                              WorkExperienceModel(
                                company: companyCtrl.text.trim(),
                                role: roleCtrl.text.trim(),
                                startDate: startCtrl.text.trim(),
                                endDate: isPresent
                                    ? 'Present'
                                    : (endCtrl.text.trim().isEmpty ? 'Present' : endCtrl.text.trim()),
                              ),
                            );
                          },
                          child: const Text("Save", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    FocusManager.instance.primaryFocus?.unfocus();

    if (saved != null) {
      final next = List<WorkExperienceModel>.from(_workExperienceNotifier.value);
      if (index != null && index >= 0 && index < next.length) {
        next[index] = saved;
      } else {
        next.add(saved);
      }
      _workExperienceNotifier.value = next;
    }
  }

  Widget _buildEducationEditor(BuildContext context) {
    return ValueListenableBuilder<List<EducationDetailModel>>(
      valueListenable: _educationDetailsNotifier,
      builder: (context, items, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildLabel("Education"),
                TextButton.icon(
                  onPressed: () => _showEducationDialog(context),
                  icon: Icon(Icons.add, size: 18, color: primaryColor),
                  label: Text("Add", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  "No education added yet",
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
              )
            else
              ...items.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.school_outlined, color: primaryColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.college.isNotEmpty)
                              Text(
                                item.college,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            if (item.school.isNotEmpty)
                              Text(item.school, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                            if (item.startDate.isNotEmpty || item.endDate.isNotEmpty)
                              Text(
                                "${item.startDate}${item.endDate.isNotEmpty ? ' - ${item.endDate}' : ''}",
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                        onPressed: () => _showEducationDialog(context, existing: item, index: idx),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () {
                          final next = List<EducationDetailModel>.from(items)..removeAt(idx);
                          _educationDetailsNotifier.value = next;
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _showEducationDialog(
    BuildContext context, {
    EducationDetailModel? existing,
    int? index,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final schoolCtrl = TextEditingController(text: existing?.school ?? '');
    final collegeCtrl = TextEditingController(text: existing?.college ?? '');
    final startCtrl = TextEditingController(text: existing?.startDate ?? '');
    final endCtrl = TextEditingController(text: existing?.endDate ?? '');

    final saved = await showModalBottomSheet<EducationDetailModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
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
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.school_outlined, color: primaryColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          existing == null ? "Add Education" : "Edit Education",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildLabel("School"),
                  const SizedBox(height: 6),
                  TextField(
                    controller: schoolCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: _modalInputDecoration("e.g. Dhaka Residential Model College", Icons.account_balance_outlined),
                  ),
                  const SizedBox(height: 14),
                  _buildLabel("College / University"),
                  const SizedBox(height: 6),
                  TextField(
                    controller: collegeCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: _modalInputDecoration("e.g. BUET", Icons.school_outlined),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Start Date"),
                            const SizedBox(height: 6),
                            TextField(
                              controller: startCtrl,
                              readOnly: true,
                              onTap: () async {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final picked = await showDatePicker(
                                  context: sheetCtx,
                                  initialDate: DateTime.tryParse(startCtrl.text) ?? DateTime.now(),
                                  firstDate: DateTime(1970),
                                  lastDate: DateTime.now().add(const Duration(days: 365)),
                                );
                                if (picked != null) {
                                  setSheetState(() => startCtrl.text = _formatDateYmd(picked));
                                }
                              },
                              decoration: _modalInputDecoration("YYYY-MM-DD", Icons.calendar_today_outlined),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("End Date"),
                            const SizedBox(height: 6),
                            TextField(
                              controller: endCtrl,
                              readOnly: true,
                              onTap: () async {
                                FocusManager.instance.primaryFocus?.unfocus();
                                final picked = await showDatePicker(
                                  context: sheetCtx,
                                  initialDate: DateTime.tryParse(endCtrl.text) ?? DateTime.now(),
                                  firstDate: DateTime(1970),
                                  lastDate: DateTime.now().add(const Duration(days: 365 * 6)),
                                );
                                if (picked != null) {
                                  setSheetState(() => endCtrl.text = _formatDateYmd(picked));
                                }
                              },
                              decoration: _modalInputDecoration("YYYY-MM-DD", Icons.event_outlined),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text("Cancel", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            if (schoolCtrl.text.trim().isEmpty && collegeCtrl.text.trim().isEmpty) return;
                            Navigator.pop(
                              sheetCtx,
                              EducationDetailModel(
                                school: schoolCtrl.text.trim(),
                                college: collegeCtrl.text.trim(),
                                startDate: startCtrl.text.trim(),
                                endDate: endCtrl.text.trim(),
                              ),
                            );
                          },
                          child: const Text("Save", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    FocusManager.instance.primaryFocus?.unfocus();

    if (saved != null) {
      final next = List<EducationDetailModel>.from(_educationDetailsNotifier.value);
      if (index != null && index >= 0 && index < next.length) {
        next[index] = saved;
      } else {
        next.add(saved);
      }
      _educationDetailsNotifier.value = next;
    }
  }

  Widget _buildImageSection(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: () => _pickImage(context, false),
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ValueListenableBuilder<dynamic>(
                valueListenable: _coverImageNotifier,
                builder: (context, coverImage, _) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      coverImage != null
                          ? (kIsWeb
                              ? Image.network((coverImage as dynamic).path, fit: BoxFit.cover)
                              : Image.file(coverImage as File, fit: BoxFit.cover))
                          : (user.coverPhoto.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: user.coverPhoto,
                                    memCacheWidth: 800,
                                    fadeInDuration: const Duration(milliseconds: 100),
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(color: Colors.grey[200]),
                                    errorWidget: (context, url, error) {
                                      return Container(color: Colors.grey[200]);
                                    },
                                  )
                                : Container(color: Colors.grey[200])),
                      Container(
                        color: Colors.black.withValues(alpha: 0.25),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_enhance, color: Colors.white, size: 30),
                              SizedBox(height: 4),
                              Text(
                                "Change Cover Photo",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 24,
            child: GestureDetector(
              onTap: () => _pickImage(context, true),
              child: ValueListenableBuilder<dynamic>(
                valueListenable: _profileImageNotifier,
                builder: (context, profileImage, _) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: profileImage != null
                              ? (kIsWeb
                                  ? NetworkImage((profileImage as dynamic).path) as ImageProvider
                                  : FileImage(profileImage as File))
                              : (user.profilePicture.isNotEmpty
                                  ? CachedNetworkImageProvider(user.profilePicture, maxWidth: 300) as ImageProvider
                                  : null),
                        ),
                      ),
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int flex = 0,
    bool enabled = true,
    int? maxLength,
    TextInputType? keyboardType,
    Iterable<String>? autofillHints,
  }) {
    Widget field = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: enabled ? Colors.black87 : Colors.black45,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: enabled ? const Color(0xFFF9FAFB) : const Color(0xFFF3F4F6),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );

    return flex > 0 ? Expanded(child: field) : field;
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.black54,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String? value,
    Function(String?) onChanged, {
    String? hint,
  }) {
    String formatLabel(String raw) {
      return raw
          .split('_')
          .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : null,
              hint: hint != null
                  ? Text(hint, style: TextStyle(fontSize: 15, color: Colors.grey[500]))
                  : null,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
              items: items.map((String val) {
                return DropdownMenuItem<String>(
                  value: val,
                  child: Text(
                    formatLabel(val),
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildUpdateProfileButton(BuildContext context, ProfileState state) {
    final bool isLoading = state is UpdateProfileLoading;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        onPressed: isLoading ? null : () => _submitForm(context),
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Text(
                "Update Profile",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}

class CoverFitEditor extends StatelessWidget {
  final String imagePath;
  final GlobalKey _boundaryKey = GlobalKey();

  CoverFitEditor({super.key, required this.imagePath});

  Future<void> _saveCroppedImage(BuildContext context) async {
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final boundary = _boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final buffer = byteData.buffer.asUint8List();
        if (kIsWeb) {
          final croppedXFile = XFile.fromData(buffer, mimeType: 'image/png', name: 'cropped_cover.png');
          if (context.mounted) {
            Navigator.pop(context, croppedXFile);
          }
        } else {
          final tempDir = Directory.systemTemp;
          final tempFile = File('${tempDir.path}/cropped_cover_${DateTime.now().millisecondsSinceEpoch}.png');
          await tempFile.writeAsBytes(buffer);
          if (context.mounted) {
            Navigator.pop(context, tempFile);
          }
        }
      }
    } catch (e) {
      print("Error cropping cover image: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text("Crop & Fit Cover Photo", style: TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () => _saveCroppedImage(context),
            child: const Text("Save", style: TextStyle(color: Color(0xfff50083), fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 30),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  "Pinch to zoom and drag to crop your cover photo",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RepaintBoundary(
                      key: _boundaryKey,
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Container(
                          color: Colors.black,
                          child: InteractiveViewer(
                            minScale: 0.5,
                            maxScale: 6.0,
                            boundaryMargin: const EdgeInsets.all(150),
                            clipBehavior: Clip.antiAlias,
                            child: kIsWeb
                                ? Image.network(imagePath, fit: BoxFit.contain)
                                : Image.file(File(imagePath), fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                    // Grid lines helper (IgnorePointer ensures touches pass to InteractiveViewer)
                    IgnorePointer(
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                          ),
                          child: Stack(
                            children: [
                              // Horizontal lines
                              Align(
                                alignment: const Alignment(0, -0.33),
                                child: Container(height: 0.8, color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              Align(
                                alignment: const Alignment(0, 0.33),
                                child: Container(height: 0.8, color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              // Vertical lines
                              Align(
                                alignment: const Alignment(-0.33, 0),
                                child: Container(width: 0.8, color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              Align(
                                alignment: const Alignment(0.33, 0),
                                child: Container(width: 0.8, color: Colors.white.withValues(alpha: 0.4)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }
}
