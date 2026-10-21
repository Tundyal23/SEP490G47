import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../models/home_caregiver.dart';

class HomeCaregiverService {
  HomeCaregiverService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<HomeCaregiver>> getFeaturedCaregivers() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/caregivers').replace(
      queryParameters: const {
        'verificationStatus': '2',
        'page': '1',
        'pageSize': '8',
      },
    );

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HomeCaregiverException(
          'Không thể tải người chăm sóc (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const FormatException('Root response is not an object.');
      }

      final root = Map<String, dynamic>.from(decoded);
      final data = root['data'];
      if (root['success'] != true || data is! Map) {
        throw HomeCaregiverException(
          root['message']?.toString() ?? 'Máy chủ trả về dữ liệu không hợp lệ.',
        );
      }

      final items = data['items'];
      if (items is! List) return const <HomeCaregiver>[];

      return items
          .whereType<Map>()
          .map(
            (item) => HomeCaregiver.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false);
    } on TimeoutException {
      throw const HomeCaregiverException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const HomeCaregiverException(
        'Không thể kết nối tới máy chủ CareNest.',
      );
    } on FormatException {
      throw const HomeCaregiverException(
        'Dữ liệu người chăm sóc từ máy chủ không đúng định dạng.',
      );
    }
  }

  void dispose() => _client.close();
}

class HomeCaregiverException implements Exception {
  const HomeCaregiverException(this.message);

  final String message;

  @override
  String toString() => message;
}
