import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/demo_models.dart';
import '../models/grievance_models.dart';

abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String? token);
}

class SecureTokenStorage implements TokenStorage {
  static const _key = 'samadhan_mobile_jwt';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> readToken() => _storage.read(key: _key);

  @override
  Future<void> writeToken(String? token) async {
    if (token == null) {
      await _storage.delete(key: _key);
    } else {
      await _storage.write(key: _key, value: token);
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class SamadhanApiClient {
  final String baseUrl;
  final http.Client httpClient;
  final TokenStorage tokenStorage;

  SamadhanApiClient({
    String? baseUrl,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
  }) : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
       httpClient = httpClient ?? http.Client(),
       tokenStorage = tokenStorage ?? SecureTokenStorage();

  Future<Map<String, String>> _headers({bool jsonBody = true}) async {
    final token = await tokenStorage.readToken();
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response res) {
    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(res.body);
      } catch (_) {
        body = null;
      }
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = body is Map && body['detail'] != null
          ? (body['detail'] is String
                ? body['detail'].toString()
                : jsonEncode(body['detail']))
          : (res.statusCode == 502 || res.statusCode == 503
                ? 'Server is waking up (${res.statusCode}). Please try again in a moment.'
                : 'Request failed (${res.statusCode})');
      throw ApiException(res.statusCode, msg);
    }
    return body;
  }

  Future<TokenResponse> login(String email, String password) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: await _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = TokenResponse.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
    await tokenStorage.writeToken(data.accessToken);
    return data;
  }

