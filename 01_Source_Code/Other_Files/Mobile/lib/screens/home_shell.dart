import 'package:flutter/material.dart';

import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import 'chat_assistant_screen.dart';
import 'home_dashboard_screen.dart';
import 'manual_complaint_screen.dart';
import 'my_grievances_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  final DemoStore store;

  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _assistantOpen = false;

  void _openAssistant() {
    if (_assistantOpen) return;
    setState(() => _assistantOpen = true);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => ChatAssistantScreen(
              store: widget.store,
              onViewTickets: () {
                Navigator.of(context).pop();
                setState(() => _tabIndex = 1);
              },
            ),
          ),
        )
        .whenComplete(() {
          if (mounted) setState(() => _assistantOpen = false);
        });
  }

  void _openManualSubmit() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManualComplaintScreen(
          store: widget.store,
          onSubmittedGoTickets: () {
            Navigator.of(context).pop();
            setState(() => _tabIndex = 1);
          },
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.bgCanvas,
          body: ProfileScreen(store: widget.store),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeDashboardScreen(
            store: widget.store,
            onStartChat: _openAssistant,
            onManualSubmit: _openManualSubmit,
            onOpenTickets: () => setState(() => _tabIndex = 1),
            onOpenProfile: _openProfile,
          ),
          MyGrievancesScreen(
            store: widget.store,
            onNewComplaint: _openAssistant,
          ),
        ],
      ),
      bottomNavigationBar: _assistantOpen
          ? null
          : _CitizenBottomBar(
              currentIndex: _tabIndex,
              onSelect: (index) {
                if (index == 2) {
                  _openAssistant();
                } else {
                  setState(() => _tabIndex = index);
                }
              },
            ),
    );
  }
}

class _CitizenBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _CitizenBottomBar({required this.currentIndex, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        key: const Key('citizen_bottom_navigation'),
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              selected: currentIndex == 0,
              onTap: () => onSelect(0),
            ),
            _NavItem(
              icon: Icons.receipt_long_rounded,
              label: 'My Complaints',
              selected: currentIndex == 1,
              onTap: () => onSelect(1),
            ),
            _NavItem(
              icon: Icons.chat_bubble_rounded,
              label: 'Assistant',
              selected: false,
              onTap: () => onSelect(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.violet : AppColors.inkMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
