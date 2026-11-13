import 'package:carenestapp/features/moderator/models/moderator_report_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a paged moderator report list', () {
    final result = ModeratorReportPageResult.fromJson({
      'items': [
        {
          'id': 'report-1',
          'reporterName': 'Nguyen Van A',
          'reporterEmail': 'a@example.com',
          'reportedEntityType': 'Message',
          'reason': 'Nội dung không phù hợp',
          'status': 0,
          'severity': 1,
          'createdAt': '2026-11-02T10:00:00Z',
          'isDeleted': false,
        },
      ],
      'totalCount': 15,
      'page': 1,
      'pageSize': 10,
    });

    expect(result.totalPages, 2);
    expect(result.items.single.reportedEntityType, 'Message');
    expect(result.items.single.severity, 1);
  });

  test('parses detail media and reported context', () {
    final detail = ModeratorReportDetail.fromJson({
      'id': 'report-1',
      'reporterName': 'Nguyen Van A',
      'reporterEmail': 'a@example.com',
      'reportedEntityType': 'CareRequest',
      'reason': 'Thông tin sai',
      'status': 0,
      'severity': 0,
      'createdAt': '2026-11-02T10:00:00Z',
      'isDeleted': false,
      'careRequestTitle': 'Cần người chăm sóc tại nhà',
      'evidenceMedia': [
        {'url': 'https://example.com/evidence.png', 'contentType': 'image/png'},
      ],
    });

    expect(detail.careRequestTitle, 'Cần người chăm sóc tại nhà');
    expect(detail.evidenceMedia.single.isImage, isTrue);
  });
}
