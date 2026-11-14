import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

class ProfileVerificationPage extends StatelessWidget {
  final ValueNotifier<String> _selectedDocumentTypeNotifier = ValueNotifier<String>('Driver License');
  
  final ValueNotifier<bool> _isFrontCapturedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isBackCapturedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isSelfieCapturedNotifier = ValueNotifier<bool>(false);

  final ValueNotifier<bool> _isFrontLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isBackLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isSelfieLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isSubmittingNotifier = ValueNotifier<bool>(false);

  final ValueNotifier<File?> _frontFileNotifier = ValueNotifier<File?>(null);
  final ValueNotifier<File?> _backFileNotifier = ValueNotifier<File?>(null);
  final ValueNotifier<File?> _selfieFileNotifier = ValueNotifier<File?>(null);

  final ValueNotifier<String?> _frontBase64Notifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _backBase64Notifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _selfieBase64Notifier = ValueNotifier<String?>(null);

  final ImagePicker _picker = ImagePicker();
  final Color primaryColor = const Color(0xfff50083);

  ProfileVerificationPage({super.key});

  void _showDocumentSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'Select Document Type',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                _buildDocTypeTile(context, 'Driver License', 'assets/icons/document1.png'),
                _buildDocTypeTile(context, 'Passport', 'assets/icons/documnet2.png'),
                _buildDocTypeTile(context, 'National ID Card', 'assets/icons/document1.png'),
                _buildDocTypeTile(context, 'Residence Permit', 'assets/icons/documnet2.png'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDocTypeTile(BuildContext context, String type, String iconPath) {
    return ValueListenableBuilder<String>(
      valueListenable: _selectedDocumentTypeNotifier,
      builder: (context, selectedType, _) {
        final isSelected = selectedType == type;
        return ListTile(
          leading: Image.asset(iconPath, width: 28, height: 28),
          title: Text(
            type,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
          ),
          trailing: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? primaryColor : Colors.grey[350]!,
                width: 2,
              ),
              color: isSelected ? primaryColor : Colors.transparent,
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          onTap: () {
            _selectedDocumentTypeNotifier.value = type;
            Navigator.pop(context);
          },
        );
      },
    );
  }

