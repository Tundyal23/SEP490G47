import 'package:carenestapp/features/admin/models/admin_master_data_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses skills page with usage counts', () {
    final page = parseMasterDataPage({
      'total': 21,
      'page': 1,
      'pageSize': 20,
      'items': [
        {
          'id': 'skill-1',
          'name': 'Sơ cấp cứu cơ bản',
          'category': 'Y tế',
          'description': 'Hỗ trợ các tình huống khẩn cấp.',
          'sortOrder': 2,
          'isActive': true,
          'careRequirementCount': 4,
          'caregiverSkillCount': 6,
          'createdAt': '2026-11-07T09:00:00Z',
        },
      ],
    }, AdminSkill.fromJson);

    expect(page.totalPages, 2);
    expect(page.items.single.usageCount, 10);
    expect(page.items.single.isActive, isTrue);
  });

  test('parses contract template page with contract usage', () {
    final page = parseMasterDataPage({
      'total': 1,
      'page': 1,
      'pageSize': 20,
      'items': [
        {
          'id': 'template-1',
          'name': 'Chăm sóc tại nhà',
          'version': '1.0',
          'content': 'Nội dung mẫu hợp đồng',
          'isActive': false,
          'bookingRecordCount': 2,
          'contractCount': 3,
          'createdAt': '2026-11-07T09:00:00Z',
        },
      ],
    }, AdminContractTemplate.fromJson);

    expect(page.items.single.usageCount, 5);
    expect(page.items.single.isActive, isFalse);
  });
}
