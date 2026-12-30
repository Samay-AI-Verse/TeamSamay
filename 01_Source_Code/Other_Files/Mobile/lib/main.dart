import 'dart:async';

import 'package:flutter/material.dart';

import 'models/grievance_models.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/officer_home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_screen.dart';
import 'services/api_client.dart';
import 'services/demo_store.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.initialize();
  runApp(SamadhanMobileApp(apiClient: SamadhanApiClient()));
}

class SamadhanMobileApp extends StatefulWidget {
  final SamadhanApiClient apiClient;
  final bool skipOnboarding;

  const SamadhanMobileApp({
    super.key,
    required this.apiClient,
    this.skipOnboarding = false,
  });

  @override
  State<SamadhanMobileApp> createState() => _SamadhanMobileAppState();
}

class _SamadhanMobileAppState extends State<SamadhanMobileApp>
    with WidgetsBindingObserver {
  late final DemoStore _store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store = DemoStore(apiClient: widget.apiClient);
    unawaited(_store.restoreSession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.stopPolling();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _store.isAuthenticated) {
      unawaited(NotificationService.instance.syncFromServer(showNew: true));
    }
  }

  void _openLogin(BuildContext context, String language) {
    _store.setLanguage(language);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (loginContext) => LoginScreen(
          api: widget.apiClient,
          initialLanguage: language,
          onGoToRegister: () {
            Navigator.of(loginContext).push(
              MaterialPageRoute<void>(
                builder: (registerContext) => RegisterScreen(
                  api: widget.apiClient,
                  initialLanguage: language,
                  onCitizenRegistered: (user) {
                    _store.setAuthenticatedUser(user);
                    unawaited(_store.refreshComplaints());
                    Navigator.of(
                      registerContext,
                    ).popUntil((route) => route.isFirst);
                  },
                  onGoToLogin: () => Navigator.of(registerContext).pop(),
                ),
              ),
            );
          },
          onAuthenticated: (user) {
            _store.setAuthenticatedUser(user);
            unawaited(_store.refreshComplaints());
            Navigator.of(loginContext).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'JanSparsh',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          builder: (context, child) {
            return ColoredBox(
              color: const Color(0xFFECEBF6),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ClipRect(child: child ?? const SizedBox.shrink()),
                ),
              ),
            );
          },
          home: Builder(
            builder: (homeContext) {
              if (_store.isInitializing) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!_store.isAuthenticated) {
                return OnboardingScreen(
                  initialLanguage: _store.language,
                  onGetStarted: (language) => _openLogin(homeContext, language),
                  onSignInTap: () => _openLogin(homeContext, _store.language),
                );
              }
              if (!_store.hasChosenPortal) {
                return _PortalSelectionScreen(
                  user: _store.currentUser,
                  onSelect: _store.choosePortal,
                  onSignOut: _store.signOut,
                );
              }
              return _store.selectedPortal == 'CITIZEN'
                  ? HomeShell(store: _store)
                  : OfficerHomeShell(
                      api: widget.apiClient,
                      user: _store.currentUser,
                      onSignOut: _store.signOut,
                    );
            },
          ),
        );
      },
    );
  }
}

class _PortalSelectionScreen extends StatelessWidget {
  final UserProfile user;
  final ValueChanged<String> onSelect;
  final VoidCallback onSignOut;

  const _PortalSelectionScreen({
    required this.user,
    required this.onSelect,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final canUseCitizen = user.role == 'CITIZEN';
    final canUseOfficer = const {
      'OFFICER',
      'DEPARTMENT',
      'ADMIN',
    }.contains(user.role);
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(
                Icons.account_balance_rounded,
                color: AppColors.violet,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Welcome, ${user.fullName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.inkPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose how you want to use JanSparsh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 28),
              _PortalCard(
                title: 'Citizen',
                subtitle: 'Report issues and track your complaints',
                icon: Icons.person_outline_rounded,
                enabled: canUseCitizen,
                onTap: () => onSelect('CITIZEN'),
              ),
              const SizedBox(height: 12),
              _PortalCard(
                title: 'Officer',
                subtitle: canUseOfficer
                    ? 'Continue with your approved ${user.role.toLowerCase()} account'
                    : 'Requires a separate approved officer account',
                icon: Icons.badge_outlined,
                enabled: true,
                onTap: () {
                  if (!canUseOfficer) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Officer access requires a separately approved officer account.',
                        ),
                      ),
                    );
                    return;
                  }
                  onSelect('OFFICER');
                },
              ),
              const Spacer(),
              TextButton(onPressed: onSignOut, child: const Text('Sign out')),
            ],
          ),
        ),
      ),
    );
  }
}

class _PortalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _PortalCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.violet, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.inkMuted,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
