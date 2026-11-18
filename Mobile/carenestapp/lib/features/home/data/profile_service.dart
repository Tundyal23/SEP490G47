import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/session_store.dart';

class ProfileService {
  ProfileService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String?> _getToken() async {
    final session = await SessionStore.read();
    return session?['accessToken'] as String?;
  }

  String _formatNetworkErrorMessage(Object e) {
    final str = e.toString();
    if (str.contains('ClientException') || str.contains('network error')) {
      return 'Không thể kết nối đến máy chủ (${ApiConfig.baseUrl}). Vui lòng đảm bảo Backend đang chạy. Nếu đang chạy trên Chrome Web, hãy mở tab mới tới "${ApiConfig.hostUrl}/swagger" và chọn "Nâng cao" -> "Tiếp tục truy cập" để cấp quyền SSL.';
    }
    return 'Lỗi kết nối: $e';
  }

  /// Lấy thông tin cá nhân của người dùng hiện tại
  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return null;

      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/Profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          return json['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Lấy hồ sơ công khai với quyền của người xem hiện tại (nếu đã đăng nhập).
  Future<Map<String, dynamic>?> getPublicProfile(String userId) async {
    if (userId.trim().isEmpty) return null;

    try {
      final token = await _getToken();
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/Profile/public/$userId'),
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(json['data'] as Map);
        }
      }
    } catch (_) {
      // The profile screen keeps its discovery-card data when this enrichment fails.
    }
    return null;
  }

  /// Lấy các đánh giá công khai cho một Caregiver.
  Future<Map<String, dynamic>?> getCaregiverReviews(
    String caregiverProfileId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    if (caregiverProfileId.trim().isEmpty) return null;

    try {
      final response = await _client
          .get(
            Uri.parse(
              '${ApiConfig.baseUrl}/reviews/caregivers/$caregiverProfileId?page=$page&pageSize=$pageSize',
            ),
            headers: const {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(json['data'] as Map);
        }
      }
    } catch (_) {
      // Reviews are supplementary content and must not block the profile itself.
    }
    return null;
  }

  /// Tải lên ảnh đại diện
  Future<({bool success, String? avatarUrl, String message})> uploadAvatar(
    XFile file,
  ) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          avatarUrl: null,
          message: 'Phiên đăng nhập đã hết hạn.',
        );
      }

      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        return (
          success: false,
          avatarUrl: null,
          message: 'Kích thước ảnh vượt quá giới hạn 5MB.',
        );
      }

      final extension = file.name.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (mimeType == null) {
        return (
          success: false,
          avatarUrl: null,
          message: 'Chỉ chấp nhận ảnh JPG, JPEG, PNG hoặc WebP.',
        );
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/Profile/upload-avatar'),
      );
      request.headers['Authorization'] = 'Bearer $token';

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name.isNotEmpty ? file.name : 'avatar.png',
          contentType: MediaType.parse(mimeType),
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 25),
      );
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        final json = jsonDecode(responseBody) as Map<String, dynamic>;
        final url = json['data'] as String?;
        return (
          success: true,
          avatarUrl: url,
          message: 'Tải ảnh đại diện thành công.',
        );
      } else {
        String msg = 'Tải ảnh đại diện thất bại.';
        try {
          final json = jsonDecode(responseBody) as Map<String, dynamic>;
          if (json['message'] != null) msg = json['message'].toString();
        } catch (_) {}
        return (success: false, avatarUrl: null, message: msg);
      }
    } catch (e) {
      return (
        success: false,
        avatarUrl: null,
        message: 'Lỗi kết nối khi tải ảnh đại diện: $e',
      );
    }
  }

  /// Cập nhật thông tin cá nhân hồ sơ
  Future<({bool success, String message})> updatePersonalInfo({
    required String firstName,
    required String lastName,
    String? phoneNumber,
    String? avatarUrl,
    String? dateOfBirth, // format: YYYY-MM-DD
    String? address,
    String? city,
    String? district,
    String? ward,
    int? gender,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phoneNumber': phoneNumber.trim(),
        if (avatarUrl != null && avatarUrl.trim().isNotEmpty)
          'avatarUrl': avatarUrl.trim(),
        if (dateOfBirth != null && dateOfBirth.trim().isNotEmpty)
          'dateOfBirth': dateOfBirth.trim(),
        if (gender != null) 'gender': gender,
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (district != null && district.trim().isNotEmpty)
          'district': district.trim(),
        if (ward != null && ward.trim().isNotEmpty) 'ward': ward.trim(),
      };

      final response = await _client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/Profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final isSuccess = response.statusCode == 200 && json['success'] == true;
      final msg =
          json['message'] as String? ??
          (isSuccess ? 'Cập nhật thành công.' : 'Cập nhật thất bại.');

      if (isSuccess) {
        // Cập nhật lại fullName lưu trong SharedPreferences nếu có
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', '$lastName $firstName'.trim());
      }

      return (success: isSuccess, message: msg);
    } catch (_) {
      return (
        success: false,
        message:
            'Không thể kết nối đến máy chủ CareNest. Vui lòng thử lại sau.',
      );
    }
  }

  /// Cập nhật thông tin gia đình (mô tả, số người cần chăm sóc)
  /// Endpoint: PUT /api/onboarding/family/profile
  Future<({bool success, String message})> updateFamilyProfile({
    required String familyDescription,
    required int numberOfElders,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{
        'familyDescription': familyDescription.trim(),
        'numberOfElders': numberOfElders,
      };

      final response = await _client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/family/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final isSuccess = response.statusCode == 200 && json['success'] == true;
      final msg =
          json['message'] as String? ??
          (isSuccess
              ? 'Cập nhật hồ sơ gia đình thành công.'
              : 'Cập nhật thất bại.');

      return (success: isSuccess, message: msg);
    } catch (_) {
      return (
        success: false,
        message:
            'Không thể kết nối đến máy chủ CareNest. Vui lòng thử lại sau.',
      );
    }
  }

  /// Cập nhật hồ sơ kinh nghiệm và kỳ vọng công việc của Hộ lý
  /// Endpoint: PUT /api/onboarding/caregiver/profile
  Future<({bool success, String message})> updateCaregiverProfile({
    String? bio,
    int? yearsOfExperience,
    int? educationLevel,
    double? expectedRateMin,
    double? expectedRateMax,
    int? maxTravelDistance,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{
        if (bio != null && bio.trim().isNotEmpty) 'bio': bio.trim(),
        if (yearsOfExperience != null) 'yearsOfExperience': yearsOfExperience,
        if (educationLevel != null) 'educationLevel': educationLevel,
        if (expectedRateMin != null) 'expectedRateMin': expectedRateMin,
        if (expectedRateMax != null) 'expectedRateMax': expectedRateMax,
        if (maxTravelDistance != null) 'maxTravelDistance': maxTravelDistance,
      };

      final response = await _client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/caregiver/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic>? json;
      try {
        json = jsonDecode(response.body) as Map<String, dynamic>?;
      } catch (_) {}

      final isSuccess = response.statusCode == 200 && json?['success'] == true;
      final msg =
          json?['message'] as String? ??
          (isSuccess
              ? 'Cập nhật hồ sơ kinh nghiệm thành công.'
              : (response.statusCode == 401
                    ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
                    : (response.statusCode == 403
                          ? 'Bạn không có quyền thực hiện chức năng này.'
                          : 'Lỗi máy chủ (${response.statusCode}): ${response.body}')));

      return (success: isSuccess, message: msg);
    } catch (e) {
      return (success: false, message: _formatNetworkErrorMessage(e));
    }
  }

  /// Lấy danh sách kỹ năng hoạt động từ Backend / Database
  /// Endpoint: GET /api/onboarding/skills
  Future<List<Map<String, dynamic>>> getSkills() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/skills'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is List) {
          final list = json['data'] as List;
          return list.map((e) => e as Map<String, dynamic>).toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Cập nhật kỹ năng của Hộ lý
  /// Endpoint: PUT /api/onboarding/caregiver/skills
  Future<({bool success, String message})> updateCaregiverSkills({
    required List<Map<String, dynamic>> skills,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{'skills': skills};

      final response = await _client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/caregiver/skills'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic>? json;
      try {
        json = jsonDecode(response.body) as Map<String, dynamic>?;
      } catch (_) {}

      final isSuccess = response.statusCode == 200 && json?['success'] == true;
      final msg =
          json?['message'] as String? ??
          (isSuccess
              ? 'Cập nhật kỹ năng thành công.'
              : (response.statusCode == 401
                    ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
                    : (response.statusCode == 403
                          ? 'Bạn không có quyền thực hiện chức năng này.'
                          : 'Lỗi máy chủ (${response.statusCode}): ${response.body}')));

      return (success: isSuccess, message: msg);
    } catch (e) {
      return (success: false, message: _formatNetworkErrorMessage(e));
    }
  }

  /// Cập nhật lịch làm việc của Hộ lý
  /// Endpoint: PUT /api/onboarding/caregiver/availability
  Future<({bool success, String message})> updateCaregiverAvailability({
    required List<Map<String, dynamic>> availability,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{'availability': availability};

      final response = await _client
          .put(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/caregiver/availability'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      Map<String, dynamic>? json;
      try {
        json = jsonDecode(response.body) as Map<String, dynamic>?;
      } catch (_) {}

      final isSuccess = response.statusCode == 200 && json?['success'] == true;
      final msg =
          json?['message'] as String? ??
          (isSuccess
              ? 'Cập nhật lịch làm việc thành công.'
              : (response.statusCode == 401
                    ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
                    : (response.statusCode == 403
                          ? 'Bạn không có quyền thực hiện chức năng này.'
                          : 'Lỗi máy chủ (${response.statusCode}): ${response.body}')));

      return (success: isSuccess, message: msg);
    } catch (e) {
      return (success: false, message: _formatNetworkErrorMessage(e));
    }
  }

  /// Tạo thông tin người già cần chăm sóc
  /// Endpoint: POST /api/onboarding/family/elder
  Future<({bool success, String message})> createElder({
    required int elderCareLevel,
    String? characteristic,
    String? specialNeeds,
    String? notes,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) {
        return (
          success: false,
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }

      final body = <String, dynamic>{
        'elderCareLevel': elderCareLevel,
        if (characteristic != null && characteristic.trim().isNotEmpty)
          'characteristic': characteristic.trim(),
        if (specialNeeds != null && specialNeeds.trim().isNotEmpty)
          'specialNeeds': specialNeeds.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      };

      final response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/onboarding/family/elder'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final isSuccess =
          (response.statusCode == 200 || response.statusCode == 201) &&
          json['success'] == true;
      final msg =
          json['message'] as String? ??
          (isSuccess
              ? 'Thêm hồ sơ người cao tuổi thành công.'
              : 'Thêm hồ sơ thất bại.');

      return (success: isSuccess, message: msg);
    } catch (_) {
      return (
        success: false,
        message:
            'Không thể kết nối đến máy chủ CareNest. Vui lòng thử lại sau.',
      );
    }
  }

  /// Lấy danh sách người cao tuổi trong gia đình
  /// Endpoint: GET /api/Profile/elderly
  Future<List<Map<String, dynamic>>> getElders() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/Profile/elderly'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is List) {
          return (json['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Lấy danh sách cây địa chỉ hành chính (Tỉnh/Thành -> Quận/Huyện -> Phường/Xã)
  /// Endpoint: GET /api/address/location-tree
  Future<List<Map<String, dynamic>>> getLocationTree() async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/address/location-tree'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is List) {
          return (json['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Lấy danh sách các gói dịch vụ (Bảng gói)
  /// BE SubscriptionController routes: [HttpGet("plans")] at root
  Future<List<Map<String, dynamic>>> getSubscriptionPlans() async {
    try {
      // First try root endpoint /plans as configured in SubscriptionController
      var response = await _client
          .get(
            Uri.parse('${ApiConfig.hostUrl}/plans'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        response = await _client
            .get(
              Uri.parse('${ApiConfig.baseUrl}/subscriptions/plans'),
              headers: {'Content-Type': 'application/json'},
            )
            .timeout(const Duration(seconds: 15));
      }

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is List) {
          return (json['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Lấy thông tin gói hiện tại của người dùng
  /// BE SubscriptionController routes: [HttpGet("me")]
  Future<Map<String, dynamic>?> getCurrentSubscription() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return null;

      var response = await _client
          .get(
            Uri.parse('${ApiConfig.hostUrl}/me'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        response = await _client
            .get(
              Uri.parse('${ApiConfig.baseUrl}/subscriptions/me'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 15));
      }

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          return json['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Lấy lịch sử giao dịch thanh toán gói
  /// BE SubscriptionController routes: [HttpGet("transactions")]
  Future<List<Map<String, dynamic>>> getSubscriptionTransactions() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      var response = await _client
          .get(
            Uri.parse('${ApiConfig.hostUrl}/transactions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        response = await _client
            .get(
              Uri.parse('${ApiConfig.baseUrl}/subscriptions/transactions'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 15));
      }

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is List) {
          return (json['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
        }
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Lấy danh sách hộ lý yêu thích của gia đình
  /// Endpoint: GET /api/caregivers/favorites/me?page=1&pageSize=50
  Future<({List<Map<String, dynamic>> items, int totalCount})>
  getFavoriteCaregivers({int page = 1, int pageSize = 50}) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty)
        return (items: <Map<String, dynamic>>[], totalCount: 0);

      final response = await _client
          .get(
            Uri.parse(
              '${ApiConfig.baseUrl}/caregivers/favorites/me?page=$page&pageSize=$pageSize',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          final data = json['data'] as Map<String, dynamic>;
          final itemsList =
              (data['items'] as List?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              <Map<String, dynamic>>[];
          final total = (data['totalCount'] is num)
              ? (data['totalCount'] as num).toInt()
              : itemsList.length;
          return (items: itemsList, totalCount: total);
        }
      }
      return (items: <Map<String, dynamic>>[], totalCount: 0);
    } catch (_) {
      return (items: <Map<String, dynamic>>[], totalCount: 0);
    }
  }

  /// Bật/tắt yêu thích hộ lý
  /// Endpoint: POST /api/caregivers/{caregiverProfileId}/favorite/toggle
  Future<bool> toggleFavoriteCaregiver(String caregiverProfileId) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final response = await _client
          .post(
            Uri.parse(
              '${ApiConfig.baseUrl}/caregivers/$caregiverProfileId/favorite/toggle',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['success'] == true && json['data'] is Map<String, dynamic>) {
          return json['data']['isFavorite'] == true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
