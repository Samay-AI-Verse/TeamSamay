import 'package:flutter/material.dart';

import '../models/demo_models.dart';
import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import 'grievance_detail_screen.dart';

class MyGrievancesScreen extends StatefulWidget {
  final DemoStore store;
  final VoidCallback onNewComplaint;

  const MyGrievancesScreen({
    super.key,
    required this.store,
    required this.onNewComplaint,
  });

  @override
  State<MyGrievancesScreen> createState() => _MyGrievancesScreenState();
}

class _MyGrievancesScreenState extends State<MyGrievancesScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
        final query = _searchCtrl.text.trim().toLowerCase();
        final filtered = widget.store.complaints.where((c) {
          final matchesFilter = _filter == 'All' || c.status == _filter;
          final matchesQuery = query.isEmpty ||
              c.trackingCode.toLowerCase().contains(query) ||
              c.title.toLowerCase().contains(query) ||
              c.location.shortLabel.toLowerCase().contains(query);
          return matchesFilter && matchesQuery;
        }).toList();

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Complaints',
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.inkPrimary, letterSpacing: -0.5),
                        ),
                        Text(
                          'Track tickets, SLA & officer updates',
                          style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                        ),
                      ],
                    ),
                    FilledButton.tonalIcon(
                      onPressed: widget.onNewComplaint,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.violetSoft,
                        foregroundColor: AppColors.violet,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search ticket ID (GRV-LIVE-...) or area...',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.inkMuted),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'Submitted', 'In Progress', 'Resolved', 'Closed', 'Reopened'].map((f) {
                    final active = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: active,
                        showCheckmark: false,
                        selectedColor: AppColors.violet,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : AppColors.inkSecondary,
                        ),
                        side: BorderSide(color: active ? AppColors.violet : AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: widget.store.refreshComplaints,
                  child: filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 120),
                            Center(
                              child: Text(
                                'No matching complaints found.',
                                style: TextStyle(
                                  color: AppColors.inkSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (ctx, i) {
                          final g = filtered[i];
                          final cat = CivicCatalog.byId(g.categoryId);
                          final statusColor = _statusColor(g.status);
                          return Material(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(22),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => GrievanceDetailScreen(
                                      store: widget.store,
                                      complaintId: g.id,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: AppColors.border),
                                  boxShadow: AppColors.cardShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: cat.bgColor,
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Icon(cat.icon, color: cat.color, size: 22),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                g.trackingCode,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.violet,
                                                ),
                                              ),
                                              Text(
                                                g.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.inkPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            g.status,
                                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: statusColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      g.aiSummary,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary, height: 1.4),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on_outlined, size: 14, color: AppColors.inkMuted),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            g.location.shortLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary, fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        if (g.photos.isNotEmpty) ...[
                                          const Icon(Icons.photo_library_outlined, size: 14, color: AppColors.violet),
                                          const SizedBox(width: 3),
                                          Text(
                                            '${g.photos.length}',
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.violet),
                                          ),
                                          const SizedBox(width: 10),
                                        ],
                                        Text(
                                          '${g.slaDays}d SLA · ${g.priority}',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkMuted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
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
