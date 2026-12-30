import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/ai_orb.dart';

class OnboardingScreen extends StatefulWidget {
  final String initialLanguage;
  final ValueChanged<String> onGetStarted;
  final VoidCallback onSignInTap;

  const OnboardingScreen({
    super.key,
    required this.initialLanguage,
    required this.onGetStarted,
    required this.onSignInTap,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLanguage;
  }

  @override
  Widget build(BuildContext context) {
    final helloText = _lang == 'mr'
        ? 'नमस्कार!'
        : (_lang == 'hi' ? 'नमस्ते!' : 'Hello!');

    final subtitle = _lang == 'mr'
        ? 'आवाज, फोटो आणि लोकेशनसह तुमची नागरी तक्रार काही सेकंदात नोंदवा.'
        : (_lang == 'hi'
              ? 'आवाज़, कई फ़ोटो और लोकेशन के साथ अपनी शिकायत सेकंडों में दर्ज करें।'
              : 'Get instant help filing civic complaints with\nvoice chat, multiple photos, and GPS location.');

    final ctaLabel = _lang == 'mr'
        ? 'सुरू करा'
        : (_lang == 'hi' ? 'शुरू करें' : 'Get started');

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFAFAFE), Color(0xFFF5F3FC), Color(0xFFFDF8FA)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxHeight < 700;
              final orbSize = isCompact ? 132.0 : 185.0;
              final orbBoxH = isCompact ? 190.0 : 270.0;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: isCompact ? 10 : 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - (isCompact ? 20 : 32),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top brand pill & language selector
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AiOrbWidget(
                                  size: 18,
                                  style: AiOrbStyle.mini,
                                  showShadow: false,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'Samadhan AI',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onSignInTap,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.inkSecondary,
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Text('Sign In'),
                          ),
                        ],
                      ),

                      SizedBox(height: isCompact ? 10 : 24),

                      // Iconic headline matching Images 1 & 2
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: isCompact ? 28 : 34,
                            fontWeight: FontWeight.w800,
                            color: AppColors.inkPrimary,
                            letterSpacing: -1.0,
                            height: 1.15,
                          ),
                          children: const [
                            TextSpan(text: 'Your '),
                            TextSpan(
                              text: 'Smart\nAssistant',
                              style: TextStyle(color: AppColors.violet),
                            ),
                            TextSpan(text: ' for\nAny Civic Issue'),
                          ],
                        ),
                      ),

                      SizedBox(height: isCompact ? 6 : 18),

                      // Center glowing mascot orb + floating speech bubble
                      SizedBox(
                        height: orbBoxH,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            AiOrbWidget(
                              size: orbSize,
                              style: AiOrbStyle.mascot,
                            ),
                            Positioned(
                              top: isCompact ? 4 : 12,
                              left: 16,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(22),
                                    topRight: Radius.circular(22),
                                    bottomLeft: Radius.circular(22),
                                    bottomRight: Radius.circular(6),
                                  ),
                                  boxShadow: AppColors.softShadow(
                                    color: AppColors.violet,
                                    opacity: 0.14,
                                    blur: 24,
                                    y: 10,
                                  ),
                                ),
                                child: Text(
                                  helloText,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.inkSecondary,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: isCompact ? 12 : 18),

                      // Language switcher pills
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _LangPill(
                            label: 'English',
                            selected: _lang == 'en',
                            onTap: () => setState(() => _lang = 'en'),
                          ),
                          const SizedBox(width: 8),
                          _LangPill(
                            label: 'मराठी',
                            selected: _lang == 'mr',
                            onTap: () => setState(() => _lang = 'mr'),
                          ),
                          const SizedBox(width: 8),
                          _LangPill(
                            label: 'हिन्दी',
                            selected: _lang == 'hi',
                            onTap: () => setState(() => _lang = 'hi'),
                          ),
                        ],
                      ),

                      SizedBox(height: isCompact ? 14 : 24),

                      // Pill CTA matching Images 1 & 2 bottom button
                      SizedBox(
                        width: double.infinity,
                        height: isCompact ? 54 : 60,
                        child: Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(32),
                          elevation: 0,
                          child: InkWell(
                            onTap: () => widget.onGetStarted(_lang),
                            borderRadius: BorderRadius.circular(32),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppColors.softShadow(
                                  color: AppColors.violet,
                                  opacity: 0.14,
                                  blur: 28,
                                  y: 12,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ctaLabel,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: AppColors.buttonGradient,
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LangPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.violet : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.violet : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}
