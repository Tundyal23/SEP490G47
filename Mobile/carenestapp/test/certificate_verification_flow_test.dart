import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/verification/data/verification_service.dart';
import 'package:carenestapp/features/verification/presentation/verification_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ApiClientFake extends ApiClient {
  _ApiClientFake({this.response});
  final Map<String, dynamic>? response;
  String? path;
  Object? body;

  @override
  Future<dynamic> request(
    String method,
    String path, {
    Object? body,
    Duration? timeout,
  }) async {
    this.path = path;
    this.body = body;
    return response ??
        {'id': 'draft', 'requestType': 2, 'status': 0, 'documents': []};
  }
}

void main() {
  test('new certificate metadata is sent with the draft request', () async {
    final client = _ApiClientFake();
    await VerificationService(client: client).draft(
      2,
      null,
      name: 'Sơ cấp cứu',
      issuingOrganization: 'Hội Chữ thập đỏ',
      issueDate: DateTime(2025, 1, 2),
      expiryDate: DateTime(2028, 1, 2),
    );

    expect(client.path, '/caregiver-verifications/certificate/draft');
    expect(client.body, {
      'name': 'Sơ cấp cứu',
      'issuingOrganization': 'Hội Chữ thập đỏ',
      'issueDate': '2025-01-02',
      'expiryDate': '2028-01-02',
    });
  });

  testWidgets('caregiver can enter a certificate with an empty profile', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationEditor(
          user: const AuthenticatedUser(
            id: 'caregiver',
            email: 'caregiver@example.test',
            firstName: 'Caregiver',
            lastName: 'Test',
            roles: {'caregiver'},
          ),
          service: VerificationService(client: _ApiClientFake()),
          profileLoader: () async => {'certificates': <Map<String, dynamic>>[]},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('verification-tab-2')),
    );
    await tester.tap(find.byKey(const ValueKey('verification-tab-2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('certificate-name')), findsOneWidget);
    expect(find.text('Chứng chỉ đã khai trong hồ sơ'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('certificate-name')),
      'Chứng chỉ sơ cấp cứu',
    );
    await tester.pump();
    expect(find.text('Chứng chỉ sơ cấp cứu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved certificate draft with evidence can be submitted', (
    tester,
  ) async {
    final client = _ApiClientFake(
      response: {
        'id': 'draft',
        'requestType': 2,
        'status': 0,
        'caregiverCertificateId': 'certificate-id',
        'certificateName': 'Chứng chỉ sơ cấp cứu',
        'documents': [
          {'id': 'document-id', 'documentType': 4, 'fileName': 'proof.pdf'},
        ],
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationEditor(
          user: const AuthenticatedUser(
            id: 'caregiver',
            email: 'caregiver@example.test',
            firstName: 'Caregiver',
            lastName: 'Test',
            roles: {'caregiver'},
          ),
          service: VerificationService(client: client),
          requestId: 'draft',
          profileLoader: () async => {'certificates': <Map<String, dynamic>>[]},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('verification-submit')),
    );
    expect(button.onPressed, isNotNull);
  });
}
