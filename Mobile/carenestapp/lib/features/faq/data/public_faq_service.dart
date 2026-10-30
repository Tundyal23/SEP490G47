import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_config.dart';
import '../models/public_faq.dart';

class PublicFaqService {
  PublicFaqService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<PublicFaq>> getFaqs() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/Faq/public')
        .replace(queryParameters: const {'page': '1', 'pageSize': '100'});

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PublicFaqException(
          'Không thể tải câu hỏi (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException();
      final root = Map<String, dynamic>.from(decoded);
      final data = root['data'] ?? root['Data'];
      if ((root['success'] ?? root['Success']) != true) {
        throw PublicFaqException(
          (root['message'] ?? root['Message'])?.toString() ??
              'Máy chủ trả về dữ liệu không hợp lệ.',
        );
      }

      final items = data is List
          ? data
          : data is Map
          ? (data['items'] ?? data['Items'])
          : null;
      if (items is! List) return const <PublicFaq>[];
      return items
          .whereType<Map>()
          .map((item) => PublicFaq.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.question.isNotEmpty && item.answer.isNotEmpty)
          .toList(growable: false);
    } on TimeoutException {
      throw const PublicFaqException(
        'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
      );
    } on http.ClientException {
      throw const PublicFaqException('Không thể kết nối tới máy chủ CareNest.');
    } on FormatException {
      throw const PublicFaqException(
        'Dữ liệu câu hỏi từ máy chủ không đúng định dạng.',
      );
    }
  }

  void dispose() => _client.close();
}

class PublicFaqException implements Exception {
  const PublicFaqException(this.message);

  final String message;

  @override
  String toString() => message;
}
