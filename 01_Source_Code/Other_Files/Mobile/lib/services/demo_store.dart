import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/demo_models.dart';
import '../models/grievance_models.dart';
import 'api_client.dart';
import 'notification_service.dart';

class DemoStore extends ChangeNotifier {
  final SamadhanApiClient apiClient;
  static const _uuid = Uuid();

  late UserProfile currentUser;
  String citizenPhone = '';
  String language = 'en';
  bool isInitializing = true;
  bool isAuthenticated = false;
  bool hasChosenPortal = false;
  String? selectedPortal;
  bool useLiveBackend = false;
  String? sessionError;
  String? complaintsError;
  bool isLoadingComplaints = false;

  List<ChatMessage> messages = [];
  ComplaintDraft? activeDraft;
  List<StoredComplaint> complaints = [];
  List<CategoryPolicy> _categories = [];
  Map<String, String> _departmentNames = {};
  final Set<String> _uploadedPhotoIds = {};
  bool isAiTyping = false;

  DemoStore({required this.apiClient, UserProfile? initialUser}) {
    currentUser =
        initialUser ??
        const UserProfile(
          id: '',
          email: '',
          fullName: '',
          role: 'CITIZEN',
          preferredLanguage: 'en',
        );
    if (initialUser != null) {
      isAuthenticated = true;
      hasChosenPortal = false;
      selectedPortal = null;
      useLiveBackend = true;
      isInitializing = false;
      language = initialUser.preferredLanguage;
    }
  }

