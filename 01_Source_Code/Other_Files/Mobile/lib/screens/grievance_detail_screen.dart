import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/demo_models.dart';
import '../models/grievance_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';

class GrievanceDetailScreen extends StatefulWidget {
  final DemoStore store;
  final String complaintId;

  const GrievanceDetailScreen({
    super.key,
    required this.store,
    required this.complaintId,
  });

  @override
  State<GrievanceDetailScreen> createState() => _GrievanceDetailScreenState();
}

class _GrievanceDetailScreenState extends State<GrievanceDetailScreen> {
  final _commentCtrl = TextEditingController();
  GrievanceDetail? _detail;
  Map<String, dynamic>? _escalation;
  bool _loadingDetail = true;
  bool _submittingFeedback = false;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRemoteDetails());
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRemoteDetails() async {
    setState(() {
      _loadingDetail = true;
      _detailError = null;
    });
    try {
      final detail = await widget.store.apiClient.getGrievanceDetail(
        widget.complaintId,
      );
      Map<String, dynamic>? escalation;
      try {
        escalation = await widget.store.apiClient.getEscalationTimeline(
          widget.complaintId,
        );
      } catch (_) {
        // Optional extension endpoint
      }
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _escalation = escalation;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _detailError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingDetail = false);
    }
  }

  Future<void> _submitFeedback({required bool confirmClosed}) async {
    if (_submittingFeedback) return;
    setState(() => _submittingFeedback = true);
    try {
      final comment = _commentCtrl.text.trim();
      await widget.store.updateComplaintFeedback(
        complaintId: widget.complaintId,
        confirmClosed: confirmClosed,
        comment: comment,
      );
      _commentCtrl.clear();
      await _loadRemoteDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            confirmClosed
                ? 'Resolution confirmed. Ticket closed!'
                : 'Dispute recorded and ticket reopened.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit feedback: $e')),
      );
    } finally {
      if (mounted) setState(() => _submittingFeedback = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Resolved':
      case 'Closed':
        return AppColors.success;
      case 'In Progress':
        return AppColors.violet;
      case 'Reopened':
        return AppColors.danger;
      default:
        return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        StoredComplaint? record;
        for (final c in widget.store.complaints) {
          if (c.id == widget.complaintId) {
            record = c;
            break;
          }
        }
        if (record == null && _detail == null) {
          return Scaffold(
            backgroundColor: AppColors.bgCanvas,
            appBar: AppBar(title: const Text('Complaint Detail')),
            body: _loadingDetail
                ? const Center(child: CircularProgressIndicator())
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 40,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _detailError ?? 'Complaint not found.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadRemoteDetails,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
          );
        }

        final remoteSummary = _detail?.grievance;
        final trackingCode =
            remoteSummary?.trackingCode ?? record?.trackingCode ?? '';
        final categoryId =
            remoteSummary?.categoryId ?? record?.categoryId ?? 'C028';
        final cat = CivicCatalog.byId(categoryId);
        final categoryName = record?.categoryName ?? cat.name;
        final title = record?.title ?? cat.name;
        final status = remoteSummary?.status ?? record?.status ?? 'Submitted';
        final priority = remoteSummary?.priority ?? record?.priority ?? 'MEDIUM';
        final slaDays = remoteSummary?.slaDays ?? record?.slaDays ?? 5;
        final identityHiding =
            remoteSummary?.identityHiding ?? record?.identityHiding ?? false;
        final description = (_detail?.complaintText.trim().isNotEmpty ?? false)
            ? _detail!.complaintText.trim()
            : (record?.description.trim().isNotEmpty ?? false)
            ? record!.description
            : 'No description available.';
        final resolutionText =
            (_detail?.resolutionText?.trim().isNotEmpty ?? false)
            ? _detail!.resolutionText!.trim()
            : record?.resolutionText;
        final address = remoteSummary?.broadLocationLocality.isNotEmpty == true
            ? remoteSummary!.broadLocationLocality
            : (record?.location.address ??
                  remoteSummary?.broadLocationTaluka ??
                  '');
        final taluka =
            remoteSummary?.broadLocationTaluka ?? record?.location.taluka ?? '';
        final escalationLevel =
            (_escalation?['escalation_level'] ?? '').toString();
        final escalationEvents =
            ((_escalation?['events'] as List?) ?? const [])
                .whereType<Map<String, dynamic>>()
                .toList();
        final statusHistory = _detail?.statusHistory ?? const [];
        final statusColor = _statusColor(status);

        return Scaffold(
          backgroundColor: AppColors.bgCanvas,
          appBar: AppBar(
            title: Text(
              trackingCode,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            actions: [
              IconButton(
                tooltip: 'Copy Tracking ID',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: trackingCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tracking code copied!')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadRemoteDetails,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _loadRemoteDetails,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (_loadingDetail && _detail == null)
                  const LinearProgressIndicator(),
                if (_detailError != null && _detail == null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Live sync unavailable: $_detailError',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: cat.bgColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(cat.icon, color: cat.color, size: 26),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoryName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: cat.color,
                                  ),
                                ),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ChipBadge(label: status, color: statusColor),
                          _ChipBadge(
                            label: '$priority Priority',
                            color: AppColors.violet,
                          ),
                          _ChipBadge(
                            label: '${slaDays}d SLA',
                            color: AppColors.inkSecondary,
                          ),
                          if (escalationLevel.isNotEmpty &&
                              escalationLevel != 'NONE')
                            _ChipBadge(
                              label: 'Escalation: $escalationLevel',
                              color: AppColors.danger,
                            ),
                        ],
                      ),
                      if (identityHiding) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.shield_rounded,
                                color: AppColors.danger,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Reporter identity is protected from field officers.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.inkPrimary,
                          height: 1.48,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bgCanvas,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: AppColors.violet,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    address,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                  Text(
                                    record != null
                                        ? '$taluka · ${record.location.coordsLabel}'
                                        : taluka,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (record != null && record.photos.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Evidence Photos (${record.photos.length})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 82,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: record.photos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, i) => ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(
                                record!.photos[i].bytes,
                                width: 96,
                                height: 82,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (resolutionText != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.successSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Officer Resolution Note',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                resolutionText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (status == 'Resolved') ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Verify Resolution',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _commentCtrl,
                          enabled: !_submittingFeedback,
                          decoration: const InputDecoration(
                            hintText: 'Optional feedback comment...',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _submittingFeedback
                                    ? null
                                    : () => _submitFeedback(
                                        confirmClosed: true,
                                      ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                child: Text(
                                  _submittingFeedback
                                      ? 'Saving...'
                                      : 'Confirm Closed',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _submittingFeedback
                                    ? null
                                    : () => _submitFeedback(
                                        confirmClosed: false,
                                      ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: BorderSide(
                                    color: AppColors.danger.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                child: const Text(
                                  'Dispute & Reopen',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                if (escalationEvents.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Escalation History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...escalationEvents.map(
                    (ev) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${ev['level'] ?? 'ESCALATED'} · ${ev['target_role'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.danger,
                            ),
                          ),
                          if ((ev['reason'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              ev['reason'].toString(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                const Text(
                  'Status Timeline',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (statusHistory.isNotEmpty)
                  ...statusHistory.asMap().entries.map((entry) {
                    final i = entry.key;
                    final h = entry.value;
                    return _TimelineRow(
                      status: h.newStatus,
                      actor: h.changedByActor,
                      note: (h.notes?.trim().isNotEmpty ?? false)
                          ? h.notes!.trim()
                          : 'Status updated to ${h.newStatus}.',
                      isLast: i == statusHistory.length - 1,
                    );
                  })
                else if (record != null)
                  ...record.timeline.asMap().entries.map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    return _TimelineRow(
                      status: item.status,
                      actor: item.actor,
                      note: item.note,
                      isLast: i == record!.timeline.length - 1,
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final String status;
  final String actor;
  final String note;
  final bool isLast;

  const _TimelineRow({
    required this.status,
    required this.actor,
    required this.note,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isLast ? AppColors.buttonGradient : null,
                  color: isLast ? null : AppColors.violetSoft,
                  border: Border.all(color: AppColors.violet, width: 2),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.borderStrong),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          status,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        actor,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.violet,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _ChipBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
