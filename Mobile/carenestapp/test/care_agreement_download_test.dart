import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/features/contracts/data/care_agreement_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('contract PDF keeps a PDF filename when the browser hides Content-Disposition', () async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
    const contractId = '12345678-1234-1234-1234-123456789abc';
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/contracts/$contractId/download');
        return http.Response.bytes(
          [37, 80, 68, 70, 45, 49, 46, 52],
          200,
          headers: {'content-type': 'application/pdf'},
        );
      }),
    );

    final document = await CareAgreementService(client: client)
        .download(contractId);

    expect(document.filename, 'CareNest_Care_Agreement_$contractId.pdf');
    expect(document.mimeType, 'application/pdf');
  });
}
