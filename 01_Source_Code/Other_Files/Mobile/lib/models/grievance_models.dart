class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String? departmentId;
  final String preferredLanguage;
  final String? phoneNumber;
  final bool emailNotificationsEnabled;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.departmentId,
    required this.preferredLanguage,
    this.phoneNumber,
    this.emailNotificationsEnabled = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      role: json['role'] as String,
      departmentId: json['department_id'] as String?,
      preferredLanguage: (json['preferred_language'] as String?) ?? 'en',
      phoneNumber: json['phone_number'] as String?,
      emailNotificationsEnabled:
          (json['email_notifications_enabled'] as bool?) ?? false,
    );
  }
}

class TokenResponse {
  final String accessToken;
  final String? refreshToken;
  final UserProfile user;
  final bool pendingApproval;
  final String? message;

  const TokenResponse({
    required this.accessToken,
    this.refreshToken,
    required this.user,
    this.pendingApproval = false,
    this.message,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken: (json['access_token'] as String?) ?? '',
      refreshToken: json['refresh_token'] as String?,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      pendingApproval: (json['pending_approval'] as bool?) ?? false,
      message: json['message'] as String?,
    );
  }
}

class DepartmentOption {
  final String departmentId;
  final String departmentName;

  const DepartmentOption({
    required this.departmentId,
    required this.departmentName,
  });

  factory DepartmentOption.fromJson(Map<String, dynamic> json) {
    return DepartmentOption(
      departmentId: json['department_id'] as String,
      departmentName: json['department_name'] as String,
    );
  }
}

class GoogleMobileStartResult {
  final String status; // authenticated | registration_required
  final TokenResponse? token;
  final String? pendingRegistrationToken;
  final String? email;
  final String? fullName;

  const GoogleMobileStartResult({
    required this.status,
    this.token,
    this.pendingRegistrationToken,
    this.email,
    this.fullName,
  });

  factory GoogleMobileStartResult.fromJson(Map<String, dynamic> json) {
    return GoogleMobileStartResult(
      status: json['status'] as String,
      token: json['token'] is Map<String, dynamic>
          ? TokenResponse.fromJson(json['token'] as Map<String, dynamic>)
          : null,
      pendingRegistrationToken: json['pending_registration_token'] as String?,
      email: json['email'] as String?,
      fullName: json['full_name'] as String?,
    );
  }
}

class NotificationItem {
  final String id;
  final String? grievanceId;
  final String recipientRole;
  final String channel;
  final String language;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    this.grievanceId,
    required this.recipientRole,
    required this.channel,
    required this.language,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String,
      grievanceId: json['grievance_id'] as String?,
      recipientRole: (json['recipient_role'] as String?) ?? 'OFFICER',
      channel: (json['channel'] as String?) ?? 'APP',
      language: (json['language'] as String?) ?? 'en',
      message: (json['message'] as String?) ?? '',
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class CategoryPolicy {
  final String categoryId;
  final String category;
  final String subcategory;
  final String responsibleDepartmentId;
  final int slaDays;
  final bool sensitive;
  final bool identityHiding;

  const CategoryPolicy({
    required this.categoryId,
    required this.category,
    required this.subcategory,
    required this.responsibleDepartmentId,
    required this.slaDays,
    required this.sensitive,
    required this.identityHiding,
  });

  factory CategoryPolicy.fromJson(Map<String, dynamic> json) {
    return CategoryPolicy(
      categoryId: json['category_id'] as String,
      category: json['category'] as String,
      subcategory: json['subcategory'] as String,
      responsibleDepartmentId: json['responsible_department_id'] as String,
      slaDays: (json['sla_days'] as num).toInt(),
      sensitive: (json['sensitive'] as bool?) ?? false,
      identityHiding: (json['identity_hiding'] as bool?) ?? false,
    );
  }
}

class IntakeExtraction {
  final String intentScope;
  final String detectedLanguage;
  final String originalText;
  final String aiSummary;
  final String suggestedCategoryId;
  final String suggestedCategoryName;
  final String suggestedSubcategory;
  final String? broadLocationTaluka;
  final String? broadLocationLocality;
  final String urgency;
  final double confidence;
  final List<String> missingFields;
  final String confirmationPromptLocalized;
  final String assistantReplyLocalized;
  final bool readyToSubmit;
  final bool usedFallback;
  final List<String> additionalIssues;

  const IntakeExtraction({
    required this.intentScope,
    required this.detectedLanguage,
    required this.originalText,
    required this.aiSummary,
    required this.suggestedCategoryId,
    required this.suggestedCategoryName,
    required this.suggestedSubcategory,
    this.broadLocationTaluka,
    this.broadLocationLocality,
    required this.urgency,
    required this.confidence,
    required this.missingFields,
    required this.confirmationPromptLocalized,
    required this.assistantReplyLocalized,
    required this.readyToSubmit,
    required this.usedFallback,
    this.additionalIssues = const [],
  });

