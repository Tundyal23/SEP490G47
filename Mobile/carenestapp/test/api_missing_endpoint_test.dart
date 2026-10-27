import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('server failure reports server error without exposing response details', () async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
    for (final body in ['', '<html>SqlException: internal database details</html>']) {
      final client = ApiClient(
        client: MockClient((_) async => http.Response(body, 500)),
      );
      await expectLater(
        client.request('GET', '/subscriptions/context'),
        throwsA(isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Máy chủ CareNest đang gặp lỗi xử lý. Vui lòng thử lại sau.',
        )),
      );
    }
  });
  test('missing endpoint with empty or HTML response reports backend version issue', () async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
    for (final body in ['', '<html>Not Found</html>']) {
      final client = ApiClient(
        client: MockClient((_) async => http.Response(body, 404)),
      );
      await expectLater(
        client.request('GET', '/Onboarding/caregiver/options'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('backend đã được cập nhật'),
          ),
        ),
      );
    }
  });
  test('business 404 keeps the authoritative transaction error message', () async {
    SharedPreferences.setMockInitialValues({});
    await SessionStore.save({'accessToken': 'test', 'refreshToken': 'refresh'});
    final client = ApiClient(
      client: MockClient(
        (_) async => http.Response(
          '{"success":false,"message":"Không tìm thấy giao dịch thanh toán."}',
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    await expectLater(
      client.request('GET', '/subscriptions/payment-status/not-owned'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Không tìm thấy giao dịch thanh toán.',
        ),
      ),
    );
  });
}
