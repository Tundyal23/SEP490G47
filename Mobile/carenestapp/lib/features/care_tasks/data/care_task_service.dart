import '../../../core/network/api_client.dart';
import '../models/care_task_models.dart';

class CareTaskService {
  CareTaskService({ApiClient? client}) : _client = client ?? ApiClient.shared;

  final ApiClient _client;

  Future<List<CareTaskContract>> familyContracts() async =>
      _asList(await _client.request('GET', '/care-tasks/family/contracts'))
          .map(CareTaskContract.fromJson)
          .toList();

  Future<List<CareTaskOccurrence>> familyOccurrences({
    required String contractId,
    required DateTime date,
  }) async => _occurrences(
    await _client.request(
      'GET',
      '/care-tasks/family/occurrences?contractId=$contractId&date=${_dateOnly(date)}',
    ),
  );

  Future<List<CareTaskOccurrence>> caregiverOccurrences({
    required DateTime fromDate,
    required DateTime toDate,
  }) async => _occurrences(
    await _client.request(
      'GET',
      '/care-tasks/caregiver?fromDate=${_dateOnly(fromDate)}&toDate=${_dateOnly(toDate)}',
    ),
  );

  Future<CareTaskOccurrence> occurrence(String occurrenceId) async =>
      CareTaskOccurrence.fromJson(
        Map<String, dynamic>.from(
          await _client.request('GET', '/care-tasks/occurrences/$occurrenceId')
              as Map,
        ),
      );

  Future<void> createTemplate(CareTaskTemplateDraft draft) async {
    await _client.request(
      'POST',
      '/care-tasks/templates',
      body: draft.toJson(),
    );
  }

  Future<void> deleteTemplate(String templateId) async {
    await _client.request('DELETE', '/care-tasks/templates/$templateId');
  }

  Future<CareTaskOccurrence> completeOccurrence(
    String occurrenceId, {
    String? note,
  }) async => CareTaskOccurrence.fromJson(
    Map<String, dynamic>.from(
      await _client.request(
        'POST',
        '/care-tasks/occurrences/$occurrenceId/complete',
        body: {'completionNote': note?.trim()},
      ) as Map,
    ),
  );

  Future<CareTaskEvidence> uploadEvidence(
    String occurrenceId,
    ApiFile file,
  ) async => CareTaskEvidence.fromJson(
    Map<String, dynamic>.from(
      await _client.request(
        'POST',
        '/care-tasks/occurrences/$occurrenceId/evidences',
        body: file,
      ) as Map,
    ),
  );

  Future<void> deleteEvidence(String occurrenceId, String evidenceId) async {
    await _client.request(
      'DELETE',
      '/care-tasks/occurrences/$occurrenceId/evidences/$evidenceId',
    );
  }

  List<CareTaskOccurrence> _occurrences(dynamic json) =>
      _asList(json).map(CareTaskOccurrence.fromJson).toList()
        ..sort((a, b) => a.scheduledStartAt.compareTo(b.scheduledStartAt));

  List<Map<String, dynamic>> _asList(dynamic json) => (json as List)
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList();
}

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
