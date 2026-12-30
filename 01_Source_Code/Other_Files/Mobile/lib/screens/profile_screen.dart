import 'package:flutter/material.dart';

import '../services/demo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_orb.dart';

class ProfileScreen extends StatelessWidget {
  final DemoStore store;

  const ProfileScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final total = store.complaints.length;
        final resolved = store.complaints
            .where((c) => c.status == 'Resolved' || c.status == 'Closed')
            .length;
        final active = total - resolved;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),

                // Citizen hero card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.cardHeroGradient,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Row(
                    children: [
                      const AiOrbWidget(size: 58, style: AiOrbStyle.mini),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.currentUser.fullName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            Text(
                              store.currentUser.email,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.violetSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'Connected to JanSparsh',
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
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Quick stats
                Row(
                  children: [
                    _StatBox(
                      label: 'Total',
                      value: '$total',
                      color: AppColors.violet,
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      label: 'Active',
                      value: '$active',
                      color: AppColors.magenta,
                    ),
                    const SizedBox(width: 10),
                    _StatBox(
                      label: 'Resolved',
                      value: '$resolved',
                      color: AppColors.success,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Language selector card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assistant Language',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _LangOption(
                            label: 'English',
                            value: 'en',
                            current: store.language,
                            onTap: store.setLanguage,
                          ),
                          const SizedBox(width: 8),
                          _LangOption(
                            label: 'मराठी',
                            value: 'mr',
                            current: store.language,
                            onTap: store.setLanguage,
                          ),
                          const SizedBox(width: 8),
                          _LangOption(
                            label: 'हिन्दी',
                            value: 'hi',
                            current: store.language,
                            onTap: store.setLanguage,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Sign out
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.violetSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.cloud_done_outlined,
                        color: AppColors.violet,
                      ),
                    ),
                    title: const Text(
                      'Sign out',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Sign out of this citizen account',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.danger,
                    ),
                    onTap: store.signOut,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangOption extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onTap;

  const _LangOption({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = value == current;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(value),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? AppColors.violet : AppColors.bgCanvas,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? AppColors.violet : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
