import 'dart:async';

import 'package:flutter/material.dart';

import '../models/grievance_models.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class OfficerHomeShell extends StatefulWidget {
  final SamadhanApiClient api;
  final UserProfile user;
  final VoidCallback onSignOut;

  const OfficerHomeShell({
    super.key,
    required this.api,
    required this.user,
    required this.onSignOut,
  });

  @override
  State<OfficerHomeShell> createState() => _OfficerHomeShellState();
}

class _OfficerHomeShellState extends State<OfficerHomeShell> {
  int _tabIndex = 0;
  bool _loadingQueue = false;
  bool _loadingNotifications = false;
  String? _queueError;
  String? _notifError;
  String _filter = 'MINE'; // MINE | ALL | OPEN
  List<GrievanceSummary> _grievances = const [];
  List<NotificationItem> _notifications = const [];
  Map<String, dynamic>? _hotspots;
  List<Map<String, dynamic>> _securityEvents = const [];
  bool _loadingOps = false;
  String? _opsError;
  StreamSubscription<List<NotificationItem>>? _notifSub;
  Timer? _liveRefreshTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshAll());
    _liveRefreshTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted) return;
      unawaited(_loadQueue());
      unawaited(_loadNotifications());
    });
    _notifSub = NotificationService.instance.onNotificationsUpdated.listen((
      items,
    ) {
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _notifError = null;
      });
    });
  }

  @override
  void dispose() {
    _liveRefreshTimer?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadQueue(), _loadNotifications(), _loadOps()]);
  }

  Future<void> _loadOps() async {
    if (_loadingOps) return;
    setState(() {
      _loadingOps = true;
      _opsError = null;
    });
    try {
      final results = await Future.wait([
        widget.api.getHotspots(),
        widget.api.listSecurityEvents(limit: 20),
      ]);
      if (!mounted) return;
      setState(() {
        _hotspots = results[0] as Map<String, dynamic>;
        _securityEvents = results[1] as List<Map<String, dynamic>>;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _opsError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingOps = false);
    }
  }

  Future<void> _loadQueue() async {
    if (_loadingQueue) return;
    setState(() {
      _loadingQueue = true;
      _queueError = null;
    });
    try {
      final list = await widget.api.officerQueue(
        limit: 100,
      );
      if (!mounted) return;
      setState(() {
        _grievances = list;
        final hasMine = list.any((g) => g.assignedOfficerId == widget.user.id);
        if (_filter == 'MINE' && !hasMine && list.isNotEmpty) {
          _filter = 'ALL';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _queueError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingQueue = false);
    }
  }

  Future<void> _loadNotifications() async {
    if (_loadingNotifications) return;
    setState(() {
      _loadingNotifications = true;
      _notifError = null;
    });
    try {
      final list = await widget.api.myNotifications();
      if (!mounted) return;
      setState(() => _notifications = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _notifError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingNotifications = false);
    }
  }

  Future<void> _markRead(NotificationItem item) async {
    if (item.isRead) return;
    try {
      final updated = await widget.api.markNotificationRead(item.id);
      if (!mounted) return;
      setState(() {
        _notifications = _notifications
            .map((n) => n.id == item.id ? updated : n)
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not mark notification read: $e')),
      );
    }
  }

  List<GrievanceSummary> get _filteredGrievances {
    if (_filter == 'MINE') {
      return _grievances
          .where((g) => g.assignedOfficerId == widget.user.id)
          .toList();
    }
    if (_filter == 'OPEN') {
      return _grievances
          .where((g) => g.status != 'Resolved' && g.status != 'Closed')
          .toList();
    }
    return _grievances;
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  int get _myActiveCount => _grievances
      .where(
        (g) =>
            g.assignedOfficerId == widget.user.id &&
            g.status != 'Resolved' &&
            g.status != 'Closed',
      )
      .length;

  int get _resolvedCount => _grievances
      .where((g) => g.status == 'Resolved' || g.status == 'Closed')
      .length;

  Future<void> _openGrievanceDetail(GrievanceSummary summary) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _OfficerGrievanceDetailScreen(
          api: widget.api,
          summary: summary,
          onUpdated: _loadQueue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _tabIndex == 0
                  ? 'Officer Queue'
                  : (_tabIndex == 1
                        ? 'Live Alerts'
                        : (_tabIndex == 2 ? 'Hotspots & Security' : 'Officer Profile')),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.inkPrimary,
              ),
            ),
            Text(
              '${widget.user.departmentId ?? "Dept"} · ${widget.user.fullName}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshAll,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.violet),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildQueueTab(),
          _buildNotificationsTab(),
          _buildOpsTab(),
          _buildProfileTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() => _tabIndex = idx);
          if (idx == 1) unawaited(_loadNotifications());
          if (idx == 2 && _hotspots == null) unawaited(_loadOps());
        },
        backgroundColor: AppColors.surface,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Queue',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _unreadCount > 0,
              label: Text('$_unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _unreadCount > 0,
              label: Text('$_unreadCount'),
              child: const Icon(Icons.notifications_rounded),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar_rounded),
            label: 'Insights',
          ),
          const NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildQueueTab() {
    final items = _filteredGrievances;
    return RefreshIndicator(
      onRefresh: _loadQueue,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiBox(
                  label: 'My Active',
                  value: '$_myActiveCount',
                  color: AppColors.violet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiBox(
                  label: 'Dept Total',
                  value: '${_grievances.length}',
                  color: const Color(0xFF0284C7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiBox(
                  label: 'Resolved',
                  value: '$_resolvedCount',
                  color: const Color(0xFF059669),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(
                  'Assigned to me (${_grievances.where((g) => g.assignedOfficerId == widget.user.id).length})',
                ),
                selected: _filter == 'MINE',
                onSelected: (_) => setState(() => _filter = 'MINE'),
              ),
              ChoiceChip(
                label: Text('All dept (${_grievances.length})'),
                selected: _filter == 'ALL',
                onSelected: (_) => setState(() => _filter = 'ALL'),
              ),
              ChoiceChip(
                label: Text(
                  'Open (${_grievances.where((g) => g.status != 'Resolved' && g.status != 'Closed').length})',
                ),
                selected: _filter == 'OPEN',
                onSelected: (_) => setState(() => _filter = 'OPEN'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingQueue && _grievances.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_queueError != null)
            _InfoCard(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              text: _queueError!,
            )
          else if (items.isEmpty)
            _InfoCard(
              icon: Icons.inbox_outlined,
              color: AppColors.inkMuted,
              text: _filter == 'MINE'
                  ? 'No complaints are assigned to you yet. Pull down to refresh.'
                  : 'No complaints found for this filter.',
            )
          else
            ...items.map(
              (g) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ComplaintCard(
                  grievance: g,
                  isAssignedToMe: g.assignedOfficerId == widget.user.id,
                  onTap: () => _openGrievanceDetail(g),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationsTab() {
    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (_loadingNotifications && _notifications.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_notifError != null)
            _InfoCard(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              text: _notifError!,
            )
          else if (_notifications.isEmpty)
            const _InfoCard(
              icon: Icons.notifications_none_rounded,
              color: AppColors.inkMuted,
              text: 'No assignment alerts yet. New complaints assigned to you will appear here.',
            )
          else
            ..._notifications.map(
              (n) => Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                color: n.isRead ? AppColors.surface : AppColors.violetSoft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: n.isRead ? AppColors.border : AppColors.violet.withValues(alpha: 0.4),
                  ),
                ),
                child: ListTile(
                  onTap: () => _markRead(n),
                  leading: CircleAvatar(
                    backgroundColor: n.isRead
                        ? AppColors.bgCanvas
                        : AppColors.violet.withValues(alpha: 0.14),
                    child: Icon(
                      n.isRead
                          ? Icons.mark_email_read_outlined
                          : Icons.notifications_active_rounded,
                      color: n.isRead ? AppColors.inkMuted : AppColors.violet,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    n.message,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${n.channel} · ${_formatTime(n.createdAt)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkSecondary,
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

  Widget _buildOpsTab() {
    final clusters = ((_hotspots?['hotspots'] ?? _hotspots?['clusters']) as List?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const [];
    return RefreshIndicator(
      onRefresh: _loadOps,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const Text(
            'Recurring Hotspots (Ext 06)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (_loadingOps && _hotspots == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_opsError != null && _hotspots == null)
            _InfoCard(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              text: _opsError!,
            )
          else if (clusters.isEmpty)
            const _InfoCard(
              icon: Icons.radar_rounded,
              color: AppColors.inkMuted,
              text: 'No recurring hotspot clusters detected right now.',
            )
          else
            ...clusters.take(8).map(
              (c) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _BadgeChip(
                          label: (c['pattern_type'] ?? c['type'] ?? 'HOTSPOT')
                              .toString()
                              .toUpperCase(),
                          color: const Color(0xFFD97706),
                        ),
                        const Spacer(),
                        Text(
                          '${c['case_count'] ?? c['count'] ?? 0} cases',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${c['locality'] ?? ''} · ${c['taluka'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    if ((c['possible_root_cause'] ?? c['summary'] ?? '')
                        .toString()
                        .isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        (c['possible_root_cause'] ?? c['summary']).toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'AI Firewall & Security Log (Ext 02)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (_securityEvents.isEmpty)
            const _InfoCard(
              icon: Icons.verified_user_outlined,
              color: Color(0xFF059669),
              text: 'No blocked prompt injections or security events logged.',
            )
          else
            ..._securityEvents.take(10).map(
              (ev) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: (ev['blocked'] == true)
                        ? AppColors.danger.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _BadgeChip(
                          label: (ev['blocked'] == true) ? 'BLOCKED' : 'REDACTED',
                          color: (ev['blocked'] == true)
                              ? AppColors.danger
                              : const Color(0xFFD97706),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ((ev['attack_types'] as List?)?.join(', ') ??
                                    ev['source_type'] ??
                                    'Security event')
                                .toString(),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((ev['public_redacted_excerpt'] ?? ev['excerpt'] ?? '')
                        .toString()
                        .isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        (ev['public_redacted_excerpt'] ?? ev['excerpt'])
                            .toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    final u = widget.user;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.violetSoft,
                child: Icon(
                  Icons.badge_rounded,
                  size: 34,
                  color: AppColors.violet,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                u.fullName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${u.role} · ${u.departmentId ?? "N/A"}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF065F46),
                  ),
                ),
              ),
              const Divider(height: 28),
              _ProfileRow(icon: Icons.email_outlined, label: 'Official Email', value: u.email),
              const SizedBox(height: 12),
              _ProfileRow(
                icon: Icons.phone_outlined,
                label: 'WhatsApp / Mobile',
                value: u.phoneNumber != null && u.phoneNumber!.isNotEmpty
                    ? '+91 ${u.phoneNumber}'
                    : 'Not set',
              ),
              const SizedBox(height: 12),
              _ProfileRow(
                icon: Icons.apartment_outlined,
                label: 'Department ID',
                value: u.departmentId ?? 'Unassigned',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.violet,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Complaint Alerts',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Get real Android notifications when a complaint is assigned to you — even when the app is closed (background sync every 15 min & live while open).',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.inkSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final ok = await NotificationService.instance
                            .requestPermission();
                        await NotificationService.instance
                            .registerBackgroundWorker();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Background alerts enabled!'
                                  : 'Please allow notifications in Android Settings.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Enable'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await NotificationService.instance
                            .showTestNotification();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Test notification sent!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: const Text('Test Alert'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text(
              'Sign Out',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfficerGrievanceDetailScreen extends StatefulWidget {
  final SamadhanApiClient api;
  final GrievanceSummary summary;
  final Future<void> Function() onUpdated;

  const _OfficerGrievanceDetailScreen({
    required this.api,
    required this.summary,
    required this.onUpdated,
  });

  @override
  State<_OfficerGrievanceDetailScreen> createState() =>
      _OfficerGrievanceDetailScreenState();
}

class _OfficerGrievanceDetailScreenState
    extends State<_OfficerGrievanceDetailScreen> {
  final _noteCtrl = TextEditingController();
  late GrievanceSummary _summary;
  GrievanceDetail? _detail;
  bool _loading = true;
  bool _updating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _summary = widget.summary;
    unawaited(_loadDetail());
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.api.getGrievanceDetail(_summary.id);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _summary = d.grievance;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await widget.api.updateGrievanceStatus(
        id: _summary.id,
        status: newStatus,
        resolutionText: newStatus == 'Resolved' ? _noteCtrl.text : null,
        notes: _noteCtrl.text.trim().isEmpty
            ? 'Updated from Officer mobile app'
            : _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _summary = updated);
      await widget.onUpdated();
      await _loadDetail();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to $newStatus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = _summary;
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: Text(
          g.trackingCode,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: _loading && _detail == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) ...[
                  _InfoCard(
                    icon: Icons.error_outline_rounded,
                    color: AppColors.danger,
                    text: _error!,
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _BadgeChip(label: g.status, color: _statusColor(g.status)),
                          const SizedBox(width: 8),
                          _BadgeChip(label: g.priority, color: _priorityColor(g.priority)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _detail?.complaintText ?? g.aiSummary ?? 'No details available.',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                      const Divider(height: 24),
                      _ProfileRow(
                        icon: Icons.location_on_outlined,
                        label: 'Location',
                        value: '${g.broadLocationLocality}, ${g.broadLocationTaluka}',
                      ),
                      const SizedBox(height: 8),
                      _ProfileRow(
                        icon: Icons.apartment_outlined,
                        label: 'Department / Category',
                        value: '${g.departmentId} · ${g.categoryId}',
                      ),
                      const SizedBox(height: 8),
                      _ProfileRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Assigned Officer',
                        value: g.assignedToLabel ?? 'Unassigned',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Update Complaint Status',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'Add action / resolution note...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: _updating ? null : () => _changeStatus('In Progress'),
                            child: const Text('Mark In Progress'),
                          ),
                          FilledButton(
                            onPressed: _updating ? null : () => _changeStatus('Resolved'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                            ),
                            child: const Text('Mark Resolved'),
                          ),
                          OutlinedButton(
                            onPressed: _updating ? null : () => _changeStatus('Closed'),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_detail != null && _detail!.statusHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Timeline',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._detail!.statusHistory.map(
                    (h) => Card(
                      elevation: 0,
                      color: AppColors.surface,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          '${h.newStatus} · ${h.changedByActor}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        subtitle: h.notes != null && h.notes!.isNotEmpty
                            ? Text(h.notes!, style: const TextStyle(fontSize: 12))
                            : null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final GrievanceSummary grievance;
  final bool isAssignedToMe;
  final VoidCallback onTap;

  const _ComplaintCard({
    required this.grievance,
    required this.isAssignedToMe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isAssignedToMe
                  ? AppColors.violet.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    grievance.trackingCode,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.violet,
                    ),
                  ),
                  const Spacer(),
                  _BadgeChip(
                    label: grievance.priority,
                    color: _priorityColor(grievance.priority),
                  ),
                  const SizedBox(width: 6),
                  _BadgeChip(
                    label: grievance.status,
                    color: _statusColor(grievance.status),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                grievance.aiSummary ?? 'Complaint ${grievance.categoryId}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.inkMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${grievance.broadLocationLocality}, ${grievance.broadLocationTaluka}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
                    ),
                  ),
                  if (isAssignedToMe)
                    const Text(
                      'Assigned to you',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.violet,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final Color color;

  const _BadgeChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.inkSecondary),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _InfoCard({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'Resolved':
      return const Color(0xFF059669);
    case 'Closed':
      return const Color(0xFF64748B);
    case 'In Progress':
      return const Color(0xFF0284C7);
    case 'Pending Human Review':
      return const Color(0xFFD97706);
    default:
      return AppColors.violet;
  }
}

Color _priorityColor(String priority) {
  switch (priority.toUpperCase()) {
    case 'CRITICAL':
      return const Color(0xFFDC2626);
    case 'HIGH':
      return const Color(0xFFEA580C);
    case 'MEDIUM':
      return const Color(0xFF2563EB);
    default:
      return const Color(0xFF64748B);
  }
}

String _formatTime(DateTime dt) {
  final local = dt.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month}/${local.year} $h:$m';
}
