import 'package:flutter/material.dart';

import '../models/demo_models.dart';
import '../theme/app_theme.dart';
import 'location_picker_sheet.dart';
import 'photo_picker_strip.dart';

/// Gorgeous inline "pop-like-cart" Complaint Summary Card shown inside the chat
/// whenever Samadhan AI creates or updates a complaint draft.
class ComplaintCartCard extends StatelessWidget {
  final ComplaintDraft draft;
  final VoidCallback onOpenSheet;
  final VoidCallback onProceedRegister;
  final VoidCallback onAddPhotos;
  final VoidCallback onAddLocation;

  const ComplaintCartCard({
    super.key,
    required this.draft,
    required this.onOpenSheet,
    required this.onProceedRegister,
    required this.onAddPhotos,
    required this.onAddLocation,
  });

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'URGENT':
        return AppColors.danger;
      case 'HIGH':
        return const Color(0xFFEA580C);
      case 'LOW':
        return AppColors.success;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = CivicCatalog.byId(draft.categoryId);
    final urgencyColor = _urgencyColor(draft.urgency);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        gradient: AppColors.cardHeroGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: draft.isRegistered
              ? AppColors.success.withValues(alpha: 0.45)
              : AppColors.violet.withValues(alpha: 0.25),
          width: 1.3,
        ),
        boxShadow: AppColors.softShadow(color: AppColors.violet, opacity: 0.12, blur: 24, y: 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top strip with badge & SLA
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: draft.isRegistered ? AppColors.successSoft : AppColors.violetSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        draft.isRegistered ? Icons.verified_rounded : Icons.receipt_long_rounded,
                        size: 14,
                        color: draft.isRegistered ? AppColors.success : AppColors.violet,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        draft.isRegistered
                            ? 'Registered · ${draft.registeredTicketCode ?? ''}'
                            : 'Complaint Card Ready',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: draft.isRegistered ? AppColors.success : AppColors.violet,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    draft.urgency,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: urgencyColor),
                  ),
                ),
              ],
            ),
          ),

          // Main complaint info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                        draft.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkPrimary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${draft.departmentName} · ${draft.slaDays}d SLA · ${(draft.confidence * 100).round()}% AI match',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              draft.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary, height: 1.4),
            ),
          ),

          // Multiple issues detected badge (if AI split 2+ issues)
          if (draft.additionalIssues.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.violetSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.call_split_rounded, size: 14, color: AppColors.violet),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '+${draft.additionalIssues.length} more issue${draft.additionalIssues.length > 1 ? 's' : ''} will be routed separately: ${draft.additionalIssues.join(', ')}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.violetDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),
          // Location + Multiple Photos quick chips row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ActionPill(
                  icon: Icons.location_on_rounded,
                  label: draft.location != null ? draft.location!.shortLabel : 'Add Location',
                  active: draft.location != null,
                  onTap: draft.isRegistered ? onOpenSheet : onAddLocation,
                ),
                _ActionPill(
                  icon: Icons.add_photo_alternate_rounded,
                  label: draft.photos.isNotEmpty
                      ? '${draft.photos.length} Photo${draft.photos.length > 1 ? 's' : ''} (+Add)'
                      : 'Upload Photos',
                  active: draft.photos.isNotEmpty,
                  onTap: draft.isRegistered ? onOpenSheet : onAddPhotos,
                ),
              ],
            ),
          ),

          // Thumbnails preview if multiple photos attached
          if (draft.photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: draft.photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      draft.photos[i].bytes,
                      width: 68,
                      height: 54,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),

          // Bottom action bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onOpenSheet,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  icon: const Icon(Icons.open_in_full_rounded, size: 16),
                  label: const Text('Details', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: draft.isRegistered
                      ? OutlinedButton.icon(
                          onPressed: onOpenSheet,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.success,
                            side: BorderSide(color: AppColors.success.withValues(alpha: 0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          icon: const Icon(Icons.check_circle_rounded, size: 18),
                          label: const Text('View Ticket', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.buttonGradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: AppColors.softShadow(color: AppColors.violet, opacity: 0.25, blur: 14, y: 6),
                          ),
                          child: ElevatedButton.icon(
                            onPressed: onProceedRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                            ),
                            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                            label: const Text(
                              'Register Complaint',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.successSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.success.withValues(alpha: 0.35) : AppColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? AppColors.success : AppColors.violet),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.success : AppColors.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pop-up "Cart" Bottom Sheet displaying the complete crafted complaint
/// with live editing, multi-photo uploads, location pinning, and Registration CTA.
Future<void> showComplaintCartSheet({
  required BuildContext context,
  required ComplaintDraft initialDraft,
  required ValueChanged<ComplaintDraft> onDraftUpdated,
  required ValueChanged<ComplaintDraft> onProceedRegistration,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ComplaintCartModal(
      initialDraft: initialDraft,
      onDraftUpdated: onDraftUpdated,
      onProceedRegistration: onProceedRegistration,
    ),
  );
}

class _ComplaintCartModal extends StatefulWidget {
  final ComplaintDraft initialDraft;
  final ValueChanged<ComplaintDraft> onDraftUpdated;
  final ValueChanged<ComplaintDraft> onProceedRegistration;

  const _ComplaintCartModal({
    required this.initialDraft,
    required this.onDraftUpdated,
    required this.onProceedRegistration,
  });

  @override
  State<_ComplaintCartModal> createState() => _ComplaintCartModalState();
}

class _ComplaintCartModalState extends State<_ComplaintCartModal> {
  late ComplaintDraft _draft;
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialDraft;
    _titleCtrl = TextEditingController(text: _draft.title);
    _descCtrl = TextEditingController(text: _draft.description);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _sync(ComplaintDraft updated) {
    setState(() => _draft = updated);
    widget.onDraftUpdated(updated);
  }

  Future<void> _addPhotos() async {
    final added = await showMultiPhotoOptionsSheet(context);
    if (added.isEmpty) return;
    _sync(_draft.copyWith(photos: [..._draft.photos, ...added]));
  }

  Future<void> _pickLocation() async {
    final loc = await showLocationPickerSheet(context, initialLocation: _draft.location);
    if (loc == null) return;
    _sync(_draft.copyWith(location: loc));
  }

  void _proceed() {
    final finalDraft = _draft.copyWith(
      title: _titleCtrl.text.trim().isNotEmpty ? _titleCtrl.text.trim() : _draft.title,
      description: _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : _draft.description,
    );
    widget.onDraftUpdated(finalDraft);
    Navigator.of(context).pop();
    widget.onProceedRegistration(finalDraft);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final cat = CivicCatalog.byId(_draft.categoryId);

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.52,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Complaint Card',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.inkPrimary),
                          ),
                          Text(
                            'Draft #${_draft.draftId.length > 6 ? _draft.draftId.substring(0, 6).toUpperCase() : _draft.draftId.toUpperCase()} · ${_draft.departmentName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.inkSecondary),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
                  children: [
                    // AI Insight summary banner
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.violet.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: AppColors.violet, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _draft.aiSummary,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.inkPrimary, height: 1.38),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Real AI-detected Category & Department card (no fake hardcoded chips)
                    const Text(
                      'Detected Category & Department',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bgCanvas,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.violet.withValues(alpha: 0.28)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: cat.bgColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(cat.icon, size: 20, color: cat.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _draft.categoryName.isNotEmpty ? _draft.categoryName : _draft.title,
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
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.violetSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _draft.categoryId,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.violet,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_draft.additionalIssues.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.violetSoft.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.violet.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.call_split_rounded, size: 16, color: AppColors.violet),
                                const SizedBox(width: 6),
                                Text(
                                  'Also detected (${_draft.additionalIssues.length}) — auto-routed separately',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.violetDeep,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _draft.additionalIssues
                                  .map(
                                    (issue) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.violet.withValues(alpha: 0.25)),
                                      ),
                                      child: Text(
                                        issue,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.inkPrimary,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Title & Description editable
                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(labelText: 'Complaint Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Detailed Description'),
                    ),
                    const SizedBox(height: 16),

                    // Urgency selector
                    const Text('Priority / Urgency', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSecondary)),
                    const SizedBox(height: 8),
                    Row(
                      children: ['LOW', 'MEDIUM', 'HIGH', 'URGENT'].map((level) {
                        final active = _draft.urgency == level;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              onTap: () => _sync(_draft.copyWith(urgency: level)),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: active ? AppColors.inkPrimary : AppColors.bgCanvas,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: active ? AppColors.inkPrimary : AppColors.border),
                                ),
                                child: Text(
                                  level,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: active ? Colors.white : AppColors.inkSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    // Location card
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Location', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSecondary)),
                        TextButton.icon(
                          onPressed: _pickLocation,
                          icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                          label: Text(_draft.location == null ? 'Add Location' : 'Change'),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: _pickLocation,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _draft.location != null ? AppColors.successSoft : AppColors.bgCanvas,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _draft.location != null
                                ? AppColors.success.withValues(alpha: 0.35)
                                : AppColors.borderStrong,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              color: _draft.location != null ? AppColors.success : AppColors.violet,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _draft.location != null
                                    ? (_draft.location!.hasGpsCoords
                                        ? '${_draft.location!.address}\n${_draft.location!.coordsLabel}'
                                        : '${_draft.location!.shortLabel}\nTap to pin exact GPS location')
                                    : 'Tap to pin exact GPS location or select landmark',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _draft.location != null ? AppColors.inkPrimary : AppColors.inkSecondary,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Multiple photos gallery
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Evidence Photos (${_draft.photos.length})',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSecondary),
                        ),
                        TextButton.icon(
                          onPressed: _addPhotos,
                          icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                          label: const Text('Add Multiple'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    MultiPhotoStrip(
                      photos: _draft.photos,
                      onAddTap: _addPhotos,
                      onRemove: (id) {
                        _sync(
                          _draft.copyWith(
                            photos: _draft.photos.where((p) => p.id != id).toList(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              // Sticky footer CTA
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: const Border(top: BorderSide(color: AppColors.border)),
                  boxShadow: AppColors.softShadow(opacity: 0.05, blur: 16, y: -4),
                ),
                child: SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(27),
                      boxShadow: AppColors.softShadow(color: AppColors.violet, opacity: 0.30, blur: 18, y: 8),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _proceed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                      label: const Text(
                        'Proceed to Registration Flow',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
