import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/core/utils/image_utils.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_bloc.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_event.dart';
import 'package:limlit_new/modules/social/reports/bloc/report_state.dart';
import 'package:limlit_new/shared/widgets/web_centered_container.dart';

class _PickedEvidenceItem {
  final Uint8List previewBytes;
  final Future<XFile> compressedFileFuture;

  _PickedEvidenceItem({
    required this.previewBytes,
    required this.compressedFileFuture,
  });
}

class ReportUserPage extends StatefulWidget {
  final String reportedProfileId;
  final String accessToken;
  final String? reportedUserName;
  final String? editReportId;
  final String? initialReason;
  final String? initialDescription;

  const ReportUserPage({
    super.key,
    required this.reportedProfileId,
    this.accessToken = '',
    this.reportedUserName,
    this.editReportId,
    this.initialReason,
    this.initialDescription,
  });

  bool get isEditMode => (editReportId ?? '').trim().isNotEmpty;

  @override
  State<ReportUserPage> createState() => _ReportUserPageState();
}

class _ReportUserPageState extends State<ReportUserPage> {
  static const Color _primaryColor = Color(0xFFF50083);

  static const List<Map<String, String>> _reasons = [
    {"display": "Spam", "value": "spam"},
    {"display": "Inappropriate Content", "value": "inappropriate"},
    {"display": "Harassment", "value": "harassment"},
    {"display": "Fake Profile", "value": "fake_profile"},
    {"display": "Abuse", "value": "abuse"},
    {"display": "Nudity", "value": "nudity"},
    {"display": "Other", "value": "other"},
  ];

  late String _selectedReason;
  late final TextEditingController _descController;
  final List<_PickedEvidenceItem> _pickedItems = [];
  bool _isPreparingSubmit = false;

  @override
  void initState() {
    super.initState();
    final incoming = (widget.initialReason ?? '').trim().toLowerCase();
    final validValues = _reasons.map((r) => r['value']!).toSet();
    _selectedReason =
        validValues.contains(incoming) ? incoming : 'fake_profile';
    _descController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickEvidenceImages() async {
    try {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (files.isEmpty) return;

      for (final file in files) {
        if (_pickedItems.length >= 5) break;
        final previewBytes = await file.readAsBytes();
        if (previewBytes.isEmpty) continue;

        // Start silent background compression right away so it finishes before
        // submit without showing any compression indicator to the user.
        final compressedFuture = compressXFileForUpload(
          file,
          maxDimension: 1280,
          initialQuality: 72,
          maxBytes: 240 * 1024,
        ).then(
          (result) => XFile.fromData(
            result.bytes,
            name: result.filename,
            mimeType: 'image/jpeg',
          ),
        );

        _pickedItems.add(
          _PickedEvidenceItem(
            previewBytes: previewBytes,
            compressedFileFuture: compressedFuture,
          ),
        );
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick images: $e')),
        );
      }
    }
  }

  void _removeFile(int index) {
    setState(() {
      _pickedItems.removeAt(index);
    });
  }

  Future<void> _submitReport(BuildContext blocContext) async {
    if (_isPreparingSubmit) return;
    setState(() => _isPreparingSubmit = true);
    try {
      final readyFiles = await Future.wait(
        _pickedItems.map((item) => item.compressedFileFuture),
      );
      if (!blocContext.mounted) return;
      if (widget.isEditMode) {
        blocContext.read<ReportBloc>().add(
              UpdateReportSubmitted(
                reportId: widget.editReportId!.trim(),
                reportedProfileId: widget.reportedProfileId,
                reason: _selectedReason,
                description: _descController.text.trim(),
                evidenceFiles: readyFiles,
              ),
            );
      } else {
        blocContext.read<ReportBloc>().add(
              SubmitReport(
                reportedProfileId: widget.reportedProfileId,
                reason: _selectedReason,
                description: _descController.text.trim(),
                fileType: readyFiles.isNotEmpty ? 'image' : '',
                evidenceFiles: readyFiles,
              ),
            );
      }
    } finally {
      if (mounted) setState(() => _isPreparingSubmit = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditMode ? 'Edit Report' : 'Report Profile';

    return BlocProvider(
      create: (context) => ReportBloc(getIt()),
      child: Builder(
        builder: (context) => BlocConsumer<ReportBloc, ReportState>(
          listener: (context, state) {
            if (state is ReportSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.green,
                ),
              );
              Navigator.pop(context, true);
            }
            if (state is ReportFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.error),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading = state is ReportLoading || _isPreparingSubmit;
            return WebPageFrame(
              maxWidth: 680,
              child: Scaffold(
                backgroundColor: Colors.white,
                appBar: AppBar(
                  title: Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  backgroundColor: Colors.white,
                  elevation: 0.5,
                  leading: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: _primaryColor,
                      size: 24,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  iconTheme: const IconThemeData(color: _primaryColor),
                ),
                body: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.reportedUserName != null &&
                                          widget.reportedUserName!
                                              .trim()
                                              .isNotEmpty
                                      ? 'Why are you reporting ${widget.reportedUserName}?'
                                      : 'Why are you reporting this profile?',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your report is confidential and reviewed by our admin team.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                RadioGroup<String>(
                                  groupValue: _selectedReason,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedReason = val);
                                    }
                                  },
                                  child: Column(
                                    children: _reasons
                                        .map(
                                          (r) => RadioListTile<String>(
                                            contentPadding: EdgeInsets.zero,
                                            visualDensity: const VisualDensity(
                                              horizontal: -4,
                                              vertical: -2,
                                            ),
                                            dense: true,
                                            title: Text(
                                              r['display']!,
                                              style: const TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            value: r['value']!,
                                            activeColor: _primaryColor,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Description (optional)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _descController,
                                  maxLines: 4,
                                  decoration: InputDecoration(
                                    hintText:
                                        'Share extra details to help admins review faster...',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 13.5,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: _primaryColor,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Screenshots / Evidence',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: Color(0xFF111827),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Optional • up to 5 photos',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton.icon(
                                      onPressed: _pickedItems.length >= 5
                                          ? null
                                          : _pickEvidenceImages,
                                      icon: const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Add Photos',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: _primaryColor,
                                        backgroundColor:
                                            const Color(0xFFFFF0F6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_pickedItems.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: List.generate(
                                      _pickedItems.length,
                                      (index) {
                                        final item = _pickedItems[index];
                                        return Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.memory(
                                                item.previewBytes,
                                                width: 78,
                                                height: 78,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: -6,
                                              right: -6,
                                              child: GestureDetector(
                                                onTap: () => _removeFile(index),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(3),
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFF111827),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    size: 14,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              top: BorderSide(color: Color(0xFFF3F4F6)),
                            ),
                          ),
                          child: SafeArea(
                            top: false,
                            child: SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: isLoading
                                    ? null
                                    : () => _submitReport(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  widget.isEditMode
                                      ? 'Save Report Changes'
                                      : 'Submit Report',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isLoading)
                      Container(
                        color: Colors.black.withValues(alpha: 0.12),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: _primaryColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}