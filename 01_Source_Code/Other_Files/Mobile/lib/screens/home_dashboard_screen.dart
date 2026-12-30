import 'package:flutter/material.dart';

import '../models/demo_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_orb.dart';
import 'grievance_detail_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  final DemoStore store;
  final VoidCallback onStartChat;
  final VoidCallback onManualSubmit;
  final VoidCallback onOpenTickets;
  final VoidCallback onOpenProfile;

  const HomeDashboardScreen({
    super.key,
    required this.store,
    required this.onStartChat,
    required this.onManualSubmit,
    required this.onOpenTickets,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final firstName = store.currentUser.fullName.split(' ').first;
        final resolvedCount = store.complaints
            .where(
              (item) => item.status == 'Resolved' || item.status == 'Closed',
            )
            .length;
        final activeCount = store.complaints.length - resolvedCount;

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: store.refreshComplaints,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(
                                  'assets/images/jansparsh-logo.jpg',
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'JanSparsh',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Hello, $firstName',
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.inkPrimary,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const Text(
                            'Your district services, in one place.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Profile and settings',
                      onPressed: onOpenProfile,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        fixedSize: const Size(46, 46),
                      ),
                      icon: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _SummaryCard(
                      label: 'My complaints',
                      value: '${store.complaints.length}',
                      icon: Icons.receipt_long_outlined,
                      color: AppColors.violet,
                    ),
                    const SizedBox(width: 10),
                    _SummaryCard(
                      label: 'In progress',
                      value: '$activeCount',
                      icon: Icons.pending_actions_rounded,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 10),
                    _SummaryCard(
                      label: 'Resolved',
                      value: '$resolvedCount',
                      icon: Icons.check_circle_outline_rounded,
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ManualSubmitBanner(onTap: onManualSubmit),
                const SizedBox(height: 16),
                _AssistantBanner(onTap: onStartChat),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent complaints',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onOpenTickets,
                      child: const Text('View all'),
                    ),
                  ],
                ),
                if (store.isLoadingComplaints && store.complaints.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (store.complaintsError != null &&
                    store.complaints.isEmpty)
                  _EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Could not load your complaints',
                    message: store.complaintsError!,
                    actionLabel: 'Try again',
                    onAction: store.refreshComplaints,
                  )
                else if (store.complaints.isEmpty)
                  _EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No complaints yet',
                    message:
                        'Start a conversation to report an issue or submit it manually.',
                    actionLabel: 'Chat with assistant',
                    onAction: onStartChat,
                  )
                else ...[
                  for (final complaint in store.complaints.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ComplaintCard(
                        complaint: complaint,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GrievanceDetailScreen(
                              store: store,
                              complaintId: complaint.id,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 13, 8, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.inkPrimary,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualSubmitBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _ManualSubmitBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const Key('manual_complaint_banner'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.violet.withValues(alpha: 0.35)),
            color: AppColors.violetSoft.withValues(alpha: 0.65),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.violet,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.edit_document,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Submit Complaint Manually',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Quick form — choose category, location & photos',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.violet,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssistantBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _AssistantBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.cardHeroGradient,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.violet.withValues(alpha: 0.2)),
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
              const Row(
                children: [
                  AiOrbWidget(size: 68, style: AiOrbStyle.mascot),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CITIZEN ASSISTANT',
                          style: TextStyle(
                            color: AppColors.violet,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Tell us what needs fixing',
                          style: TextStyle(
                            color: AppColors.inkPrimary,
                            fontSize: 19,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Get help in English, Hindi, or Marathi. Add photos and location, review the details, then submit your complaint.',
                style: TextStyle(
                  color: AppColors.inkSecondary,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.violet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text(
                    'Chat with assistant',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.inkMuted, size: 30),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.inkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.inkSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final StoredComplaint complaint;
  final VoidCallback onTap;

  const _ComplaintCard({required this.complaint, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (complaint.status) {
      'Resolved' || 'Closed' => AppColors.success,
      'In Progress' => AppColors.violet,
      'Reopened' => AppColors.danger,
      _ => AppColors.info,
    };
    final category = CivicCatalog.byId(complaint.categoryId);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: category.bgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(category.icon, color: category.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.trackingCode,
                      style: const TextStyle(
                        color: AppColors.violet,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      complaint.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.inkPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      complaint.location.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  complaint.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