  factory IntakeExtraction.fromJson(Map<String, dynamic> json) {
    return IntakeExtraction(
      intentScope: (json['intent_scope'] as String?) ?? 'NEW_GRIEVANCE',
      detectedLanguage: (json['detected_language'] as String?) ?? 'en',
      originalText: (json['original_text'] as String?) ?? '',
      aiSummary: (json['ai_summary'] as String?) ?? '',
      suggestedCategoryId: (json['suggested_category_id'] as String?) ?? 'C028',
      suggestedCategoryName: (json['suggested_category_name'] as String?) ?? '',
      suggestedSubcategory: (json['suggested_subcategory'] as String?) ?? '',
      broadLocationTaluka: json['broad_location_taluka'] as String?,
      broadLocationLocality: json['broad_location_locality'] as String?,
      urgency: (json['urgency'] as String?) ?? 'MEDIUM',
      confidence: ((json['confidence'] as num?) ?? 0.0).toDouble(),
      missingFields: ((json['missing_fields'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      confirmationPromptLocalized:
          (json['confirmation_prompt_localized'] as String?) ?? '',
      assistantReplyLocalized:
          (json['assistant_reply_localized'] as String?) ?? '',
      readyToSubmit: (json['ready_to_submit'] as bool?) ?? true,
      usedFallback: (json['used_fallback'] as bool?) ?? false,
      additionalIssues: ((json['additional_issues'] as List?) ?? const [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
    );
  }
}

class IntakeDraftResponse {
  final String? draftId;
  final String modelUsed;
  final int turnNumber;
  final IntakeExtraction extraction;

  const IntakeDraftResponse({
    this.draftId,
    required this.modelUsed,
    required this.turnNumber,
    required this.extraction,
  });

  factory IntakeDraftResponse.fromJson(Map<String, dynamic> json) {
    return IntakeDraftResponse(
      draftId: json['draft_id'] as String?,
      modelUsed: (json['model_used'] as String?) ?? '',
      turnNumber: ((json['turn_number'] as num?) ?? 1).toInt(),
      extraction: IntakeExtraction.fromJson(
        json['extraction'] as Map<String, dynamic>,
      ),
    );
  }
}

class GrievanceSummary {
  final String id;
  final String trackingCode;
  final String categoryId;
  final String departmentId;
  final String broadLocationTaluka;
  final String broadLocationLocality;
  final String status;
  final String priority;
  final int slaDays;
  final String dueAt;
  final DateTime createdAt;
  final bool sensitive;
  final bool identityHiding;
  final String? aiSummary;
  final String? policyGateReason;
  final String citizenDisplayName;
  final String? assignedOfficerId;
  final String? assignedToLabel;

  const GrievanceSummary({
    required this.id,
    required this.trackingCode,
    required this.categoryId,
    required this.departmentId,
    required this.broadLocationTaluka,
    required this.broadLocationLocality,
    required this.status,
    required this.priority,
    required this.slaDays,
    required this.dueAt,
    required this.createdAt,
    required this.sensitive,
    required this.identityHiding,
    this.aiSummary,
    this.policyGateReason,
    this.citizenDisplayName = '',
    this.assignedOfficerId,
    this.assignedToLabel,
  });

  factory GrievanceSummary.fromJson(Map<String, dynamic> json) {
    return GrievanceSummary(
      id: json['id'] as String,
      trackingCode: json['tracking_code'] as String,
      categoryId: json['category_id'] as String,
      departmentId: json['department_id'] as String,
      broadLocationTaluka: json['broad_location_taluka'] as String,
      broadLocationLocality: (json['broad_location_locality'] as String?) ?? '',
      status: json['status'] as String,
      priority: json['priority'] as String,
      slaDays: (json['sla_days'] as num).toInt(),
      dueAt: json['due_at'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      sensitive: (json['sensitive'] as bool?) ?? false,
      identityHiding: (json['identity_hiding'] as bool?) ?? false,
      aiSummary: json['ai_summary'] as String?,
      policyGateReason: json['policy_gate_reason'] as String?,
      citizenDisplayName: (json['citizen_display_name'] as String?) ?? '',
      assignedOfficerId: json['assigned_officer_id'] as String?,
      assignedToLabel: json['assigned_to_label'] as String?,
    );
  }
}

class StatusHistoryItem {
  final String id;
  final String? oldStatus;
  final String newStatus;
  final String changedByActor;
  final String? notes;
  final String createdAt;

  const StatusHistoryItem({
    required this.id,
    this.oldStatus,
    required this.newStatus,
    required this.changedByActor,
    this.notes,
    required this.createdAt,
  });

  factory StatusHistoryItem.fromJson(Map<String, dynamic> json) {
    return StatusHistoryItem(
      id: json['id'] as String,
      oldStatus: json['old_status'] as String?,
      newStatus: json['new_status'] as String,
      changedByActor: json['changed_by_actor'] as String,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] as String,
    );
  }
}

class GrievanceDetail {
  final GrievanceSummary grievance;
  final String complaintText;
  final String? resolutionText;
  final List<StatusHistoryItem> statusHistory;

  const GrievanceDetail({
    required this.grievance,
    required this.complaintText,
    this.resolutionText,
    required this.statusHistory,
  });

  factory GrievanceDetail.fromJson(Map<String, dynamic> json) {
    return GrievanceDetail(
      grievance: GrievanceSummary.fromJson(
        json['grievance'] as Map<String, dynamic>,
      ),
      complaintText: json['complaint_text'] as String,
      resolutionText: json['resolution_text'] as String?,
      statusHistory: ((json['status_history'] as List?) ?? const [])
          .map((e) => StatusHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
