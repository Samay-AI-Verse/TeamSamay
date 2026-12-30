import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/grievance_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';

enum CivicRole { citizen, department, officer }

class RegisterScreen extends StatefulWidget {
  final SamadhanApiClient api;
  final String initialLanguage;

  /// Called after a Citizen registers successfully (token returned).
  final void Function(UserProfile user) onCitizenRegistered;

  /// Called to navigate back to login.
  final VoidCallback onGoToLogin;

  /// Optional Google pending registration token when arriving from "Continue with Google".
  final String? pendingRegistrationToken;
  final String? initialEmail;
  final String? initialFullName;

  const RegisterScreen({
    super.key,
    required this.api,
    required this.onCitizenRegistered,
    required this.onGoToLogin,
    this.initialLanguage = 'en',
    this.pendingRegistrationToken,
    this.initialEmail,
    this.initialFullName,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _deptIdCtrl = TextEditingController();
  final _empIdCtrl = TextEditingController();
  final _designationCtrl = TextEditingController();

  CivicRole? _role;
  late String _lang;
  bool _busy = false;
  String? _error;
  bool _emailNotifications = true;
  List<DepartmentOption> _departments = const [];
  String? _selectedDepartmentId;
  final Set<String> _selectedDepartmentIds = {};
  bool _loadingDepartments = false;

  bool get _isGoogleFlow =>
      widget.pendingRegistrationToken != null &&
      widget.pendingRegistrationToken!.isNotEmpty;

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLanguage;
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailCtrl.text = widget.initialEmail!;
    }
    if (widget.initialFullName != null && widget.initialFullName!.isNotEmpty) {
      _nameCtrl.text = widget.initialFullName!;
    }
    unawaited(_loadDepartments());
  }

