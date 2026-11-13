import 'package:carenestapp/features/moderator/models/moderator_verification_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses verification list pagination and request details', () {
    final result = ModeratorVerificationPageResult.fromJson({
      'items': [
        {
          'id': 'request-1',
          'requestType': 3,
          'status': 1,
          'caregiverName': 'Nguyen Van A',
          'caregiverEmail': 'a@example.com',
          'createdAt': '2026-11-02T10:00:00Z',
        },
      ],
      'totalCount': 11,
      'page': 1,
      'pageSize': 10,
    });

    expect(result.totalPages, 2);
    expect(result.items.single.requestType, 3);
    expect(result.items.single.status, 1);
  });

  test('keeps document metadata and detects expired documents by date', () {
    final document = ModeratorVerificationDocument.fromJson({
      'id': 'document-1',
      'documentType': 5,
      'fileName': 'health.pdf',
      'fileSize': 2048,
      'expiryDate': '2020-01-01T00:00:00Z',
      'documentUrl': 'https://example.com/health.pdf',
      'createdAt': '2026-11-01T10:00:00Z',
    });

    expect(document.documentType, 5);
    expect(document.fileSize, 2048);
    expect(document.documentUrl, 'https://example.com/health.pdf');
    expect(document.isExpired, isTrue);
  });
}
