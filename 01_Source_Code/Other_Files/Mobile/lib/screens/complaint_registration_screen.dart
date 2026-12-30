import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/demo_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/photo_picker_strip.dart';

class ComplaintRegistrationScreen extends StatefulWidget {
  final DemoStore store;
  final ComplaintDraft draft;
  final VoidCallback onDoneGoTickets;

  const ComplaintRegistrationScreen({
    super.key,
    required this.store,
    required this.draft,
    required this.onDoneGoTickets,
  });

  @override
  State<ComplaintRegistrationScreen> createState() =>
      _ComplaintRegistrationScreenState();
}

class _ComplaintRegistrationScreenState
    extends State<ComplaintRegistrationScreen> {
  int _step =
      0; // 0: Details, 1: Photos & Location, 2: Review & Register, 3: Success
  bool _submitting = false;
  bool _confirmedDeclaration = true;
  StoredComplaint? _registered;

  late ComplaintDraft _draft;
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _titleCtrl = TextEditingController(text: _draft.title);
    _descCtrl = TextEditingController(text: _draft.description);
    _nameCtrl = TextEditingController(
      text: _draft.citizenName.isNotEmpty
          ? _draft.citizenName
          : widget.store.currentUser.fullName,
    );
    _phoneCtrl = TextEditingController(
      text: _draft.citizenPhone.isNotEmpty
          ? _draft.citizenPhone
          : widget.store.citizenPhone,
    );
    _emailCtrl = TextEditingController(
      text: _draft.citizenEmail.isNotEmpty
          ? _draft.citizenEmail
          : widget.store.currentUser.email,
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _syncDraftFields() {
    _draft = _draft.copyWith(
      title: _titleCtrl.text.trim().isNotEmpty
          ? _titleCtrl.text.trim()
          : _draft.title,
      description: _descCtrl.text.trim().isNotEmpty
          ? _descCtrl.text.trim()
          : _draft.description,
      citizenName: _nameCtrl.text.trim(),
      citizenPhone: _phoneCtrl.text.trim(),
      citizenEmail: _emailCtrl.text.trim(),
    );
    widget.store.updateActiveDraft(_draft);
  }

  Future<void> _addPhotos() async {
    final added = await showMultiPhotoOptionsSheet(context);
    if (added.isEmpty) return;
    try {
      await widget.store.addPhotosToDraft(_draft, added);
      if (!mounted) return;
      setState(() {
        _draft = _draft.copyWith(photos: [..._draft.photos, ...added]);
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not upload evidence photos: $error')),
      );
    }
  }

  Future<void> _pickLocation() async {
    final loc = await showLocationPickerSheet(
      context,
      initialLocation: _draft.location,
    );
    if (loc == null) return;
    setState(() {
      _draft = _draft.copyWith(location: loc);
    });
    widget.store.updateActiveDraft(_draft);
  }

  void _nextStep() {
    _syncDraftFields();
    if (_step == 0 &&
        _nameCtrl.text.trim().isEmpty &&
        !_draft.anonymousProtection) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your name or enable identity protection.',
          ),
        ),
      );
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  Future<void> _submit() async {
    if (!_confirmedDeclaration) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm that the complaint details are accurate.',
          ),
        ),
      );
      return;
    }
    _syncDraftFields();
    setState(() => _submitting = true);
    try {
      final record = await widget.store.registerComplaint(_draft);
      if (!mounted) return;
      setState(() {
        _registered = record;
        _step = 3;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit the complaint: $error')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 3 && _registered != null) {
      return _buildSuccessView(_registered!);
    }

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text(
          'Register Complaint',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Column(
        children: [
          _buildStepperHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _step == 0
                    ? _buildStepDetails()
                    : (_step == 1
                          ? _buildStepMediaLocation()
                          : _buildStepReview()),
              ),
            ),
          ),
          _buildBottomNavBar(),
        ],
      ),
    );
  }

  Widget _buildStepperHeader() {
    const labels = ['Details', 'Photos & Map', 'Confirm'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
      child: Row(
        children: List.generate(3, (i) {
          final done = i < _step;
          final current = i == _step;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: (done || current)
                              ? AppColors.buttonGradient
                              : null,
                          color: (done || current) ? null : AppColors.border,
                        ),
                        child: Center(
                          child: done
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: Colors.white,
                                )
                              : Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: current
                                        ? Colors.white
                                        : AppColors.inkSecondary,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          labels[i],
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: current
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: current
                                ? AppColors.inkPrimary
                                : AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      value: done ? 1.0 : (current ? 0.55 : 0.0),
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.violet,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepDetails() {
    return Column(
      key: const ValueKey('step-0'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Complaint Information',
          icon: Icons.edit_note_rounded,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.violet.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: CivicCatalog.byId(_draft.categoryId).bgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      CivicCatalog.byId(_draft.categoryId).icon,
                      size: 20,
                      color: CivicCatalog.byId(_draft.categoryId).color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _draft.categoryName.isNotEmpty
                              ? _draft.categoryName
                              : _draft.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_draft.departmentName} · ${_draft.slaDays}d SLA · ${(_draft.confidence * 100).round()}% match',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_draft.additionalIssues.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.violetSoft.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.call_split_rounded,
                      size: 16,
                      color: AppColors.violet,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Also detected (auto-routed separately): ${_draft.additionalIssues.join(', ')}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.violetDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Complaint Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Detailed Description',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Urgency Level',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((u) {
                final active = _draft.urgency == u;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () =>
                          setState(() => _draft = _draft.copyWith(urgency: u)),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.inkPrimary
                              : AppColors.bgCanvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active
                                ? AppColors.inkPrimary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          u,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Citizen Details',
          icon: Icons.person_outline_rounded,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.badge_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number (for SMS updates)',
                prefixIcon: Icon(Icons.phone_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Hide my identity from field officers',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
              subtitle: const Text(
                'Recommended for sensitive or vigilance reports',
                style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
              ),
              value: _draft.anonymousProtection,
              activeTrackColor: AppColors.violet,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(anonymousProtection: v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepMediaLocation() {
    return Column(
      key: const ValueKey('step-1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: 'Upload Multiple Evidence Photos',
          icon: Icons.collections_rounded,
          children: [
            const Text(
              'Attach wide-angle shots, close-ups, and landmark views. You can upload multiple images at once.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.inkSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            MultiPhotoStrip(
              itemSize: 88,
              photos: _draft.photos,
              onAddTap: _addPhotos,
              onRemove: (id) {
                setState(() {
                  _draft = _draft.copyWith(
                    photos: _draft.photos.where((p) => p.id != id).toList(),
                  );
                });
                widget.store.updateActiveDraft(_draft);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _addPhotos,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.violet,
                side: BorderSide(
                  color: AppColors.violet.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.add_photo_alternate_rounded, size: 19),
              label: Text(
                _draft.photos.isEmpty
                    ? 'Select Multiple Images'
                    : 'Add More Images (${_draft.photos.length} attached)',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Exact Complaint Location',
          icon: Icons.location_on_rounded,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _draft.location != null
                    ? AppColors.successSoft
                    : AppColors.bgCanvas,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _draft.location != null
                      ? AppColors.success.withValues(alpha: 0.35)
                      : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _draft.location != null
                          ? Colors.white
                          : AppColors.violetSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.pin_drop_rounded,
                      color: _draft.location != null
                          ? AppColors.success
                          : AppColors.violet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _draft.location != null
                              ? _draft.location!.shortLabel
                              : 'No location pinned yet',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _draft.location != null
                              ? (_draft.location!.hasGpsCoords
                                    ? '${_draft.location!.address}\n${_draft.location!.coordsLabel}'
                                    : '${_draft.location!.shortLabel}\nTap below to pin exact GPS coordinates')
                              : 'Pin GPS coordinates or choose a ward landmark',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _pickLocation,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.violetSoft,
                foregroundColor: AppColors.violet,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(
                _draft.location == null
                    ? 'Add Location (GPS / Map)'
                    : 'Update Location Pin',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepReview() {
    final cat = CivicCatalog.byId(_draft.categoryId);
    return Column(
      key: const ValueKey('step-2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Crisp Ticket Preview Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: AppColors.cardHeroGradient,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.violet.withValues(alpha: 0.25)),
            boxShadow: AppColors.softShadow(
              color: AppColors.violet,
              opacity: 0.12,
              blur: 24,
              y: 10,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: cat.bgColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(cat.icon, color: cat.color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _draft.categoryName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: cat.color,
                          ),
                        ),
                        Text(
                          _draft.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              _ReviewRow(
                label: 'Department',
                value: '${_draft.departmentName} (${_draft.departmentId})',
              ),
              _ReviewRow(
                label: 'Priority',
                value: '${_draft.urgency} · ${_draft.slaDays}-day SLA',
              ),
              _ReviewRow(
                label: 'Reporter',
                value: _draft.anonymousProtection
                    ? 'Protected / Anonymous'
                    : (_draft.citizenPhone.trim().isNotEmpty
                          ? '${_draft.citizenName} (${_draft.citizenPhone.trim()})'
                          : _draft.citizenName),
              ),
              _ReviewRow(
                label: 'Location',
                value: _draft.location?.address ?? 'Nanded (Default Ward)',
              ),
              _ReviewRow(
                label: 'Evidence',
                value:
                    '${_draft.photos.length} attached photo${_draft.photos.length == 1 ? '' : 's'}',
              ),
              const SizedBox(height: 10),
              Text(
                _draft.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.inkSecondary,
                  height: 1.45,
                ),
              ),
              if (_draft.photos.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 60,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _draft.photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _draft.photos[i].bytes,
                        width: 72,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        CheckboxListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          value: _confirmedDeclaration,
          activeColor: AppColors.violet,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onChanged: (v) => setState(() => _confirmedDeclaration = v ?? false),
          title: const Text(
            'I confirm the above civic complaint details and location are accurate to the best of my knowledge.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppColors.softShadow(opacity: 0.05, blur: 16, y: -4),
      ),
      child: Row(
        children: [
          if (_step > 0) ...[
            OutlinedButton(
              onPressed: _submitting ? null : () => setState(() => _step--),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.inkPrimary,
                side: const BorderSide(color: AppColors.borderStrong),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: const Text(
                'Back',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: SizedBox(
              height: 54,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: AppColors.softShadow(
                    color: AppColors.violet,
                    opacity: 0.30,
                    blur: 18,
                    y: 8,
                  ),
                ),
                child: ElevatedButton(
                  onPressed: _submitting ? null : _nextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(27),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _step == 2
                              ? 'Submit & Register Complaint'
                              : 'Continue →',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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

  Widget _buildSuccessView(StoredComplaint record) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.voiceBackdrop),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.successSoft,
                    boxShadow: AppColors.softShadow(
                      color: AppColors.success,
                      opacity: 0.25,
                      blur: 28,
                      y: 10,
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    size: 54,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Complaint Registered!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Assigned to ${record.departmentName} · SLA target ${record.slaDays} day${record.slaDays > 1 ? 's' : ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'OFFICIAL TRACKING CODE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkMuted,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                record.trackingCode,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.violet,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: record.trackingCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Tracking code copied!'),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.copy_rounded,
                              size: 19,
                              color: AppColors.violet,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: AppColors.border),
                      _ReviewRow(label: 'Issue', value: record.title),
                      _ReviewRow(
                        label: 'Location',
                        value: record.location.shortLabel,
                      ),
                      _ReviewRow(
                        label: 'Evidence',
                        value:
                            '${record.photos.length} photo${record.photos.length == 1 ? '' : 's'} attached',
                      ),
                      _ReviewRow(label: 'Status', value: 'Submitted · Active'),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(27),
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        widget.onDoneGoTickets();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      child: const Text(
                        'Track in My Complaints',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Back to AI Chat',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: AppColors.violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.inkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