  Future<void> restoreSession() async {
    try {
      final token = await apiClient.tokenStorage.readToken();
      if (token == null || token.isEmpty) return;
      final user = await apiClient.me();
      setAuthenticatedUser(user);
      await refreshComplaints();
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await apiClient.logout();
      } else {
        sessionError = error.message;
      }
    } catch (error) {
      sessionError = error.toString();
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  void setAuthenticatedUser(UserProfile user) {
    currentUser = user;
    language = const {'en', 'hi', 'mr'}.contains(user.preferredLanguage)
        ? user.preferredLanguage
        : 'en';
    isAuthenticated = true;
    useLiveBackend = true;
    sessionError = null;
    complaints = [];
    notifyListeners();
    unawaited(_enableNotifications());
  }

  Future<void> _enableNotifications() async {
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.registerBackgroundWorker();
    NotificationService.instance.startPolling();
  }

  Future<void> signOut() async {
    await NotificationService.instance.stopAndReset();
    await apiClient.logout();
    isAuthenticated = false;
    hasChosenPortal = false;
    selectedPortal = null;
    useLiveBackend = false;
    currentUser = const UserProfile(
      id: '',
      email: '',
      fullName: '',
      role: 'CITIZEN',
      preferredLanguage: 'en',
    );
    complaints = [];
    messages = [];
    activeDraft = null;
    _uploadedPhotoIds.clear();
    notifyListeners();
  }

  void choosePortal(String role) {
    selectedPortal = role;
    hasChosenPortal = true;
    notifyListeners();
  }

  void setLanguage(String lang) {
    language = lang;
    notifyListeners();
  }

  Future<void> refreshComplaints() async {
    if (!isAuthenticated) return;
    isLoadingComplaints = true;
    complaintsError = null;
    notifyListeners();
    try {
      final values = await Future.wait([
        apiClient.myGrievances(),
        apiClient.listCategories(),
        apiClient.listDepartments(),
      ]);
      _categories = values[1] as List<CategoryPolicy>;
      final departments = values[2] as List<Map<String, dynamic>>;
      _departmentNames = {
        for (final department in departments)
          department['department_id'] as String:
              department['department_name'] as String,
      };
      complaints =
          (values[0] as List<GrievanceSummary>).map(_toStoredComplaint).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (error) {
      complaintsError = error.toString();
    } finally {
      isLoadingComplaints = false;
      notifyListeners();
    }
  }

  StoredComplaint _toStoredComplaint(GrievanceSummary grievance) {
    final category = _categoryFor(grievance.categoryId);
    final dueAt = DateTime.tryParse(grievance.dueAt) ?? grievance.createdAt;
    final summary = grievance.aiSummary?.trim() ?? '';
    return StoredComplaint(
      id: grievance.id,
      trackingCode: grievance.trackingCode,
      title: category?.category ?? 'Civic complaint',
      description: summary,
      aiSummary: summary,
      categoryId: grievance.categoryId,
      categoryName: category?.category ?? 'Civic complaint',
      departmentId: grievance.departmentId,
      departmentName:
          _departmentNames[grievance.departmentId] ?? grievance.departmentId,
      status: _displayStatus(grievance.status),
      priority: grievance.priority,
      slaDays: grievance.slaDays,
      createdAt: grievance.createdAt,
      dueAt: dueAt,
      sensitive: grievance.sensitive,
      identityHiding: grievance.identityHiding,
      location: ComplaintLocation(
        address: grievance.broadLocationLocality.isNotEmpty
            ? grievance.broadLocationLocality
            : grievance.broadLocationTaluka,
        locality: grievance.broadLocationLocality,
        taluka: grievance.broadLocationTaluka,
        latitude: 0,
        longitude: 0,
      ),
      citizenName: grievance.citizenDisplayName.isNotEmpty
          ? grievance.citizenDisplayName
          : currentUser.fullName,
      timeline: [
        ComplaintTimelineEntry(
          status: 'Submitted',
          note: 'Complaint submitted to the district grievance system.',
          actor: 'Citizen',
          timestamp: grievance.createdAt,
        ),
      ],
    );
  }

  CategoryPolicy? _categoryFor(String categoryId) {
    for (final category in _categories) {
      if (category.categoryId == categoryId) return category;
    }
    return null;
  }

  String _displayStatus(String status) {
    return status
        .toLowerCase()
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

  void startNewChat() {
    messages = [];
    activeDraft = null;
    _uploadedPhotoIds.clear();
    isAiTyping = false;
    notifyListeners();
  }

  void updateActiveDraft(ComplaintDraft updated) {
    activeDraft = updated;
    for (int i = messages.length - 1; i >= 0; i--) {
      if (messages[i].complaintCard?.draftId == updated.draftId) {
        messages[i] = messages[i].copyWith(complaintCard: updated);
        break;
      }
    }
    notifyListeners();
  }

  Future<void> addPhotosToDraft(
    ComplaintDraft draft,
    List<AttachedPhoto> photos,
  ) async {
    await _uploadPhotos(draft.draftId, photos);
    updateActiveDraft(draft.copyWith(photos: [...draft.photos, ...photos]));
  }

  Future<ComplaintDraft?> sendUserMessage({
    required String text,
    List<AttachedPhoto> photos = const [],
    ComplaintLocation? location,
    bool isVoice = false,
    Duration? voiceDuration,
    String? audioFilePath,
  }) async {
    final trimmed = text.trim();
    final hasAudio = audioFilePath != null && audioFilePath.isNotEmpty;
    if (trimmed.isEmpty && photos.isEmpty && location == null && !hasAudio) {
      return null;
    }
    if (isAiTyping) return null;

    final userMessageId = _uuid.v4();
    final userMessage = ChatMessage(
      id: userMessageId,
      sender: ChatSender.user,
      text: trimmed.isNotEmpty
          ? trimmed
          : hasAudio
          ? 'Voice note sent — transcribing...'
          : location != null
          ? 'Pinned location: ${location.shortLabel}'
          : 'Uploaded ${photos.length} evidence photo${photos.length == 1 ? '' : 's'}',
      timestamp: DateTime.now(),
      photos: photos,
      location: location,
      isVoiceMessage: isVoice || hasAudio,
      voiceDuration:
          voiceDuration ??
          (isVoice
              ? Duration(seconds: max(3, (trimmed.length / 10).round()))
              : null),
    );
    messages = [...messages, userMessage];
    isAiTyping = true;
    notifyListeners();

    try {
      if (trimmed.isEmpty && !hasAudio && activeDraft?.draftId != null) {
        await _uploadPhotos(activeDraft!.draftId, photos);
        activeDraft = activeDraft!.copyWith(
          photos: [...activeDraft!.photos, ...photos],
        );
        messages = [
          ...messages,
          ChatMessage(
            id: _uuid.v4(),
            sender: ChatSender.assistant,
            text: 'Evidence photos have been attached to your complaint draft.',
            timestamp: DateTime.now(),
          ),
        ];
        return null;
      }
      if (trimmed.isEmpty && !hasAudio) {
        throw StateError('Describe the civic issue before attaching evidence.');
      }

      final prompt = trimmed.isEmpty
          ? null
          : location == null
          ? trimmed
          : '$trimmed\nReported location: ${location.shortLabel}. '
                '${location.address}. GPS coordinates: ${location.latitude}, ${location.longitude}.';
      final response = await apiClient.createIntakeDraft(
        text: prompt,
        // Always let backend Whisper + LLM auto-detect spoken/typed language (MR/HI/EN)
        // instead of forcing the app UI language ('en') on Hindi/Marathi voice notes.
        languageMode: 'auto',
        languageHint: hasAudio ? null : (language == 'en' ? null : language),
        draftId: activeDraft?.draftId,
        audioFilePath: hasAudio ? audioFilePath : null,
      );
      final extraction = response.extraction;
      if (hasAudio && trimmed.isEmpty && extraction.originalText.trim().isNotEmpty) {
        final lines = extraction.originalText
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final heard = lines.isNotEmpty ? lines.last : extraction.originalText.trim();
        messages = [
          for (final msg in messages)
            if (msg.id == userMessageId)
              ChatMessage(
                id: msg.id,
                sender: msg.sender,
                text: heard,
                timestamp: msg.timestamp,
                photos: msg.photos,
                location: msg.location,
                isVoiceMessage: true,
                voiceDuration: msg.voiceDuration,
              )
            else
              msg,
        ];
      }
      ComplaintDraft? nextDraft;
      if (response.draftId != null &&
          extraction.intentScope != 'OUT_OF_SCOPE') {
        final category = _categoryFor(extraction.suggestedCategoryId);
        final existingPhotos = activeDraft?.photos ?? const <AttachedPhoto>[];
        nextDraft = ComplaintDraft(
          draftId: response.draftId!,
          title: extraction.suggestedSubcategory.isNotEmpty
              ? extraction.suggestedSubcategory
              : extraction.suggestedCategoryName,
          description: extraction.aiSummary.trim().isNotEmpty
              ? extraction.aiSummary.trim()
              : extraction.originalText,
          aiSummary: extraction.aiSummary,
          categoryId: extraction.suggestedCategoryId,
          categoryName: extraction.suggestedCategoryName,
          departmentId: category?.responsibleDepartmentId ?? '',
          departmentName: category == null
              ? 'Department assignment pending'
              : (_departmentNames[category.responsibleDepartmentId] ??
                    category.responsibleDepartmentId),
          urgency: extraction.urgency,
          slaDays: category?.slaDays ?? 0,
          confidence: extraction.confidence,
          sensitive: category?.sensitive ?? false,
          anonymousProtection: category?.identityHiding ?? false,
          location:
              location ??
              (extraction.broadLocationTaluka != null
                  ? ComplaintLocation(
                      address:
                          extraction.broadLocationLocality ??
                          extraction.broadLocationTaluka!,
                      locality: extraction.broadLocationLocality ?? '',
                      taluka: extraction.broadLocationTaluka!,
                      latitude: 0,
                      longitude: 0,
                    )
                  : null),
          photos: [...existingPhotos, ...photos],
          citizenName: currentUser.fullName,
          citizenEmail: currentUser.email,
          citizenPhone: citizenPhone,
          missingHints: extraction.missingFields,
          additionalIssues: extraction.additionalIssues,
          createdAt: DateTime.now(),
        );
        activeDraft = nextDraft;
        await _uploadPhotos(nextDraft.draftId, photos);
      }

      final reply = extraction.assistantReplyLocalized.isNotEmpty
          ? extraction.assistantReplyLocalized
          : extraction.confirmationPromptLocalized;
      final showCardInChat = extraction.readyToSubmit && nextDraft != null;
      messages = [
        ...messages,
        ChatMessage(
          id: _uuid.v4(),
          sender: ChatSender.assistant,
          text: reply.isNotEmpty
              ? reply
              : 'I could not prepare a complaint draft. Please add more details.',
          timestamp: DateTime.now(),
          complaintCard: showCardInChat ? nextDraft : null,
          isGuardrail: extraction.intentScope == 'OUT_OF_SCOPE',
          quickSuggestions: extraction.intentScope == 'TRACK_GRIEVANCE'
              ? const ['View my complaints']
              : const [],
        ),
      ];
      return showCardInChat ? nextDraft : null;
    } catch (_) {
      rethrow;
    } finally {
      isAiTyping = false;
      notifyListeners();
    }
  }

  Future<void> _uploadPhotos(String draftId, List<AttachedPhoto> photos) async {
    for (final photo in photos) {
      if (_uploadedPhotoIds.contains(photo.id)) continue;
      await apiClient.uploadPhotoAttachment(draftId: draftId, photo: photo);
      _uploadedPhotoIds.add(photo.id);
    }
  }

  Future<StoredComplaint> registerComplaint(ComplaintDraft draft) async {
    final bundle = await apiClient.submitGrievanceBundle(
      draftId: draft.draftId,
      idempotencyKey: 'flutter-${_uuid.v4()}',
      confirmedCategoryId: draft.categoryId,
      confirmedTaluka: draft.location?.taluka,
      confirmedLocality: draft.location?.locality,
      confirmedDescription: draft.description,
      submitAdditionalIssues: true,
    );
    final record = _toStoredComplaint(bundle.primary);
    final extraRecords = bundle.additional.map(_toStoredComplaint).toList();
    final allNew = [record, ...extraRecords];
    final newIds = allNew.map((e) => e.id).toSet();
    complaints = [
      ...allNew,
      ...complaints.where((item) => !newIds.contains(item.id)),
    ];
    updateActiveDraft(
      draft.copyWith(
        isRegistered: true,
        registeredTicketCode: bundle.primary.trackingCode,
      ),
    );
    final summaryText = extraRecords.isEmpty
        ? 'Your complaint has been submitted. Tracking code: ${bundle.primary.trackingCode}'
        : '${allNew.length} complaints submitted across respective departments:\n'
              '${allNew.map((e) => '• ${e.trackingCode} — ${e.departmentName}').join('\n')}';
    messages = [
      ...messages,
      ChatMessage(
        id: _uuid.v4(),
        sender: ChatSender.assistant,
        text: summaryText,
        timestamp: DateTime.now(),
        quickSuggestions: const ['View my complaints', 'Start new complaint'],
      ),
    ];
    notifyListeners();
    await refreshComplaints();
    return record;
  }

  Future<void> updateComplaintFeedback({
    required String complaintId,
    required bool confirmClosed,
    String comment = '',
  }) async {
    await apiClient.submitFeedback(
      id: complaintId,
      outcome: confirmClosed ? 'CONFIRMED' : 'DISPUTED',
      comment: comment,
    );
    await refreshComplaints();
  }

  StoredComplaint? findByTrackingCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final complaint in complaints) {
      if (complaint.trackingCode.toUpperCase() == normalized) return complaint;
    }
    return null;
  }
}