  void _captureImage(BuildContext context, String type) {
    if (type == 'selfie') {
      _pickImageSource(type, ImageSource.camera);
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xfff50083)),
              title: const Text('Take Photo (Camera)'),
              onTap: () {
                Navigator.pop(context);
                _pickImageSource(type, ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Color(0xfff50083)),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImageSource(type, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> _getCompressedBytes(File file) async {
    final Uint8List originalBytes = await file.readAsBytes();
    if (originalBytes.length < 500 * 1024) {
      return originalBytes;
    }
    ui.Codec? codec;
    ui.Image? imageObj;
    try {
      codec = await ui.instantiateImageCodec(
        originalBytes,
        targetWidth: 600,
      );
      final ui.FrameInfo frameInfo = await codec.getNextFrame();
      imageObj = frameInfo.image;
      final byteData = await imageObj.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final compressed = byteData.buffer.asUint8List();
        return compressed;
      }
    } catch (e) {
      debugPrint('Error in fallback UI compression: $e');
    } finally {
      imageObj?.dispose();
      codec?.dispose();
    }
    return originalBytes;
  }

  Future<void> _pickImageSource(String type, ImageSource source) async {
    if (type == 'front') _isFrontLoadingNotifier.value = true;
    if (type == 'back') _isBackLoadingNotifier.value = true;
    if (type == 'selfie') _isSelfieLoadingNotifier.value = true;

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 25,
      );
      if (image != null) {
        final File file = File(image.path);
        final bytes = await _getCompressedBytes(file);
        final base64String = base64Encode(bytes);

        if (type == 'front') {
          _frontFileNotifier.value = file;
          _frontBase64Notifier.value = base64String;
          _isFrontCapturedNotifier.value = true;
        } else if (type == 'back') {
          _backFileNotifier.value = file;
          _backBase64Notifier.value = base64String;
          _isBackCapturedNotifier.value = true;
        } else if (type == 'selfie') {
          _selfieFileNotifier.value = file;
          _selfieBase64Notifier.value = base64String;
          _isSelfieCapturedNotifier.value = true;
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to select or capture image');
    } finally {
      if (type == 'front') _isFrontLoadingNotifier.value = false;
      if (type == 'back') _isBackLoadingNotifier.value = false;
      if (type == 'selfie') _isSelfieLoadingNotifier.value = false;
    }
  }

  Future<void> _submitVerification(BuildContext context) async {
    if (_frontBase64Notifier.value == null || _backBase64Notifier.value == null || _selfieBase64Notifier.value == null) {
      Fluttertoast.showToast(msg: 'Please complete all capture steps.');
      return;
    }

    _isSubmittingNotifier.value = true;

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        Fluttertoast.showToast(msg: 'Session expired. Please log in again.');
        return;
      }

      String apiDocType = 'driver_license';
      final selectedDoc = _selectedDocumentTypeNotifier.value;
      if (selectedDoc == 'Passport') apiDocType = 'passport';
      if (selectedDoc == 'National ID Card') apiDocType = 'national_id';
      if (selectedDoc == 'Residence Permit') apiDocType = 'residence_permit';

      final statusCode = await getIt<ApiClient>().submitProfileVerification(
        documentType: apiDocType,
        documentFrontBase64: _frontBase64Notifier.value!,
        documentBackBase64: _backBase64Notifier.value!,
        selfieBase64: _selfieBase64Notifier.value!,
        accessToken: token,
        documentFrontFile: _frontFileNotifier.value,
        documentBackFile: _backFileNotifier.value,
        selfieFile: _selfieFileNotifier.value,
      );

      if (statusCode == 200 || statusCode == 201) {
        await getIt<AuthLocalDataSource>().saveVerificationPending(true);
        Fluttertoast.showToast(msg: 'Verification Submitted Successfully!');
        if (context.mounted) {
          Navigator.pop(context);
        }
      } else {
        Fluttertoast.showToast(msg: 'Failed to submit verification');
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString().replaceAll('Exception: ', ''));
    } finally {
      _isSubmittingNotifier.value = false;
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWeb = screenWidth > 900;

    Widget buildFormContent(BuildContext context, {bool isWebLayout = false}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isWebLayout) ...[
            // Custom Header (only for mobile, web uses Scaffold AppBar)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xfff50083), size: 22),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text(
                  'Profile Verification',
                  style: TextStyle(
                    color: Color(0xfff50083),
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.verified_user_rounded, color: Color(0xfff50083), size: 24),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEEEEEE)),
            const SizedBox(height: 24),
          ],

          // Verify Your Identity Shield Header Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom Shield Badging
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 80,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.shield,
                      color: Color(0xfff50083),
                      size: 70,
                    ),
                  ),
                  const Positioned(
                    top: 18,
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  Positioned(
                    right: 2,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xfff50083),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verify Your Identity',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E202C),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'To keep our community safe and trustworthy, please capture your documents and a selfie. Your information is secure and encrypted.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Features Info Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xfff50083).withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xfff50083).withValues(alpha: 0.08)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildFeatureInfo(
                  'Secure & Private',
                  'Your data is encrypted\nand protected',
                  Icons.lock_outline_rounded,
                ),
                _buildFeatureInfo(
                  'Used for Verification',
                  'Only used to verify\nyour identity',
                  Icons.verified_user_outlined,
                ),
                _buildFeatureInfo(
                  'Quick & Easy',
                  'Takes less than\n2 minutes',
                  Icons.check_circle_outline_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Step 1: Select Document Type
          ValueListenableBuilder<String>(
            valueListenable: _selectedDocumentTypeNotifier,
            builder: (context, docType, _) {
              return _buildStepTitle('1', 'Select Document Type', docType.isNotEmpty);
            },
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => _showDocumentSelector(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xfff50083).withValues(alpha: 0.3), width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xfff50083).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.badge_outlined,
                      color: Color(0xfff50083),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ValueListenableBuilder<String>(
                    valueListenable: _selectedDocumentTypeNotifier,
                    builder: (context, docType, _) {
                      return Text(
                        docType,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E202C),
                        ),
                      );
                    },
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xfff50083),
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Step 2: Capture Your Documents
          ValueListenableBuilder<bool>(
            valueListenable: _isFrontCapturedNotifier,
            builder: (context, isFrontCaptured, _) {
              return ValueListenableBuilder<bool>(
                valueListenable: _isBackCapturedNotifier,
                builder: (context, isBackCaptured, _) {
                  return _buildStepTitle('2', 'Capture Your Documents', isFrontCaptured && isBackCaptured);
                },
              );
            },
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<String>(
            valueListenable: _selectedDocumentTypeNotifier,
            builder: (context, docType, _) {
              return Row(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _isFrontCapturedNotifier,
                      builder: (context, isCaptured, _) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: _isFrontLoadingNotifier,
                          builder: (context, isLoading, _) {
                            return ValueListenableBuilder<File?>(
                              valueListenable: _frontFileNotifier,
                              builder: (context, file, _) {
                                return _buildCaptureCard(
                                  context,
                                  title: 'Front of $docType',
                                  isCaptured: isCaptured,
                                  isLoading: isLoading,
                                  file: file,
                                  placeholderPath: 'assets/icons/document1.png',
                                  onTap: () => _captureImage(context, 'front'),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _isBackCapturedNotifier,
                      builder: (context, isCaptured, _) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: _isBackLoadingNotifier,
                          builder: (context, isLoading, _) {
                            return ValueListenableBuilder<File?>(
                              valueListenable: _backFileNotifier,
                              builder: (context, file, _) {
                                return _buildCaptureCard(
                                  context,
                                  title: 'Back of $docType',
                                  isCaptured: isCaptured,
                                  isLoading: isLoading,
                                  file: file,
                                  placeholderPath: 'assets/icons/documnet2.png',
                                  onTap: () => _captureImage(context, 'back'),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Step 3: Take a Selfie
          ValueListenableBuilder<bool>(
            valueListenable: _isSelfieCapturedNotifier,
            builder: (context, isSelfieCaptured, _) {
              return _buildStepTitle('3', 'Take a Selfie', isSelfieCaptured);
            },
          ),
          const SizedBox(height: 12),
          Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: _isSelfieCapturedNotifier,
              builder: (context, isSelfieCaptured, _) {
                return ValueListenableBuilder<File?>(
                  valueListenable: _selfieFileNotifier,
                  builder: (context, selfieFile, _) {
                    return ValueListenableBuilder<bool>(
                      valueListenable: _isSelfieLoadingNotifier,
                      builder: (context, isSelfieLoading, _) {
                        return ValueListenableBuilder<bool>(
                          valueListenable: _isSubmittingNotifier,
                          builder: (context, isSubmitting, _) {
                            return Column(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 120,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.grey[200]!, width: 4),
                                        color: Colors.grey[100],
                                      ),
                                      child: ClipOval(
                                        child: isSelfieCaptured && selfieFile != null
                                            ? GestureDetector(
                                                onTap: () {
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => FullScreenFileImageViewer(
                                                        file: selfieFile,
                                                        title: 'Selfie Preview',
                                                      ),
                                                    ),
                                                  );
                                                },
                                                child: Image.file(
                                                  selfieFile,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : Image.asset(
                                                'assets/icons/fachscren.png',
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) => Icon(Icons.person, size: 60, color: Colors.grey[400]),
                                              ),
                                      ),
                                    ),
                                    if (isSelfieLoading)
                                      Positioned.fill(
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Colors.black26,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: CircularProgressIndicator(color: Colors.white),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                isSelfieCaptured
                                    ? Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          ElevatedButton.icon(
                                            onPressed: () {
                                              if (selfieFile != null) {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => FullScreenFileImageViewer(
                                                      file: selfieFile,
                                                      title: 'Selfie Preview',
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            icon: const Icon(Icons.visibility, size: 16),
                                            label: const Text('View'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey[800],
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          ElevatedButton.icon(
                                            onPressed: isSelfieLoading || isSubmitting ? null : () => _captureImage(context, 'selfie'),
                                            icon: const Icon(Icons.replay, size: 16),
                                            label: const Text('Replace'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primaryColor,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : ElevatedButton.icon(
                                        onPressed: isSelfieLoading || isSubmitting ? null : () => _captureImage(context, 'selfie'),
                                        icon: const Icon(Icons.camera_alt, size: 18),
                                        label: const Text('Take Selfie'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: primaryColor,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                        ),
                                      ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 30),

          // Tips Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xfff50083).withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xfff50083).withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: primaryColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tips for best results',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Use a well-lit area and avoid glare or shadows.\nMake sure all details on your document are clear.',
                        style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // Submit Button
          ValueListenableBuilder<bool>(
            valueListenable: _isFrontCapturedNotifier,
            builder: (context, isFrontCaptured, _) {
              return ValueListenableBuilder<bool>(
                valueListenable: _isBackCapturedNotifier,
                builder: (context, isBackCaptured, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _isSelfieCapturedNotifier,
                    builder: (context, isSelfieCaptured, _) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: _isSubmittingNotifier,
                        builder: (context, isSubmitting, _) {
                          final canSubmit = isFrontCaptured && isBackCaptured && isSelfieCaptured && !isSubmitting;
                          return SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: canSubmit ? () => _submitVerification(context) : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                disabledBackgroundColor: Colors.grey[300],
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.check_circle_outline, color: Colors.white),
                                        SizedBox(width: 8),
                                        Text(
                                          'Submit for Verification',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: Colors.grey[500]),
              const SizedBox(width: 6),
              Text(
                'Your information is secure and will never be shared.',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      );
    }

    if (isWeb) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          title: const Text('Profile Verification', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xfff50083)),
            onPressed: () => Navigator.pop(context),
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
                padding: const EdgeInsets.all(32.0),
                child: buildFormContent(context, isWebLayout: true),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, -5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                      child: buildFormContent(context, isWebLayout: false),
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

  Widget _buildFeatureInfo(String title, String subtitle, IconData icon) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xfff50083).withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xfff50083).withValues(alpha: 0.15), width: 1),
            ),
            child: Icon(
              icon,
              color: const Color(0xfff50083),
              size: 16,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E202C),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 8,
                    color: Colors.grey[600],
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTitle(String number, String title, bool isDone) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone ? Colors.green : primaryColor,
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    number,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E202C),
          ),
        ),
      ],
    );
  }

  Widget _buildCaptureCard(
    BuildContext context, {
    required String title,
    required bool isCaptured,
    required bool isLoading,
    required File? file,
    required String placeholderPath,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isCaptured && file != null)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullScreenFileImageViewer(
                            file: file,
                            title: title,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              file,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                            Positioned(
                              right: 4,
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.visibility,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Image.asset(
                      placeholderPath,
                      fit: BoxFit.contain,
                    ),
                  ),
                if (isLoading)
                  const CircularProgressIndicator(color: Color(0xfff50083)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
            child: isCaptured
                ? Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (file != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FullScreenFileImageViewer(
                                    file: file,
                                    title: title,
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.visibility, size: 12),
                          label: const Text(
                            'View',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[800],
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 32),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isLoading || _isSubmittingNotifier.value ? null : onTap,
                          icon: const Icon(Icons.replay, size: 12),
                          label: const Text(
                            'Replace',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 32),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : ElevatedButton.icon(
                    onPressed: isLoading || _isSubmittingNotifier.value ? null : onTap,
                    icon: const Icon(Icons.camera_alt, size: 14),
                    label: const Text(
                      'Capture',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 32),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class FullScreenFileImageViewer extends StatelessWidget {
  final File file;
  final String title;

  const FullScreenFileImageViewer({
    super.key,
    required this.file,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: Image.file(
            file,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}
