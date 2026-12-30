import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samadhan_mobile/main.dart';
import 'package:samadhan_mobile/services/api_client.dart';
import 'package:samadhan_mobile/services/demo_ai_engine.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  _InMemoryTokenStorage([this._token]);

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String? token) async {
    _token = token;
  }
}

void main() {
  test('DemoAiEngine extracts a draft from a civic complaint', () {
    final result = DemoAiEngine.processTurn(
      userText: 'Big pothole near Shivaji Nagar Chowk causing accidents',
      attachedPhotos: const [],
      attachedLocation: null,
      existingDraft: null,
      language: 'en',
      citizenName: 'Aarav',
      citizenEmail: 'aarav@example.com',
      citizenPhone: '+91 98230 44120',
    );

    expect(result.draft, isNotNull);
    expect(result.draft!.categoryId, 'C001');
    expect(result.draft!.departmentId, 'PWD-01');
  });

  testWidgets('Get started opens login and does not bypass authentication', (
    tester,
  ) async {
    final api = SamadhanApiClient(
      baseUrl: 'http://localhost:8000/api/v1',
      tokenStorage: _InMemoryTokenStorage(),
      httpClient: MockClient((_) async => http.Response('{}', 404)),
    );

    await tester.pumpWidget(SamadhanMobileApp(apiClient: api));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Hi, Aarav'), findsNothing);
  });

  testWidgets('Login can open the citizen registration flow', (tester) async {
    final api = SamadhanApiClient(
      baseUrl: 'http://localhost:8000/api/v1',
      tokenStorage: _InMemoryTokenStorage(),
      httpClient: MockClient((_) async => http.Response('{}', 404)),
    );

    await tester.pumpWidget(SamadhanMobileApp(apiClient: api));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Create Account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Select your role'), findsOneWidget);

    await tester.tap(find.text('Citizen').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
  });

  testWidgets(
    'Authenticated citizen sees real empty state and full-screen chat',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = SamadhanApiClient(
        baseUrl: 'http://localhost:8000/api/v1',
        tokenStorage: _InMemoryTokenStorage('valid-token'),
        httpClient: MockClient((request) async {
          switch (request.url.path) {
            case '/api/v1/auth/me':
              return http.Response(
                jsonEncode({
                  'id': 'd8725357-1521-4f78-9a5f-f33bedf701d1',
                  'email': 'riya@example.com',
                  'full_name': 'Riya Patil',
                  'role': 'CITIZEN',
                  'department_id': null,
                  'preferred_language': 'en',
                  'account_status': 'APPROVED',
                }),
                200,
              );
            case '/api/v1/grievances/my':
            case '/api/v1/categories':
            case '/api/v1/departments':
              return http.Response('[]', 200);
            default:
              return http.Response('{}', 404);
          }
        }),
      );

      await tester.pumpWidget(SamadhanMobileApp(apiClient: api));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Welcome, Riya Patil'), findsOneWidget);
      await tester.tap(find.text('Citizen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hello, Riya'), findsOneWidget);
      expect(find.text('No complaints yet'), findsOneWidget);
      expect(find.text('Aarav'), findsNothing);
      expect(
        find.byKey(const Key('citizen_bottom_navigation')),
        findsOneWidget,
      );

      await tester.tap(find.text('Assistant'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Samadhan AI'), findsOneWidget);
      expect(find.text('Fill complaint details manually'), findsOneWidget);
      expect(find.byKey(const Key('citizen_bottom_navigation')), findsNothing);
    },
  );
}
