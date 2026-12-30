import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';
import '../models/grievance_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final SamadhanApiClient api;
  final void Function(UserProfile user) onAuthenticated;
  final VoidCallback? onGoToRegister;
  final String initialLanguage;

  const LoginScreen({
    super.key,
    required this.api,
    required this.onAuthenticated,
    this.onGoToRegister,
    this.initialLanguage = 'en',
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  late String _lang;
  bool _busy = false;
  String? _error;
  bool _googleInitialized = false;

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLanguage;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Map<String, String> get _t {
    switch (_lang) {
      case 'mr':
        return const {
          'welcome': 'पुन्हा स्वागत आहे',
          'desc':
              'तुमच्या नागरी तक्रारी सुरक्षितपणे सादर करण्यासाठी साइन इन करा.',
          'email': 'ईमेल पत्ता',
          'password': 'पासवर्ड',
          'signIn': 'साइन इन करा',
          'create': 'खाते तयार करा',
          'google': 'Google सह सुरू ठेवा',
          'reqEmail': 'कृपया ईमेल पत्ता प्रविष्ट करा',
          'invalidEmail': 'कृपया वैध ईमेल पत्ता प्रविष्ट करा',
          'reqPassword': 'कृपया पासवर्ड प्रविष्ट करा',
          'errNetwork': 'नेटवर्क त्रुटी. कृपया इंटरनेट तपासा.',
          'errInvalidCreds': 'ईमेल किंवा पासवर्ड चुकीचा आहे.',
          'errGeneric': 'काहीतरी चूक झाली. पुन्हा प्रयत्न करा.',
          'pleaseWait': 'कृपया थांबा...',
          'show': 'दाखवा',
          'hide': 'लपवा',
        };
      case 'hi':
        return const {
          'welcome': 'वापसी पर स्वागत है',
          'desc':
              'अपनी नागरिक शिकायतें सुरक्षित रूप से दर्ज करने के लिए साइन इन करें।',
          'email': 'ईमेल पता',
          'password': 'पासवर्ड',
          'signIn': 'साइन इन करें',
          'create': 'खाता बनाएं',
          'google': 'Google के साथ जारी रखें',
          'reqEmail': 'कृपया ईमेल पता दर्ज करें',
          'invalidEmail': 'कृपया मान्य ईमेल पता दर्ज करें',
          'reqPassword': 'कृपया पासवर्ड दर्ज करें',
          'errNetwork': 'नेटवर्क त्रुटि। कृपया इंटरनेट जांचें।',
          'errInvalidCreds': 'ईमेल या पासवर्ड गलत है।',
          'errGeneric': 'कुछ गलत हुआ। फिर प्रयास करें।',
          'pleaseWait': 'कृपया प्रतीक्षा करें...',
          'show': 'दिखाएं',
          'hide': 'छिपाएं',
        };
      default:
        return const {
          'welcome': 'Welcome back',
          'desc': 'Sign in to submit and track your civic grievances securely.',
          'email': 'Email address',
          'password': 'Password',
          'signIn': 'Sign In',
          'create': 'Create Account',
          'google': 'Continue with Google',
          'reqEmail': 'Please enter your email address',
          'invalidEmail': 'Please enter a valid email address',
          'reqPassword': 'Please enter your password',
          'errNetwork': 'Network error. Please check your internet connection.',
          'errInvalidCreds': 'Invalid email or password.',
          'errGeneric': 'Something went wrong. Please try again.',
          'pleaseWait': 'Please wait...',
          'show': 'Show',
          'hide': 'Hide',
        };
    }
  }

  String _friendlyError(Object e) {
    final raw = e.toString();
    final lower = raw.toLowerCase();
    if (e is SocketException ||
        e is TimeoutException ||
        lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('timeout')) {
      return _t['errNetwork']!;
    }
    if (lower.contains('401') || lower.contains('unauthorized')) {
      return _t['errInvalidCreds']!;
    }
    final cleaned = raw.replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    return cleaned.isNotEmpty && cleaned.length <= 200
        ? cleaned
        : _t['errGeneric']!;
  }

  Future<void> _submitAuth() async {
    if (_busy) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await widget.api.login(
        _emailCtrl.text.trim(),
        _passCtrl.text,
      );
      if (!mounted) return;
      widget.onAuthenticated(res.user);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleSignIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(
          serverClientId: AppConfig.googleServerClientId.isEmpty
              ? null
              : AppConfig.googleServerClientId,
        );
        _googleInitialized = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError(
          'Google did not return an ID token. Configure the mobile OAuth client and server client ID.',
        );
      }
      final startResult = await widget.api.googleMobileStart(idToken);
      if (!mounted) return;
      if (startResult.status == 'authenticated' && startResult.token != null) {
        widget.onAuthenticated(startResult.token!.user);
        return;
      }
      final pendingToken = startResult.pendingRegistrationToken;
      if (pendingToken != null && pendingToken.isNotEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (registerContext) => RegisterScreen(
              api: widget.api,
              initialLanguage: _lang,
              pendingRegistrationToken: pendingToken,
              initialEmail: startResult.email,
              initialFullName: startResult.fullName,
              onCitizenRegistered: (user) {
                widget.onAuthenticated(user);
                Navigator.of(registerContext).popUntil((r) => r.isFirst);
              },
              onGoToLogin: () => Navigator.of(registerContext).pop(),
            ),
          ),
        );
        return;
      }
      throw StateError('Unable to complete Google sign-in. Please try again.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 52,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: _LangPill(
                        lang: _lang,
                        onTap: () async {
                          final picked = await showDialog<String>(
                            context: context,
                            builder: (_) => _LanguagePopup(initial: _lang),
                          );
                          if (picked != null && mounted) {
                            setState(() => _lang = picked);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      _t['welcome']!,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t['desc']!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error != null) ...[
                            _ErrorBanner(message: _error!),
                            const SizedBox(height: 14),
                          ],
                          _Field(
                            controller: _emailCtrl,
                            label: _t['email']!,
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            action: TextInputAction.next,
                            validator: (v) {
                              final val = (v ?? '').trim();
                              if (val.isEmpty) return _t['reqEmail'];
                              if (!_emailRegex.hasMatch(val)) {
                                return _t['invalidEmail'];
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _PassField(
                            controller: _passCtrl,
                            label: _t['password']!,
                            showLabel: _t['show']!,
                            hideLabel: _t['hide']!,
                            validator: (v) =>
                                (v ?? '').isEmpty ? _t['reqPassword'] : null,
                            onSubmitted: (_) => _submitAuth(),
                          ),
                          const SizedBox(height: 24),
                          _GradientButton(
                            label: _t['signIn']!,
                            busyLabel: _t['pleaseWait']!,
                            busy: _busy,
                            onPressed: _submitAuth,
                          ),
                          const SizedBox(height: 14),
                          _GoogleButton(
                            label: _t['google']!,
                            onPressed: _busy ? null : _googleSignIn,
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: TextButton(
                              onPressed: _busy
                                  ? null
                                  : () {
                                      if (widget.onGoToRegister != null) {
                                        widget.onGoToRegister!();
                                      } else {
                                        Navigator.of(context).maybePop();
                                      }
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.violet,
                              ),
                              child: Text(
                                _t['create']!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private widgets
// ---------------------------------------------------------------------------

class _LanguagePopup extends StatefulWidget {
  final String initial;

  const _LanguagePopup({required this.initial});

  @override
  State<_LanguagePopup> createState() => _LanguagePopupState();
}

class _LanguagePopupState extends State<_LanguagePopup> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choose your language',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.inkPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'You can change this anytime from the top-right.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.inkSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),
            _option('en', 'English', 'Default'),
            const SizedBox(height: 10),
            _option('hi', 'हिन्दी', 'Hindi'),
            const SizedBox(height: 10),
            _option('mr', 'मराठी', 'Marathi'),
            const SizedBox(height: 20),
            _GradientButton(
              label: 'Continue',
              busyLabel: 'Continue',
              busy: false,
              onPressed: () => Navigator.of(context).pop(_selected),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(String code, String title, String sub) {
    final active = _selected == code;
    return GestureDetector(
      onTap: () => setState(() => _selected = code),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: active ? AppColors.violetSoft : AppColors.bgCanvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? AppColors.violet : AppColors.border,
            width: active ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: active ? AppColors.violet : AppColors.inkMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: active ? AppColors.violet : AppColors.inkPrimary,
                    ),
                  ),
                  Text(
                    sub,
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
    );
  }
}

class _LangPill extends StatelessWidget {
  final String lang;
  final VoidCallback onTap;

  const _LangPill({required this.lang, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final label = lang == 'mr' ? 'मराठी' : (lang == 'hi' ? 'हिंदी' : 'English');
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.language_rounded,
              size: 16,
              color: AppColors.violet,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? action;
  final String? Function(String?)? validator;

  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.action,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: action,
      autocorrect: false,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: AppColors.inkPrimary),
      decoration: _dec(label, icon),
    );
  }
}

class _PassField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String showLabel;
  final String hideLabel;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  const _PassField({
    required this.controller,
    required this.label,
    required this.showLabel,
    required this.hideLabel,
    this.validator,
    this.onSubmitted,
  });

  @override
  State<_PassField> createState() => _PassFieldState();
}

class _PassFieldState extends State<_PassField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
      style: const TextStyle(fontSize: 14, color: AppColors.inkPrimary),
      decoration: _dec(widget.label, Icons.lock_outline_rounded).copyWith(
        suffixIcon: IconButton(
          tooltip: _obscure ? widget.showLabel : widget.hideLabel,
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
            color: AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}

InputDecoration _dec(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, size: 20, color: AppColors.inkSecondary),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.violet, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
    ),
  );
}

class _GradientButton extends StatelessWidget {
  final String label;
  final String busyLabel;
  final bool busy;
  final VoidCallback onPressed;

  const _GradientButton({
    required this.label,
    required this.busyLabel,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: busy ? null : AppColors.buttonGradient,
          color: busy ? AppColors.borderStrong : null,
          borderRadius: BorderRadius.circular(28),
          boxShadow: busy
              ? null
              : AppColors.softShadow(
                  color: AppColors.violet,
                  opacity: 0.28,
                  blur: 20,
                  y: 8,
                ),
        ),
        child: ElevatedButton(
          onPressed: busy ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          child: busy
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.4,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      busyLabel,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
        ),
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _GoogleButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.inkPrimary,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(27),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _GoogleGlyph(),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: RichText(
        text: const TextSpan(
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
          children: [
            TextSpan(
              text: 'G',
              style: TextStyle(color: Color(0xFF4285F4)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
