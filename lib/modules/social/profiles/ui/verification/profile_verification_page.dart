import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/network/api_client.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/auth/data/auth_local_ds.dart';

class ProfileVerificationPage extends StatefulWidget {
  const ProfileVerificationPage({super.key});

  @override
  State<ProfileVerificationPage> createState() =>
      _ProfileVerificationPageState();
}

class _ProfileVerificationPageState extends State<ProfileVerificationPage> {
  static const Color primaryColor = Color(0xFFF50083);

  static const List<({String label, String apiValue, String iconPath})>
  _docOptions = [
    (
      label: 'Driver License',
      apiValue: 'driver_license',
      iconPath: 'assets/icons/document1.png',
    ),
    (
      label: 'Passport',
      apiValue: 'passport',
      iconPath: 'assets/icons/documnet2.png',
    ),
    (
      label: 'Photo ID',
      apiValue: 'photo_id',
      iconPath: 'assets/icons/document1.png',
    ),
  ];

  final ImagePicker _picker = ImagePicker();

  bool _isStatusLoading = true;
  String _verificationStatus = 'not_submitted'; // not_submitted | pending | approved | rejected
  String _rejectionReason = '';
  String _submittedDocType = '';

  String _selectedDocumentType = 'Driver License';
  bool _isFrontLoading = false;
  bool _isBackLoading = false;
  bool _isSelfieLoading = false;
  bool _isSubmitting = false;

  File? _frontFile;
  File? _backFile;
  File? _selfieFile;

  int? _frontSizeBytes;
  int? _backSizeBytes;
  int? _selfieSizeBytes;

  final List<String> _tempPathsToClean = [];

  @override
  void initState() {
    super.initState();
    _loadVerificationStatus();
  }