  Future<void> _loadDepartments() async {
    setState(() => _loadingDepartments = true);
    try {
      final list = await widget.api.registrationDepartments();
      if (!mounted) return;
      setState(() {
        _departments = list;
        if (_selectedDepartmentId == null && list.isNotEmpty) {
          _selectedDepartmentId = list.first.departmentId;
          _deptIdCtrl.text = list.first.departmentId;
        }
        if (_selectedDepartmentIds.isEmpty && list.isNotEmpty) {
          _selectedDepartmentIds.add(list.first.departmentId);
        }
      });
    } catch (_) {
      // Fallback gracefully to manual text input if offline/unreachable.
    } finally {
      if (mounted) setState(() => _loadingDepartments = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _phoneCtrl.dispose();
    _deptIdCtrl.dispose();
    _empIdCtrl.dispose();
    _designationCtrl.dispose();
    super.dispose();
  }

  Map<String, String> get _t {
    switch (_lang) {
      case 'mr':
        return const {
          'title': 'नागरिक खाते तयार करा',
          'roleTitle': 'तुमची भूमिका निवडा',
          'roleSub': 'नोंदणी करण्यासाठी तुमची भूमिका निवडा.',
          'citizen': 'नागरिक',
          'citizenSub': 'तक्रारी नोंदवा आणि पाठपुरावा करा',
          'department': 'विभाग',
          'departmentSub': 'विभागीय डॅशबोर्ड प्रवेश (प्रशासकीय मंजुरी आवश्यक)',
          'officer': 'अधिकारी',
          'officerSub': 'नियुक्त तक्रारी हाताळा (प्रशासकीय मंजुरी आवश्यक)',
          'fullName': 'पूर्ण नाव',
          'email': 'ईमेल पता',
          'phone': 'मोबाइल क्रमांक',
          'invalidPhone': 'वैध १० अंकी मोबाइल क्रमांक प्रविष्ट करा',
          'password': 'पासवर्ड',
          'confirm': 'पासवर्ड पुन्हा टाका',
          'deptId': 'विभाग ओळख (ID)',
          'empId': 'कर्मचारी ओळख (ID)',
          'create': 'खाते तयार करा',
          'existing': 'आधीचे खाते आहे? साइन इन करा',
          'back': 'मागे',
          'reqName': 'कृपया पूर्ण नाव प्रविष्ट करा',
          'reqEmail': 'कृपया ईमेल प्रविष्ट करा',
          'invalidEmail': 'वैध ईमेल प्रविष्ट करा',
          'reqPassword': 'कृपया पासवर्ड प्रविष्ट करा',
          'short': 'पासवर्ड कमीत कमी ८ अक्षरांचा',
          'mismatch': 'पासवर्ड जुळत नाहीत',
          'reqDept': 'कृपया विभाग ओळख प्रविष्ट करा',
          'reqEmp': 'कृपया कर्मचारी ओळख प्रविष्ट करा',
          'errNetwork': 'नेटवर्क त्रुटी. इंटरनेट तपासा.',
          'errExists': 'हा ईमेल आधीच नोंदणीकृत आहे.',
          'errGeneric': 'काहीतरी चूक झाली. पुन्हा प्रयत्न करा.',
          'wait': 'कृपया थांबा...',
          'show': 'दाखवा',
          'hide': 'लपवा',
          'pendingTitle': 'नोंदणी पाठवली',
          'pendingMsg':
              'तुमचे खाते प्रशासकीय मंजुरीच्या प्रतीक्षेत आहे. मंजुरीनंतर तुम्ही डॅशबोर्डमध्ये साइन इन करू शकता.',
          'ok': 'ठीक आहे',
          'pwReq': 'पासवर्ड कमीत कमी ८ अक्षरांचा असावा.',
        };
      case 'hi':
        return const {
          'title': 'नागरिक खाता बनाएं',
          'roleTitle': 'अपनी भूमिका चुनें',
          'roleSub': 'पंजीकरण करने के लिए अपनी भूमिका चुनें।',
          'citizen': 'नागरिक',
          'citizenSub': 'शिकायतें दर्ज करें और ट्रैक करें',
          'department': 'विभाग',
          'departmentSub':
              'विभागीय डैशबोर्ड एक्सेस (प्रशासकीय स्वीकृति आवश्यक)',
          'officer': 'अधिकारी',
          'officerSub': 'सौंपी गई शिकायतें संभालें (प्रशासकीय स्वीकृति आवश्यक)',
          'fullName': 'पूरा नाम',
          'email': 'ईमेल पता',
          'phone': 'मोबाइल नंबर',
          'invalidPhone': 'मान्य 10 अंकों का मोबाइल नंबर दर्ज करें',
          'password': 'पासवर्ड',
          'confirm': 'पासवर्ड दोबारा डालें',
          'deptId': 'विभाग आईडी',
          'empId': 'कर्मचारी आईडी',
          'create': 'खाता बनाएं',
          'existing': 'पहले से खाता है? साइन इन करें',
          'back': 'वापस',
          'reqName': 'कृपया पूरा नाम दर्ज करें',
          'reqEmail': 'कृपया ईमेल दर्ज करें',
          'invalidEmail': 'मान्य ईमेल दर्ज करें',
          'reqPassword': 'कृपया पासवर्ड दर्ज करें',
          'short': 'पासवर्ड कम से कम 8 अक्षरों का हो',
          'mismatch': 'पासवर्ड मेल नहीं खाते',
          'reqDept': 'कृपया विभाग आईडी दर्ज करें',
          'reqEmp': 'कृपया कर्मचारी आईडी दर्ज करें',
          'errNetwork': 'नेटवर्क त्रुटि। इंटरनेट जांचें।',
          'errExists': 'यह ईमेल पहले से पंजीकृत है।',
          'errGeneric': 'कुछ गलत हुआ। फिर प्रयास करें।',
          'wait': 'कृपया प्रतीक्षा करें...',
          'show': 'दिखाएं',
          'hide': 'छिपाएं',
          'pendingTitle': 'पंजीकरण भेजा गया',
          'pendingMsg':
              'आपका खाता प्रशासकीय स्वीकृति की प्रतीक्षा में है। स्वीकृति के बाद आप डैशबोर्ड में साइन इन कर सकते हैं।',
          'ok': 'ठीक है',
          'pwReq': 'पासवर्ड कम से कम 8 अक्षरों का होना चाहिए।',
        };
      default:
        return const {
          'title': 'Create your account',
          'roleTitle': 'Select your role',
          'roleSub': 'Choose how you want to register.',
          'citizen': 'Citizen',
          'citizenSub': 'Submit and track civic grievances',
          'department': 'Department',
          'departmentSub':
              'Department dashboard access (requires admin approval)',
          'officer': 'Officer',
          'officerSub': 'Handle assigned grievances (requires admin approval)',
          'fullName': 'Full name',
          'email': 'Email address',
          'phone': 'Mobile number',
          'invalidPhone': 'Enter a valid 10-digit mobile number',
          'password': 'Password',
          'confirm': 'Confirm password',
          'deptId': 'Department ID',
          'empId': 'Employee ID',
          'create': 'Create Account',
          'existing': 'Already have an account? Sign In',
          'back': 'Back',
          'reqName': 'Please enter your full name',
          'reqEmail': 'Please enter your email',
          'invalidEmail': 'Please enter a valid email',
          'reqPassword': 'Please enter a password',
          'short': 'Password must be at least 8 characters',
          'mismatch': 'Passwords do not match',
          'reqDept': 'Please enter your department ID',
          'reqEmp': 'Please enter your employee ID',
          'errNetwork': 'Network error. Please check your connection.',
          'errExists': 'This email is already registered.',
          'errGeneric': 'Something went wrong. Please try again.',
          'wait': 'Please wait...',
          'show': 'Show',
          'hide': 'Hide',
          'pendingTitle': 'Registration submitted',
          'pendingMsg':
              'Your account is pending admin approval. Once approved, you can sign in on the dashboard.',
          'ok': 'OK',
          'pwReq': 'Password must be at least 8 characters.',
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
    if (lower.contains('409') ||
        lower.contains('already exists') ||
        lower.contains('already registered')) {
      return _t['errExists']!;
    }
    final cleaned = raw.replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    return cleaned.isNotEmpty && cleaned.length <= 200
        ? cleaned
        : _t['errGeneric']!;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();

    final role = _role!;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final officerDeptIds = role == CivicRole.officer && _departments.isNotEmpty
          ? _selectedDepartmentIds.toList()
          : null;
      if (role == CivicRole.officer &&
          _departments.isNotEmpty &&
          (officerDeptIds == null || officerDeptIds.isEmpty)) {
        setState(() {
          _busy = false;
          _error = 'Please select at least one department.';
        });
        return;
      }
      final deptId = (officerDeptIds != null && officerDeptIds.isNotEmpty)
          ? officerDeptIds.first
          : (_selectedDepartmentId ?? _deptIdCtrl.text).trim();
      final roleCode = role == CivicRole.citizen
          ? 'CITIZEN'
          : (role == CivicRole.officer ? 'OFFICER' : 'DEPARTMENT');

      if (_isGoogleFlow) {
        final res = await widget.api.completeGoogleRegistration(
          pendingRegistrationToken: widget.pendingRegistrationToken!,
          fullName: _nameCtrl.text.trim(),
          role: roleCode,
          phoneNumber: _phoneCtrl.text.trim(),
          password: _passCtrl.text,
          confirmPassword: _confirmCtrl.text,
          preferredLanguage: _lang,
          departmentId: role == CivicRole.citizen ? null : deptId,
          departmentIds: officerDeptIds,
          designation: role == CivicRole.citizen || _designationCtrl.text.trim().isEmpty
              ? null
              : _designationCtrl.text.trim(),
          employeeId: role == CivicRole.officer && _empIdCtrl.text.trim().isNotEmpty
              ? _empIdCtrl.text.trim()
              : null,
          emailNotificationsEnabled: _emailNotifications,
        );
        if (!mounted) return;
        if (!res.pendingApproval) {
          widget.onCitizenRegistered(res.user);
          return;
        }
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(_t['pendingTitle']!),
            content: Text(
              res.message ??
                  'Your ${roleCode.toLowerCase()} registration is pending approval. '
                  'A WhatsApp confirmation message has been queued to +91 ${_phoneCtrl.text.trim()}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_t['ok']!),
              ),
            ],
          ),
        );
        if (!mounted) return;
        widget.onGoToLogin();
        return;
      }

      if (role == CivicRole.citizen) {
        final res = await widget.api.register(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
          preferredLanguage: _lang,
          phoneNumber: _phoneCtrl.text.trim().isEmpty
              ? null
              : _phoneCtrl.text.trim(),
          emailNotificationsEnabled: _emailNotifications,
        );
        if (!mounted) return;
        widget.onCitizenRegistered(res.user);
      } else {
        await widget.api.registerOfficial(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
          phoneNumber: _phoneCtrl.text.trim(),
          role: roleCode,
          departmentId: deptId,
          departmentIds: officerDeptIds,
          employeeId: role == CivicRole.officer && _empIdCtrl.text.trim().isNotEmpty
              ? _empIdCtrl.text.trim()
              : null,
          emailNotificationsEnabled: _emailNotifications,
        );
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(_t['pendingTitle']!),
            content: Text(
              '${_t['pendingMsg']!}\n\nA WhatsApp welcome message has been queued to +91 ${_phoneCtrl.text.trim()}.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_t['ok']!),
              ),
            ],
          ),
        );
        if (!mounted) return;
        widget.onGoToLogin();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _pickRole(CivicRole role) {
    if (_busy) return;
    setState(() {
      _role = role;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _role == null ? _buildRoleStep() : _buildFormStep(),
        ),
      ),
    );
  }

  Widget _buildMultiDepartmentPicker() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _selectedDepartmentIds.isEmpty
              ? AppColors.danger.withValues(alpha: 0.6)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.apartment_outlined,
                size: 18,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Departments (select 1 or more)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.violet.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${_selectedDepartmentIds.length} selected',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.violet,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _departments.map((d) {
              final selected = _selectedDepartmentIds.contains(d.departmentId);
              return FilterChip(
                selected: selected,
                showCheckmark: true,
                label: Text(
                  '${d.departmentName} (${d.departmentId})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.inkPrimary,
                  ),
                ),
                selectedColor: AppColors.violet,
                checkmarkColor: Colors.white,
                backgroundColor: AppColors.bgCanvas,
                side: BorderSide(
                  color: selected ? AppColors.violet : AppColors.border,
                ),
                onSelected: _busy
                    ? null
                    : (val) {
                        setState(() {
                          if (val) {
                            _selectedDepartmentIds.add(d.departmentId);
                          } else {
                            _selectedDepartmentIds.remove(d.departmentId);
                          }
                          final primary = _selectedDepartmentIds.isNotEmpty
                              ? _selectedDepartmentIds.first
                              : null;
                          _selectedDepartmentId = primary;
                          _deptIdCtrl.text = primary ?? '';
                          _error = null;
                        });
                      },
              );
            }).toList(),
          ),
          if (_selectedDepartmentIds.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Please select at least one department.',
                style: TextStyle(fontSize: 11.5, color: AppColors.danger),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1: Role selection
  // ---------------------------------------------------------------------------
  Widget _buildRoleStep() {
    return SingleChildScrollView(
      key: const ValueKey('role-step'),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _busy ? null : widget.onGoToLogin,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _t['roleTitle']!,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _t['roleSub']!,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.inkSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 26),
          _RoleCard(
            icon: Icons.person_rounded,
            title: _t['citizen']!,
            subtitle: _t['citizenSub']!,
            color: AppColors.violet,
            onTap: () => _pickRole(CivicRole.citizen),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            icon: Icons.apartment_rounded,
            title: _t['department']!,
            subtitle: _t['departmentSub']!,
            color: const Color(0xFF0284C7),
            onTap: () => _pickRole(CivicRole.department),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            icon: Icons.badge_rounded,
            title: _t['officer']!,
            subtitle: _t['officerSub']!,
            color: const Color(0xFF059669),
            onTap: () => _pickRole(CivicRole.officer),
          ),
          const SizedBox(height: 26),
          Center(
            child: TextButton(
              onPressed: _busy ? null : widget.onGoToLogin,
              style: TextButton.styleFrom(foregroundColor: AppColors.violet),
              child: Text(
                _t['existing']!,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2: Role-specific form
  // ---------------------------------------------------------------------------
  Widget _buildFormStep() {
    final role = _role!;
    final isCitizen = role == CivicRole.citizen;
    final isOfficer = role == CivicRole.officer;

    return SingleChildScrollView(
      key: ValueKey('form-step-${role.name}'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _role = null;
                        _error = null;
                      }),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  isCitizen
                      ? _t['citizen']!
                      : isOfficer
                      ? _t['officer']!
                      : _t['department']!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _t['title']!,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.inkPrimary,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  _ErrorBanner(message: _error!),
                  const SizedBox(height: 14),
                ],
                if (!isCitizen) ...[
                  _Field(
                    controller: _nameCtrl,
                    label: _t['fullName']!,
                    icon: Icons.badge_outlined,
                    action: TextInputAction.next,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? _t['reqName'] : null,
                  ),
                  const SizedBox(height: 14),
                ],
                if (isCitizen) ...[
                  _Field(
                    controller: _nameCtrl,
                    label: _t['fullName']!,
                    icon: Icons.badge_outlined,
                    action: TextInputAction.next,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? _t['reqName'] : null,
                  ),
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
                    if (!_emailRegex.hasMatch(val)) return _t['invalidEmail'];
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _Field(
                  controller: _phoneCtrl,
                  label: _t['phone']!,
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  action: TextInputAction.next,
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                    final mobile =
                        digits.length == 12 && digits.startsWith('91')
                        ? digits.substring(2)
                        : digits;
                    return RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)
                        ? null
                        : _t['invalidPhone'];
                  },
                ),
                const SizedBox(height: 14),
                if (role == CivicRole.department || isOfficer) ...[
                  if (isOfficer) ...[
                    _Field(
                      controller: _empIdCtrl,
                      label: _t['empId']!,
                      icon: Icons.numbers_rounded,
                      action: TextInputAction.next,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? _t['reqEmp'] : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  _Field(
                    controller: _designationCtrl,
                    label: 'Designation (optional)',
                    icon: Icons.work_outline_rounded,
                    action: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  if (_departments.isNotEmpty && isOfficer)
                    _buildMultiDepartmentPicker()
                  else if (_departments.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDepartmentId,
                      isExpanded: true,
                      decoration: _dec('Department', Icons.apartment_outlined),
                      items: _departments
                          .map(
                            (d) => DropdownMenuItem<String>(
                              value: d.departmentId,
                              child: Text(
                                '${d.departmentName} (${d.departmentId})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (val) => setState(() {
                              _selectedDepartmentId = val;
                              _deptIdCtrl.text = val ?? '';
                            }),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? _t['reqDept'] : null,
                    )
                  else
                    _Field(
                      controller: _deptIdCtrl,
                      label: _loadingDepartments
                          ? 'Loading departments...'
                          : _t['deptId']!,
                      icon: Icons.apartment_outlined,
                      action: TextInputAction.next,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? _t['reqDept'] : null,
                    ),
                  const SizedBox(height: 14),
                ],
                _PassField(
                  controller: _passCtrl,
                  label: _t['password']!,
                  showLabel: _t['show']!,
                  hideLabel: _t['hide']!,
                  validator: (v) {
                    final val = v ?? '';
                    if (val.isEmpty) return _t['reqPassword'];
                    if (val.length < 8) return _t['short'];
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _PassField(
                  controller: _confirmCtrl,
                  label: _t['confirm']!,
                  showLabel: _t['show']!,
                  hideLabel: _t['hide']!,
                  validator: (v) {
                    if ((v ?? '').isEmpty) return _t['reqPassword'];
                    if (v != _passCtrl.text) return _t['mismatch'];
                    return null;
                  },
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 10),
                Text(
                  _t['pwReq']!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _emailNotifications,
                  activeColor: AppColors.violet,
                  onChanged: _busy
                      ? null
                      : (value) => setState(
                          () => _emailNotifications = value ?? false,
                        ),
                  title: const Text(
                    'Send grievance updates by email',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 22),
                _GradientButton(
                  label: _t['create']!,
                  busyLabel: _t['wait']!,
                  busy: _busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: _busy ? null : widget.onGoToLogin,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.violet,
                    ),
                    child: Text(
                      _t['existing']!,
                      style: const TextStyle(
                        fontSize: 13.5,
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
    );
  }
}

// ---------------------------------------------------------------------------
// Private widgets
// ---------------------------------------------------------------------------

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppColors.inkMuted,
              ),
            ],
          ),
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
