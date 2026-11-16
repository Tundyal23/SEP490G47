import '../../../core/network/api_client.dart';
import '../models/finance_plan_models.dart';

class FinancePlanService {
  static const _base = '/finance/subscription-plans';

  Future<FinancePlanPage> getPlans({
    String? search,
    String? targetRole,
    bool? isActive,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      if (targetRole?.isNotEmpty == true) 'targetRole': targetRole!,
      if (isActive != null) 'isActive': '$isActive',
    };
    final data = await ApiClient.shared.request(
      'GET',
      '$_base?${Uri(queryParameters: query).query}',
    );
    return FinancePlanPage.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<FinancePlan> getDetail(String id) async => FinancePlan.fromJson(
    Map<String, dynamic>.from(
      await ApiClient.shared.request('GET', '$_base/$id') as Map,
    ),
  );

  Future<FinancePlan> create(Map<String, dynamic> request) async =>
      FinancePlan.fromJson(
        Map<String, dynamic>.from(
          await ApiClient.shared.request('POST', _base, body: request) as Map,
        ),
      );

  Future<FinancePlan> update(String id, Map<String, dynamic> request) async =>
      FinancePlan.fromJson(
        Map<String, dynamic>.from(
          await ApiClient.shared.request('PUT', '$_base/$id', body: request)
              as Map,
        ),
      );

  Future<FinancePlan> setActive(String id, bool value) async =>
      FinancePlan.fromJson(
        Map<String, dynamic>.from(
          await ApiClient.shared.request(
            'PATCH',
            '$_base/$id/status',
            body: {'isActive': value},
          ) as Map,
        ),
      );

  Future<void> updateOrder(List<FinancePlan> plans) async {
    await ApiClient.shared.request(
      'PATCH',
      '$_base/display-order',
      body: {
        'items': plans
            .map((plan) => {'id': plan.id, 'sortOrder': plan.sortOrder})
            .toList(),
      },
    );
  }
}
