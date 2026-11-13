import 'package:carenestapp/features/care_tasks/models/care_task_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('care task timestamps without a suffix are interpreted as UTC', () {
    final occurrence = CareTaskOccurrence.fromJson({
      'id': 'occurrence-1',
      'templateId': 'template-1',
      'contractId': 'contract-1',
      'elderProfileId': 'elder-1',
      'title': 'tasktest01',
      'scheduledStartAtUtc': '2026-11-12T09:00:00',
      'scheduledEndAtUtc': '2026-11-12T09:15:00',
      'completedAt': '2026-11-12T09:00:45.5947237',
      'status': 1,
    });

    expect(occurrence.scheduledStartAt.toUtc(), DateTime.utc(2026, 11, 12, 9));
    expect(
      occurrence.scheduledEndAt!.toUtc(),
      DateTime.utc(2026, 11, 12, 9, 15),
    );
    expect(
      occurrence.completedAt!.toUtc(),
      DateTime.utc(2026, 11, 12, 9, 0, 45, 594, 723),
    );
  });

  test('care task timestamps with an offset retain the same instant', () {
    final occurrence = CareTaskOccurrence.fromJson({
      'id': 'occurrence-2',
      'templateId': 'template-2',
      'contractId': 'contract-2',
      'elderProfileId': 'elder-2',
      'title': 'tasktest01',
      'scheduledStartAtUtc': '2026-11-12T16:00:00+07:00',
      'scheduledEndAtUtc': '2026-11-12T09:15:00Z',
      'status': 0,
    });

    expect(occurrence.scheduledStartAt.toUtc(), DateTime.utc(2026, 11, 12, 9));
    expect(
      occurrence.scheduledEndAt!.toUtc(),
      DateTime.utc(2026, 11, 12, 9, 15),
    );
  });

  test(
    'task response exposes image and video evidence to both participants',
    () {
      final occurrence = CareTaskOccurrence.fromJson({
        'id': 'occurrence-3',
        'templateId': 'template-3',
        'contractId': 'contract-3',
        'elderProfileId': 'elder-3',
        'title': 'Minh chứng chăm sóc',
        'scheduledStartAtUtc': '2026-11-12T09:00:00Z',
        'status': 1,
        'evidences': [
          {
            'id': 'image-1',
            'mediaType': 1,
            'fileName': 'cham-soc.png',
            'url': 'https://example.com/image',
          },
          {
            'id': 'video-1',
            'mediaType': 2,
            'fileName': 'cham-soc.mp4',
            'url': 'https://example.com/video',
          },
        ],
      });

      expect(occurrence.evidenceCount, 2);
      expect(occurrence.evidences.first.isVideo, isFalse);
      expect(occurrence.evidences.last.isVideo, isTrue);
      expect(occurrence.evidences.last.url, 'https://example.com/video');
    },
  );
}
