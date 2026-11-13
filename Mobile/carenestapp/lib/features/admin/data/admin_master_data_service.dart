import '../../../core/network/api_client.dart';
import '../models/admin_master_data_models.dart';

class AdminMasterDataService {
  static const _basePath = '/admin/master-data';

  Future<AdminMasterDataPage<AdminSkill>> getSkills({
    String? search,
    bool? isActive,
    int page = 1,
    int pageSize = 20,
  }) => _getPage(
    'skills',
    search: search,
    isActive: isActive,
    page: page,
    pageSize: pageSize,
    fromJson: AdminSkill.fromJson,
  );

  Future<AdminMasterDataPage<AdminContractTemplate>> getContractTemplates({
    String? search,
    bool? isActive,
    int page = 1,
    int pageSize = 20,
  }) => _getPage(
    'contract-templates',
    search: search,
    isActive: isActive,
    page: page,
    pageSize: pageSize,
    fromJson: AdminContractTemplate.fromJson,
  );

  Future<AdminSkill> createSkill(Map<String, dynamic> request) =>
      _item('POST', 'skills', request, AdminSkill.fromJson);

  Future<AdminSkill> updateSkill(String id, Map<String, dynamic> request) =>
      _item('PUT', 'skills/$id', request, AdminSkill.fromJson);

  Future<AdminSkill> updateSkillStatus(
    String id,
    bool isActive,
    String reason,
  ) => _item('PATCH', 'skills/$id/status', {
    'isActive': isActive,
    'reason': reason,
  }, AdminSkill.fromJson);

  Future<AdminContractTemplate> createContractTemplate(
    Map<String, dynamic> request,
  ) => _item(
    'POST',
    'contract-templates',
    request,
    AdminContractTemplate.fromJson,
  );

  Future<AdminContractTemplate> updateContractTemplate(
    String id,
    Map<String, dynamic> request,
  ) => _item(
    'PUT',
    'contract-templates/$id',
    request,
    AdminContractTemplate.fromJson,
  );

  Future<AdminContractTemplate> updateContractTemplateStatus(
    String id,
    bool isActive,
    String reason,
  ) => _item('PATCH', 'contract-templates/$id/status', {
    'isActive': isActive,
    'reason': reason,
  }, AdminContractTemplate.fromJson);

  Future<AdminMasterDataPage<T>> _getPage<T>(
    String resource, {
    required T Function(Map<String, dynamic>) fromJson,
    String? search,
    bool? isActive,
    required int page,
    required int pageSize,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isActive != null) 'isActive': '$isActive',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '$_basePath/$resource?${Uri(queryParameters: query).query}',
    );
    if (data is! Map) {
      throw const ApiException('Dữ liệu nền không đúng định dạng.');
    }
    return parseMasterDataPage(Map<String, dynamic>.from(data), fromJson);
  }

  Future<T> _item<T>(
    String method,
    String resource,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final data = await ApiClient.shared.request(
      method,
      '$_basePath/$resource',
      body: body,
    );
    if (data is! Map) {
      throw const ApiException('Phản hồi dữ liệu nền không đúng định dạng.');
    }
    return fromJson(Map<String, dynamic>.from(data));
  }
}