  @override
  void dispose() {
    for (final path in _tempPathsToClean) {
      try {
        final f = File(path);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    super.dispose();
  }

  String _formatKb(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    final kb = bytes / 1024;
    if (kb >= 1024) {
      return '${(kb / 1024).toStringAsFixed(1)} MB';
    }
    return '${kb.round()} KB';
  }

  Future<void> _loadVerificationStatus() async {
    if (mounted) {
      setState(() => _isStatusLoading = true);
    }
    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _verificationStatus = 'not_submitted';
            _isStatusLoading = false;
          });
        }
        return;
      }

      final res = await getIt<ApiClient>().getProfileVerificationStatus(token);
      final data = res['data'] is Map<String, dynamic>
          ? res['data'] as Map<String, dynamic>
          : res;
      final rawStatus =
          (data['status'] ?? 'not_submitted').toString().trim().toLowerCase();
      final status = switch (rawStatus) {
        'pending' => 'pending',
        'approved' || 'verified' => 'approved',
        'rejected' => 'rejected',
        _ => 'not_submitted',
      };
      final rawReason = (data['rejection_reason'] ?? '').toString().trim();
      final reason =
          (rawReason.isEmpty || rawReason.toLowerCase() == 'null')
              ? ''
              : rawReason;
      final docType = (data['document_type'] ?? '').toString().trim();

      await getIt<AuthLocalDataSource>()
          .saveVerificationPending(status == 'pending');

      if (mounted) {
        setState(() {
          _verificationStatus = status;
          _rejectionReason = reason;
          _submittedDocType = docType;
          _isStatusLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _verificationStatus = 'not_submitted';
          _isStatusLoading = false;
        });
      }
    }
  }

  String _formatDocTypeLabel(String apiValue) {
    for (final opt in _docOptions) {
      if (opt.apiValue == apiValue.toLowerCase()) return opt.label;
    }
    return apiValue;
  }

  String _apiDocumentTypeForLabel(String label) {
    for (final opt in _docOptions) {
      if (opt.label == label) return opt.apiValue;
    }
    return 'driver_license';
  }

  void _showDocumentSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (sheetCtx) {
        return SafeArea(
          child: SingleChildScrollView(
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
                const SizedBox(height: 16),
                ..._docOptions.map(
                  (opt) => _buildDocTypeTile(sheetCtx, opt.label, opt.iconPath),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text(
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

  Widget _buildDocTypeTile(
    BuildContext sheetCtx,
    String type,
    String iconPath,
  ) {
    final isSelected = _selectedDocumentType == type;
    return Material(
      color: Colors.transparent,
      child: ListTile(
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
          setState(() => _selectedDocumentType = type);
          Navigator.pop(sheetCtx);
        },
      ),
    );
  }

  void _captureImage(BuildContext context, String type) {
    if (type == 'selfie') {
      _pickImageSource(type, ImageSource.camera);
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: Colors.white,
      builder: (sheetCtx) => SafeArea(
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: primaryColor),
                title: const Text('Take Photo (Camera)'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickImageSource(type, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: primaryColor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickImageSource(type, ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImageSource(String type, ImageSource source) async {
    setState(() {
      if (type == 'front') _isFrontLoading = true;
      if (type == 'back') _isBackLoading = true;
      if (type == 'selfie') _isSelfieLoading = true;
    });

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (image != null) {
        // Compress natively in background thread (<= 300 KB JPEG, zero UI jank!)
        final compressedFile = await compressImageForUpload(
          image.path,
          maxDimension: type == 'selfie' ? 960 : 1200,
          initialQuality: 74,
          maxBytes: 300 * 1024,
        );
        if (compressedFile.path != image.path) {
          _tempPathsToClean.add(compressedFile.path);
        }
        final sizeBytes = await compressedFile.length();

        if (!mounted) return;
        setState(() {
          if (type == 'front') {
            _frontFile = compressedFile;
            _frontSizeBytes = sizeBytes;
          } else if (type == 'back') {
            _backFile = compressedFile;
            _backSizeBytes = sizeBytes;
          } else if (type == 'selfie') {
            _selfieFile = compressedFile;
            _selfieSizeBytes = sizeBytes;
          }
        });
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Failed to select or capture image');
    } finally {
      if (mounted) {
        setState(() {
          if (type == 'front') _isFrontLoading = false;
          if (type == 'back') _isBackLoading = false;
          if (type == 'selfie') _isSelfieLoading = false;
        });
      }
    }
  }

  Future<void> _submitVerification() async {
    if (_verificationStatus == 'pending' || _verificationStatus == 'approved') {
      Fluttertoast.showToast(msg: 'Already pending or verified');
      return;
    }
    if (_frontFile == null || _backFile == null || _selfieFile == null) {
      Fluttertoast.showToast(msg: 'Please complete all capture steps.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final token = await getIt<AuthLocalDataSource>().getToken();
      if (token == null || token.isEmpty) {
        Fluttertoast.showToast(msg: 'Session expired. Please log in again.');
        return;
      }

      final apiDocType = _apiDocumentTypeForLabel(_selectedDocumentType);

      final statusCode = await getIt<ApiClient>().submitProfileVerification(
        documentType: apiDocType,
        accessToken: token,
        documentFrontFile: _frontFile,
        documentBackFile: _backFile,
        selfieFile: _selfieFile,
      );

      if (statusCode == 200 || statusCode == 201) {
        await getIt<AuthLocalDataSource>().saveVerificationPending(true);
        Fluttertoast.showToast(msg: 'Verification Submitted Successfully!');
        if (mounted) {
          setState(() {
            _verificationStatus = 'pending';
            _rejectionReason = '';
            _submittedDocType = apiDocType;
          });
        }
      } else {
        Fluttertoast.showToast(msg: 'Failed to submit verification');
      }
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        Fluttertoast.showToast(msg: 'Already pending or verified');
        await _loadVerificationStatus();
      } else {
        Fluttertoast.showToast(msg: e.message);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildStatusBadgeCard({
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    required String badgeLabel,
    required String title,
    required String subtitle,
    String? extraDetail,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 40),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badgeLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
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
              color: Colors.grey[700],
              height: 1.45,
            ),
          ),
          if (extraDetail != null && extraDetail.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accentColor.withValues(alpha: 0.2)),
              ),
              child: Text(
                extraDetail,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Back to Profile',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectionBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Previous Request Rejected',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _rejectionReason.isNotEmpty
                      ? 'Reason: $_rejectionReason'
                      : 'Your documents could not be verified. Please upload clearer photos and try again.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[800],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(BuildContext context, {bool isWebLayout = false}) {
    final isFrontCaptured = _frontFile != null;
    final isBackCaptured = _backFile != null;
    final isSelfieCaptured = _selfieFile != null;
    final canSubmit =
        isFrontCaptured && isBackCaptured && isSelfieCaptured && !_isSubmitting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isWebLayout) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: primaryColor,
                  size: 22,
                ),
                onPressed: () => Navigator.pop(context),
              ),
              const Text(
                'Profile Verification',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: primaryColor,
                  size: 22,
                ),
                onPressed: _isStatusLoading ? null : _loadVerificationStatus,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),
          const SizedBox(height: 24),
        ],

        if (_isStatusLoading) ...[
          const SizedBox(height: 80),
          const Center(
            child: CircularProgressIndicator(color: primaryColor),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Checking verification status...',
              style: TextStyle(color: Colors.grey[600], fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 80),
        ] else if (_verificationStatus == 'pending') ...[
          _buildStatusBadgeCard(
            icon: Icons.hourglass_top_rounded,
            accentColor: const Color(0xFFD97706),
            bgColor: const Color(0xFFFFFBEB),
            badgeLabel: 'UNDER REVIEW',
            title: 'Verification Under Review',
            subtitle:
                'We have received your documents and our team is reviewing your request. You will be notified once the review is complete.',
            extraDetail: _submittedDocType.isNotEmpty
                ? 'Document: ${_formatDocTypeLabel(_submittedDocType)}'
                : null,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: null,
              style: ElevatedButton.styleFrom(
                disabledBackgroundColor: Colors.grey[300],
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Under Review',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black45,
                ),
              ),
            ),
          ),
        ] else if (_verificationStatus == 'approved') ...[
          _buildStatusBadgeCard(
            icon: Icons.verified_rounded,
            accentColor: const Color(0xFF1D9BF0),
            bgColor: const Color(0xFFF0F9FF),
            badgeLabel: 'VERIFIED',
            title: 'Your Profile is Verified',
            subtitle:
                'Congratulations! Your identity has been verified and your profile now displays the official verified badge.',
          ),
        ] else ...[
          if (_verificationStatus == 'rejected') _buildRejectionBanner(),

          // Verify Your Identity Shield Header Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 80,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.shield,
                      color: primaryColor,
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
                        color: primaryColor,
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
              color: primaryColor.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primaryColor.withValues(alpha: 0.08)),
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
          _buildStepTitle(
            '1',
            'Select Document Type',
            _selectedDocumentType.isNotEmpty,
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _isSubmitting ? null : () => _showDocumentSelector(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.badge_outlined,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _selectedDocumentType,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E202C),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: primaryColor,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Step 2: Capture Your Documents
          _buildStepTitle(
            '2',
            'Capture Your Documents',
            isFrontCaptured && isBackCaptured,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: RepaintBoundary(
                  child: _buildCaptureCard(
                    context,
                    title: 'Front of $_selectedDocumentType',
                    isCaptured: isFrontCaptured,
                    isLoading: _isFrontLoading,
                    file: _frontFile,
                    sizeLabel: _formatKb(_frontSizeBytes),
                    placeholderPath: 'assets/icons/document1.png',
                    onTap: () => _captureImage(context, 'front'),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: RepaintBoundary(
                  child: _buildCaptureCard(
                    context,
                    title: 'Back of $_selectedDocumentType',
                    isCaptured: isBackCaptured,
                    isLoading: _isBackLoading,
                    file: _backFile,
                    sizeLabel: _formatKb(_backSizeBytes),
                    placeholderPath: 'assets/icons/documnet2.png',
                    onTap: () => _captureImage(context, 'back'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Step 3: Take a Selfie
          _buildStepTitle('3', 'Take a Selfie', isSelfieCaptured),
          const SizedBox(height: 12),
          Center(
            child: Column(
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
                        child: isSelfieCaptured && _selfieFile != null
                            ? GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => FullScreenFileImageViewer(
                                        file: _selfieFile!,
                                        title: 'Selfie Preview',
                                      ),
                                    ),
                                  );
                                },
                                child: Image.file(
                                  _selfieFile!,
                                  fit: BoxFit.cover,
                                  cacheWidth: 300,
                                  filterQuality: FilterQuality.medium,
                                ),
                              )
                            : Image.asset(
                                'assets/icons/fachscren.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.person,
                                  size: 60,
                                  color: Colors.grey[400],
                                ),
                              ),
                      ),
                    ),
                    if (_isSelfieLoading)
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black26,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (isSelfieCaptured && _selfieSizeBytes != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Optimized • ${_formatKb(_selfieSizeBytes)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.green[700],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                isSelfieCaptured
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              if (_selfieFile != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => FullScreenFileImageViewer(
                                      file: _selfieFile!,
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _isSelfieLoading || _isSubmitting
                                ? null
                                : () => _captureImage(context, 'selfie'),
                            icon: const Icon(Icons.replay, size: 16),
                            label: const Text('Replace'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      )
                    : ElevatedButton.icon(
                        onPressed: _isSelfieLoading || _isSubmitting
                            ? null
                            : () => _captureImage(context, 'selfie'),
                        icon: const Icon(Icons.camera_alt, size: 18),
                        label: const Text('Take Selfie'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // Tips Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primaryColor.withValues(alpha: 0.1)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: primaryColor,
                  size: 28,
                ),
                SizedBox(width: 12),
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
                      SizedBox(height: 4),
                      Text(
                        'Use a well-lit area and avoid glare or shadows.\nMake sure all details on your document are clear.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // Submit Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canSubmit ? _submitVerification : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                disabledBackgroundColor: Colors.grey[300],
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _verificationStatus == 'rejected'
                              ? 'Resubmit for Verification'
                              : 'Submit for Verification',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: Colors.grey[500],
              ),
              const SizedBox(width: 6),
              Text(
                'Your information is secure and will never be shared.',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWeb = screenWidth > 900;

    if (isWeb) {
      return Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          title: const Text(
            'Profile Verification',
            style: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: primaryColor),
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
                child: _buildMainContent(context, isWebLayout: true),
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
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, -5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    child: RefreshIndicator(
                      color: primaryColor,
                      onRefresh: _loadVerificationStatus,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24.0,
                          vertical: 20.0,
                        ),
                        child: _buildMainContent(context, isWebLayout: false),
                      ),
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
              color: primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Icon(icon, color: primaryColor, size: 16),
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
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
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
    String sizeLabel = '',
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
                              cacheWidth: 360,
                              filterQuality: FilterQuality.medium,
                            ),
                            if (sizeLabel.isNotEmpty)
                              Positioned(
                                left: 4,
                                bottom: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    sizeLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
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
                  const CircularProgressIndicator(color: primaryColor),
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
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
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
                          onPressed: isLoading || _isSubmitting ? null : onTap,
                          icon: const Icon(Icons.replay, size: 12),
                          label: const Text(
                            'Replace',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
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
                    onPressed: isLoading || _isSubmitting ? null : onTap,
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
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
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
            cacheWidth: 1280,
          ),
        ),
      ),
    );
  }
}
