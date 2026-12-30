import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/demo_models.dart';
import '../models/grievance_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/photo_picker_strip.dart';

class ManualComplaintScreen extends StatefulWidget {
  final DemoStore store;
  final VoidCallback onSubmittedGoTickets;

  const ManualComplaintScreen({
    super.key,
    required this.store,
    required this.onSubmittedGoTickets,
  });

  @override
  State<ManualComplaintScreen> createState() => _ManualComplaintScreenState();
}

class _ManualComplaintScreenState extends State<ManualComplaintScreen> {
  static const _uuid = Uuid();
  static const List<String> _talukas = [
    'Nanded',
    'Ardhapur',
    'Bhokar',
    'Biloli',
    'Deglur',
    'Dharmabad',
    'Hadgaon',
    'Himayatnagar',
    'Kandhar',
    'Kinwat',
    'Loha',
    'Mahur',
    'Mudkhed',
    'Mukhed',
    'Naigaon',
    'Umri',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();

  List<CategoryPolicy> _categories = const [];
  String _selectedCategoryId = CivicCatalog.categories.first.id;
  String _selectedTaluka = 'Nanded';
  ComplaintLocation? _location;
  List<AttachedPhoto> _photos = [];

  bool _loadingCategories = true;
  bool _submitting = false;
  String? _error;
  GrievanceSummary? _submitted;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCategories());
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _localityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final list = await widget.store.apiClient.listCategories();
      if (!mounted) return;
      setState(() {
        _categories = list;
        if (list.isNotEmpty &&
            !list.any((c) => c.categoryId == _selectedCategoryId)) {
          _selectedCategoryId = list.first.categoryId;
        }
      });
    } catch (_) {
      // Fallback to CivicCatalog.categories smoothly
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _pickLocation() async {
    final loc = await showLocationPickerSheet(
      context,
      initialLocation: _location,
    );
    if (loc == null || !mounted) return;
    setState(() {
      _location = loc;
      if (loc.locality.trim().isNotEmpty) {
        _localityCtrl.text = loc.locality.trim();
      }
      final matchedTaluka = _talukas.firstWhere(
        (t) => t.toLowerCase() == loc.taluka.trim().toLowerCase(),
        orElse: () => _selectedTaluka,
      );
      _selectedTaluka = matchedTaluka;
    });
  }

  Future<void> _addPhotos() async {
    final added = await showMultiPhotoOptionsSheet(context);
    if (added.isEmpty || !mounted) return;
    setState(() {
      _photos = [..._photos, ...added];
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final title = _titleCtrl.text.trim();
      final desc = _descCtrl.text.trim();
      final locality = _localityCtrl.text.trim();
      final fullDescription = title.isNotEmpty ? '$title\n$desc' : desc;
      final locationSummary = [
        if (locality.isNotEmpty) locality,
        _selectedTaluka,
      ].join(', ');
      final gpsLine = _location != null
          ? ' GPS: ${_location!.latitude}, ${_location!.longitude}.'
          : '';

      final draftRes = await widget.store.apiClient.createIntakeDraft(
        text: '$fullDescription\nLocation: $locationSummary.$gpsLine',
        languageMode: 'auto',
      );
      final draftId = draftRes.draftId;
      if (draftId == null || draftId.isEmpty) {
        throw StateError('Could not create complaint draft. Please try again.');
      }

      for (final photo in _photos) {
        await widget.store.apiClient.uploadPhotoAttachment(
          draftId: draftId,
          photo: photo,
        );
      }

      final bundle = await widget.store.apiClient.submitGrievanceBundle(
        draftId: draftId,
        idempotencyKey: 'manual-${_uuid.v4()}',
        confirmedCategoryId: _selectedCategoryId,
        confirmedTaluka: _selectedTaluka,
        confirmedLocality: locality.isNotEmpty ? locality : _selectedTaluka,
        confirmedDescription: fullDescription,
        submitAdditionalIssues: false,
      );

      await widget.store.refreshComplaints();

      if (!mounted) return;
      setState(() => _submitted = bundle.primary);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted != null) {
      return _buildSuccessView(_submitted!);
    }

    final dropdownItems = _categories.isNotEmpty
        ? _categories
              .map(
                (c) => DropdownMenuItem<String>(
                  value: c.categoryId,
                  child: Text(
                    '${c.category} — ${c.subcategory}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              )
              .toList()
        : CivicCatalog.categories
              .map(
                (c) => DropdownMenuItem<String>(
                  value: c.id,
                  child: Text(
                    '${c.name} — ${c.subcategory}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              )
              .toList();

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Manual Complaint',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.inkPrimary,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.violetSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.25),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.edit_document,
                    color: AppColors.violet,
                    size: 26,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Fill in the details below to directly register your complaint — no AI chat needed.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkPrimary,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            _SectionCard(
              title: '1. Issue Details',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      if (_loadingCategories) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategoryId,
                    isExpanded: true,
                    decoration: _inputDecoration('Select category'),
                    items: dropdownItems,
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCategoryId = val);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Short Title (optional)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: _inputDecoration(
                      'e.g. Water pipeline leakage near Bus Stand',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Description *',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descCtrl,
                    minLines: 4,
                    maxLines: 7,
                    decoration: _inputDecoration(
                      'Describe the problem in English, Hindi, or Marathi...',
                    ),
                    validator: (val) {
                      final trimmed = val?.trim() ?? '';
                      if (trimmed.length < 10) {
                        return 'Please enter at least 10 characters describing the issue.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: '2. Location',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Taluka *',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTaluka,
                    isExpanded: true,
                    decoration: _inputDecoration('Select taluka'),
                    items: _talukas
                        .map(
                          (t) => DropdownMenuItem<String>(
                            value: t,
                            child: Text(t),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTaluka = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Locality / Area / Landmark *',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _localityCtrl,
                    decoration: _inputDecoration(
                      'e.g. Shivaji Nagar, Ward 12, Near Temple',
                    ),
                    validator: (val) {
                      if ((val?.trim() ?? '').isEmpty) {
                        return 'Please enter the locality or landmark.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _pickLocation,
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(
                      _location == null
                          ? 'Use GPS / Pick Location'
                          : 'Pinned: ${_location!.shortLabel}',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.violet,
                      side: BorderSide(
                        color: AppColors.violet.withValues(alpha: 0.45),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: '3. Evidence Photos (optional)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_photos.isNotEmpty) ...[
                    MultiPhotoStrip(
                      photos: _photos,
                      onAddTap: _addPhotos,
                      onRemove: (id) {
                        setState(() {
                          _photos = _photos.where((p) => p.id != id).toList();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
                    onPressed: _addPhotos,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _photos.isEmpty
                          ? 'Add Photo Evidence'
                          : 'Add More Photos (${_photos.length})',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.inkPrimary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.violet,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
                label: Text(
                  _submitting ? 'Submitting Complaint...' : 'Submit Complaint',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessView(GrievanceSummary grievance) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: Color(0xFFD1FAE5),
                child: Icon(
                  Icons.check_rounded,
                  size: 46,
                  color: Color(0xFF059669),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Complaint Submitted!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your complaint has been registered and routed to the concerned department.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.inkSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Text(
                      'TRACKING CODE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          grievance.trackingCode,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.violet,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy tracking code',
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: grievance.trackingCode),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Tracking code copied!'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: AppColors.violet,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      'Status: ${grievance.status} · Priority: ${grievance.priority}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: widget.onSubmittedGoTickets,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.violet,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'View My Complaints',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
      filled: true,
      fillColor: AppColors.bgCanvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.violet, width: 1.5),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