  Future<TokenResponse> googleMobileSignIn(String idToken) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/google/mobile'),
      headers: await _headers(),
      body: jsonEncode({'id_token': idToken}),
    );
    final data = TokenResponse.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
    await tokenStorage.writeToken(data.accessToken);
    return data;
  }

  Future<GoogleMobileStartResult> googleMobileStart(String idToken) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/google/mobile-start'),
      headers: await _headers(),
      body: jsonEncode({'id_token': idToken}),
    );
    final result = GoogleMobileStartResult.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
    if (result.status == 'authenticated' && result.token != null && result.token!.accessToken.isNotEmpty) {
      await tokenStorage.writeToken(result.token!.accessToken);
    }
    return result;
  }

  Future<TokenResponse> completeGoogleRegistration({
    required String pendingRegistrationToken,
    required String fullName,
    required String role,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    required String preferredLanguage,
    String? departmentId,
    List<String>? departmentIds,
    String? designation,
    String? employeeId,
    bool emailNotificationsEnabled = false,
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/google/complete-registration'),
      headers: await _headers(),
      body: jsonEncode({
        'pending_registration_token': pendingRegistrationToken,
        'full_name': fullName,
        'role': role,
        'phone_number': phoneNumber,
        'password': password,
        'confirm_password': confirmPassword,
        'preferred_language': preferredLanguage,
        if (departmentId != null && departmentId.isNotEmpty)
          'department_id': departmentId,
        if (departmentIds != null && departmentIds.isNotEmpty)
          'department_ids': departmentIds,
        if (designation != null && designation.isNotEmpty)
          'designation': designation,
        if (employeeId != null && employeeId.isNotEmpty)
          'employee_id': employeeId,
        'email_notifications_enabled': emailNotificationsEnabled,
      }),
    );
    final data = TokenResponse.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
    if (!data.pendingApproval && data.accessToken.isNotEmpty) {
      await tokenStorage.writeToken(data.accessToken);
    }
    return data;
  }

  Future<List<DepartmentOption>> registrationDepartments() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/auth/departments'),
      headers: {'Accept': 'application/json'},
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list
        .map((e) => DepartmentOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TokenResponse> register({
    required String fullName,
    required String email,
    required String password,
    required String preferredLanguage,
    String? phoneNumber,
    bool emailNotificationsEnabled = false,
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: await _headers(),
      body: jsonEncode({
        'full_name': fullName,
        'email': email,
        'password': password,
        'preferred_language': preferredLanguage,
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phone_number': phoneNumber.trim(),
        'email_notifications_enabled': emailNotificationsEnabled,
      }),
    );
    final data = TokenResponse.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
    await tokenStorage.writeToken(data.accessToken);
    return data;
  }

  Future<void> registerOfficial({
    required String fullName,
    required String email,
    required String password,
    required String phoneNumber,
    required String role,
    required String departmentId,
    List<String>? departmentIds,
    String? employeeId,
    bool emailNotificationsEnabled = false,
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/auth/register-official'),
      headers: await _headers(),
      body: jsonEncode({
        'full_name': fullName,
        'email': email,
        'password': password,
        'phone_number': phoneNumber,
        'role': role,
        'department_id': departmentId,
        if (departmentIds != null && departmentIds.isNotEmpty)
          'department_ids': departmentIds,
        'employee_id': ?employeeId,
        'email_notifications_enabled': emailNotificationsEnabled,
      }),
    );
    _decodeResponse(res);
  }

  Future<UserProfile> me() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: await _headers(jsonBody: false),
    );
    return UserProfile.fromJson(_decodeResponse(res) as Map<String, dynamic>);
  }

  Future<void> logout() => tokenStorage.writeToken(null);

  Future<List<CategoryPolicy>> listCategories() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/categories'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list
        .map((e) => CategoryPolicy.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Map<String, dynamic>>> listDepartments() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/departments'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<IntakeDraftResponse> createIntakeDraft({
    String? text,
    String? languageHint,
    String languageMode = 'auto',
    String? draftId,
    String? audioFilePath,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/grievances/intake-draft'),
    );
    final headers = await _headers(jsonBody: false);
    req.headers.addAll(headers);
    if (text != null && text.trim().isNotEmpty) {
      req.fields['text'] = text.trim();
    }
    req.fields['language_mode'] = languageMode;
    if (languageHint != null && languageHint.isNotEmpty) {
      req.fields['language_hint'] = languageHint;
    }
    if (draftId != null && draftId.isNotEmpty) {
      req.fields['draft_id'] = draftId;
    }
    if (audioFilePath != null && audioFilePath.isNotEmpty) {
      req.files.add(
        await http.MultipartFile.fromPath('audio_file', audioFilePath),
      );
    }
    final streamed = await httpClient.send(req);
    final res = await http.Response.fromStream(streamed);
    return IntakeDraftResponse.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
  }

  Future<void> uploadPhotoAttachment({
    String? draftId,
    String? grievanceId,
    required AttachedPhoto photo,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/grievances/attachments'),
    );
    request.headers.addAll(await _headers(jsonBody: false));
    if (draftId != null && draftId.isNotEmpty) {
      request.fields['draft_id'] = draftId;
    }
    if (grievanceId != null && grievanceId.isNotEmpty) {
      request.fields['grievance_id'] = grievanceId;
    }
    final safeName = () {
      final lower = photo.name.toLowerCase();
      if (lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp')) {
        return photo.name;
      }
      return photo.mimeType.contains('png')
          ? 'evidence.png'
          : (photo.mimeType.contains('webp') ? 'evidence.webp' : 'evidence.jpg');
    }();
    request.files.add(
      http.MultipartFile.fromBytes('file', photo.bytes, filename: safeName),
    );
    final streamed = await httpClient.send(request);
    final response = await http.Response.fromStream(streamed);
    _decodeResponse(response);
  }

  Future<({GrievanceSummary primary, List<GrievanceSummary> additional})>
  submitGrievanceBundle({
    required String draftId,
    required String idempotencyKey,
    String? confirmedCategoryId,
    String? confirmedTaluka,
    String? confirmedLocality,
    String? confirmedDescription,
    bool submitAdditionalIssues = true,
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/grievances'),
      headers: await _headers(),
      body: jsonEncode({
        'draft_id': draftId,
        'idempotency_key': idempotencyKey,
        if (confirmedCategoryId != null && confirmedCategoryId.isNotEmpty)
          'confirmed_category_id': confirmedCategoryId,
        if (confirmedTaluka != null && confirmedTaluka.isNotEmpty)
          'confirmed_taluka': confirmedTaluka,
        if (confirmedLocality != null && confirmedLocality.isNotEmpty)
          'confirmed_locality': confirmedLocality,
        if (confirmedDescription != null && confirmedDescription.isNotEmpty)
          'confirmed_description': confirmedDescription,
        'submit_additional_issues': submitAdditionalIssues,
      }),
    );
    final body = _decodeResponse(res) as Map<String, dynamic>;
    final primary = GrievanceSummary.fromJson(
      body['grievance'] as Map<String, dynamic>,
    );
    final extras = ((body['additional_grievances'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(GrievanceSummary.fromJson)
        .toList();
    return (primary: primary, additional: extras);
  }

  Future<GrievanceSummary> submitGrievance({
    required String draftId,
    required String idempotencyKey,
    String? confirmedCategoryId,
    String? confirmedTaluka,
    String? confirmedLocality,
    String? confirmedDescription,
    bool submitAdditionalIssues = true,
  }) async {
    final bundle = await submitGrievanceBundle(
      draftId: draftId,
      idempotencyKey: idempotencyKey,
      confirmedCategoryId: confirmedCategoryId,
      confirmedTaluka: confirmedTaluka,
      confirmedLocality: confirmedLocality,
      confirmedDescription: confirmedDescription,
      submitAdditionalIssues: submitAdditionalIssues,
    );
    return bundle.primary;
  }

  Future<List<GrievanceSummary>> myGrievances() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/grievances/my'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list
        .map((e) => GrievanceSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<GrievanceSummary>> officerQueue({
    String? status,
    String? departmentId,
    int limit = 100,
  }) async {
    final query = <String, String>{
      'limit': '$limit',
      if (status != null && status.isNotEmpty) 'status': status,
      if (departmentId != null && departmentId.isNotEmpty)
        'department_id': departmentId,
    };
    final uri = Uri.parse('$baseUrl/grievances').replace(queryParameters: query);
    final res = await httpClient.get(
      uri,
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list
        .map((e) => GrievanceSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<GrievanceSummary> updateGrievanceStatus({
    required String id,
    required String status,
    String? resolutionText,
    String? notes,
  }) async {
    final res = await httpClient.patch(
      Uri.parse('$baseUrl/grievances/$id/status'),
      headers: await _headers(),
      body: jsonEncode({
        'new_status': status,
        if (resolutionText != null && resolutionText.trim().isNotEmpty)
          'resolution_text': resolutionText.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }),
    );
    return GrievanceSummary.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
  }

  Future<List<NotificationItem>> myNotifications() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/notifications'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<NotificationItem> markNotificationRead(String id) async {
    final res = await httpClient.patch(
      Uri.parse('$baseUrl/notifications/$id/read'),
      headers: await _headers(jsonBody: false),
    );
    return NotificationItem.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
  }

  Future<GrievanceDetail> getGrievanceDetail(String id) async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/grievances/$id'),
      headers: await _headers(jsonBody: false),
    );
    return GrievanceDetail.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
  }

  Future<GrievanceSummary> submitFeedback({
    required String id,
    required String outcome, // CONFIRMED | DISPUTED
    String comment = '',
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/grievances/$id/feedback'),
      headers: await _headers(),
      body: jsonEncode({'outcome': outcome, 'comment': comment}),
    );
    return GrievanceSummary.fromJson(
      _decodeResponse(res) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> trackPublic(String trackingCode) async {
    final res = await httpClient.get(
      Uri.parse(
        '$baseUrl/grievances/track/${Uri.encodeComponent(trackingCode)}',
      ),
      headers: {'Accept': 'application/json'},
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  // ---------------------------------------------------------------------------
  // HackFusion 4.0 Extensions (01 - 07)
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> getEscalationTimeline(String grievanceId) async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/extensions/escalations/$grievanceId/timeline'),
      headers: await _headers(jsonBody: false),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> disputeAndReopen({
    required String grievanceId,
    required String reason,
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/extensions/escalations/$grievanceId/dispute'),
      headers: await _headers(),
      body: jsonEncode({'reason': reason}),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getGrievanceTasks(String grievanceId) async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/extensions/tasks/$grievanceId'),
      headers: await _headers(jsonBody: false),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> completeTask(String taskId) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/extensions/tasks/item/$taskId/complete'),
      headers: await _headers(jsonBody: false),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> listEvidence(String grievanceId) async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/extensions/evidence/$grievanceId'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> getHotspots() async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/extensions/hotspots/analyze'),
      headers: await _headers(jsonBody: false),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> listSecurityEvents({
    int limit = 30,
  }) async {
    final res = await httpClient.get(
      Uri.parse('$baseUrl/extensions/security/events?limit=$limit'),
      headers: await _headers(jsonBody: false),
    );
    final list = _decodeResponse(res) as List<dynamic>;
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> submitOfflineComplaint({
    required String idempotencyKey,
    required String complaintText,
    String categoryId = 'C001',
    String taluka = 'Nanded',
    String locality = 'Station Road',
  }) async {
    final res = await httpClient.post(
      Uri.parse('$baseUrl/extensions/offline/submit'),
      headers: await _headers(),
      body: jsonEncode({
        'idempotency_key': idempotencyKey,
        'complaint_text': complaintText,
        'category_id': categoryId,
        'taluka': taluka,
        'locality': locality,
      }),
    );
    return _decodeResponse(res) as Map<String, dynamic>;
  }
}
