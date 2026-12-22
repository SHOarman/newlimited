import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_bloc.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_event.dart';
import 'package:limlit_new/modules/social/profiles/bloc/profile_state.dart';
import 'package:limlit_new/modules/social/profiles/data/model/profile_model.dart';
import 'package:limlit_new/shared/widgets/app_shell.dart';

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

  late final ValueNotifier<String?> _selectedGenderNotifier = ValueNotifier<String?>("male");
  late final ValueNotifier<String?> _selectedRelationshipNotifier = ValueNotifier<String?>("single");
  late final ValueNotifier<bool> _isProfileLockedNotifier = ValueNotifier<bool>(user.isProfileLocked);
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
          print("Profile update successful!"); // Print successful message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Profile updated successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const AppShell()),
            (route) => false,
          );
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField("Full Name", _nameController),
                    _buildTextField("Username", _usernameController),
                    _buildTextField(
                      "Email",
                      _emailController,
                      enabled: false,
                    ),
                    _buildTextField("Phone Number", _phoneController),
                    _buildTextField("Bio", _bioController, maxLines: 3, maxLength: 200),
                    _buildTextField(
                      "About",
                      _aboutController,
                      maxLines: 4,
                    ),

                    ValueListenableBuilder<String?>(
                      valueListenable: _selectedGenderNotifier,
                      builder: (context, gender, _) {
                        return _buildDropdown(
                          "Gender",
                          ["male", "female", "other"],
                          gender,
                          (val) {
                            _selectedGenderNotifier.value = val;
                          },
                        );
                      },
                    ),

                    ValueListenableBuilder<String?>(
                      valueListenable: _selectedRelationshipNotifier,
                      builder: (context, relStatus, _) {
                        return _buildDropdown(
                          "Relationship Status",
                          ["single", "married", "engaged", "complicated"],
                          relStatus,
                          (val) {
                            _selectedRelationshipNotifier.value = val;
                          },
                        );
                      },
                    ),

                    Row(
                      children: [
                        _buildTextField("City", _cityController, flex: 1),
                        const SizedBox(width: 15),
                        _buildTextField(
                          "Country",
                          _countryController,
                          flex: 1,
                        ),
                      ],
                    ),

                    _buildUpdateProfileButton(context, state),
                    const SizedBox(height: 40),
                  ],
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
              body: SafeArea(
                top: false,
                bottom: true,
                child: SingleChildScrollView(
                  child: buildFormContent(context, isWebLayout: false),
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
        fullName: _nameController.text,
        username: _usernameController.text,
        email: null,
        phone: _phoneController.text,
        bio: _bioController.text,
        about: _aboutController.text,
        city: _cityController.text,
        country: _countryController.text,
        gender: _selectedGenderNotifier.value,
        relationshipStatus: _selectedRelationshipNotifier.value,
        isProfileLocked: _isProfileLockedNotifier.value,
        dob: null,
        profilePicture: _profileImageNotifier.value,
        coverPhoto: _coverImageNotifier.value,
      ),
    );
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
    Function(String?) onChanged,
  ) {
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
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
              items: items.map((String val) {
                return DropdownMenuItem<String>(
                  value: val,
                  child: Text(
                    val[0].toUpperCase() + val.substring(1),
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
