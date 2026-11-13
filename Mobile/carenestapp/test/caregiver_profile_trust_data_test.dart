import 'dart:convert';

import 'package:carenestapp/features/home/data/profile_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('loads public caregiver trust data and reviews', () async {
    final service = ProfileService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/Profile/public/user-1')) {
          return _response({
            'success': true,
            'data': {
              'caregiverProfileId': 'caregiver-1',
              'hasHealthCertificate': true,
              'certificates': [
                {
                  'name': 'Sơ cấp cứu cơ bản',
                  'issuingOrganization': 'CareNest Academy',
                  'verificationStatus': 2,
                },
              ],
            },
          });
        }

        if (request.url.path.endsWith('/reviews/caregivers/caregiver-1')) {
          return _response({
            'success': true,
            'data': {
              'averageRating': 4.8,
              'totalReviews': 1,
              'items': [
                {
                  'reviewerName': 'Gia đình An',
                  'rating': 5,
                  'comment': 'Tận tâm và đúng giờ.',
                },
              ],
            },
          });
        }

        return http.Response('Not found', 404);
      }),
    );

    final profile = await service.getPublicProfile('user-1');
    final reviews = await service.getCaregiverReviews('caregiver-1');

    expect(profile?['hasHealthCertificate'], isTrue);
    expect(
      (profile?['certificates'] as List).single['name'],
      'Sơ cấp cứu cơ bản',
    );
    expect(reviews?['totalReviews'], 1);
    expect((reviews?['items'] as List).single['rating'], 5);
  });
}

http.Response _response(Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);
