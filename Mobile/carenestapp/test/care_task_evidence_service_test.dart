import 'dart:convert';

import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/care_tasks/data/care_task_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'uploads care task evidence as an authenticated multipart file',
    () async {
      SharedPreferences.setMockInitialValues({});
      await SessionStore.save({
        'accessToken': 'caregiver-token',
        'refreshToken': 'refresh-token',
      });

      late http.Request sent;
      final service = CareTaskService(
        client: ApiClient(
          client: MockClient((request) async {
            sent = request;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'evidence-1',
                  'mediaType': 1,
                  'fileName': 'proof.png',
                  'url': 'https://example.com/proof.png',
                },
              }),
              200,
            );
          }),
        ),
      );

      final evidence = await service.uploadEvidence(
        'occurrence-1',
        const ApiFile(
          bytes: [0x89, 0x50, 0x4e, 0x47],
          filename: 'proof.png',
          mimeType: 'image/png',
        ),
      );

      expect(sent.method, 'POST');
      expect(
        sent.url.path,
        '/api/care-tasks/occurrences/occurrence-1/evidences',
      );
      expect(sent.headers['authorization'], 'Bearer caregiver-token');
      expect(sent.headers['content-type'], contains('multipart/form-data'));
      expect(
        utf8.decode(sent.bodyBytes, allowMalformed: true),
        contains('name="file"'),
      );
      expect(evidence.fileName, 'proof.png');
    },
  );
}
