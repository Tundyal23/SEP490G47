import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/presentation/caregiver_experience_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/caregiver_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/caregiver_schedule_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/caregiver_skills_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/choose_role_screen.dart';
import 'package:carenestapp/features/auth/presentation/family_elders_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/family_register_screen.dart';
import 'package:carenestapp/features/auth/presentation/verification_pending_screen.dart';
import 'package:carenestapp/features/home/data/profile_service.dart';
import 'package:carenestapp/features/home/presentation/home_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/favorite_caregivers_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/my_packages_screen.dart';
import 'package:carenestapp/features/home/presentation/screen/profile_screen.dart';
import 'package:carenestapp/main.dart';

class _MockProfileService extends ProfileService {
  @override
  Future<Map<String, dynamic>?> getProfile() async => {
        'firstName': 'Trang',
        'lastName': 'Lưu',
        'email': 'uyenltths170141@fpt.edu.vn',
        'phoneNumber': '0666666666',
        'city': 'Thành phố Hà Nội',
        'district': 'Xã Hát Môn',
        'address': 'Chưa cập nhật',
        'familyDescription': 'Gia đình cần tìm người hỗ trợ chăm sóc tận tâm.',
        'numberOfElders': 1,
      };

  @override
  Future<List<Map<String, dynamic>>> getElders() async => [
        {
          'id': '11111111-1111-1111-1111-111111111111',
          'elderCareLevel': 1,
          'characteristic': 'Hiền lành, dễ ngủ',
          'specialNeeds': 'Tiểu đường, ăn nhạt',
          'notes': 'Cần uống thuốc đúng giờ',
        }
      ];

  @override
  Future<List<Map<String, dynamic>>> getLocationTree() async => [];

  @override
  Future<List<Map<String, dynamic>>> getSkills() async => [
        {
          'skillId': '30000000-0000-0000-0000-000000000001',
          'skillName': 'Chăm sóc người cao tuổi',
          'category': 'ElderCare',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> getSubscriptionPlans() async => [
        {
          'id': '85000000-0000-0000-0000-000000000001',
          'code': 'BASIC',
          'name': 'Basic',
          'description': 'Gói cơ bản cho gia đình.',
          'price': 0,
          'durationDays': 30,
          'features': ['Tối đa 1 tin đang hiển thị cùng lúc', 'Mỗi tin hiển thị tối đa 7 ngày'],
        },
        {
          'id': '85000000-0000-0000-0000-000000000002',
          'code': 'PREMIUM',
          'name': 'Premium',
          'description': 'Gói nâng cao có gợi ý hộ lý phù hợp.',
          'price': 199000,
          'durationDays': 30,
          'features': ['Tối đa 5 tin đang hiển thị cùng lúc', 'Kèm huy hiệu nổi bật bài đăng'],
        }
      ];

  @override
  Future<Map<String, dynamic>?> getCurrentSubscription() async => null;

  @override
  Future<List<Map<String, dynamic>>> getSubscriptionTransactions() async => [];

  @override
  Future<({List<Map<String, dynamic>> items, int totalCount})> getFavoriteCaregivers({
    int page = 1,
    int pageSize = 50,
  }) async =>
      (
        items: [
          {
            'id': '99000000-0000-0000-0000-000000000001',
            'fullName': 'Phạm Thị Mai',
            'bio': 'Chăm sóc người già tận tâm, chu đáo.',
            'city': 'TP HCM',
            'district': 'Thủ Đức',
            'yearsOfExperience': 3,
            'averageRating': 4.8,
            'verificationStatus': 2,
            'expectedSalaryMin': 70000,
            'expectedSalaryMax': 90000,
          }
        ],
        totalCount: 1,
      );

  @override
  Future<bool> toggleFavoriteCaregiver(String caregiverProfileId) async => true;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('CareNest login screen renders', (tester) async {
    await tester.pumpWidget(const CareNestApp());
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.text('CareNest'), findsWidgets);
    expect(find.text('Đăng ký ngay'), findsOneWidget);
  });

  testWidgets('OTP verification renders six input fields', (tester) async {
    await tester.pumpWidget(
      const CareNestAppForTest(
        child: VerificationPendingScreen(
          email: 'family@carenest.vn',
          message: 'Vui lòng xác thực email.',
        ),
      ),
    );

    expect(find.text('Xác thực email'), findsOneWidget);
    expect(find.text('family@carenest.vn'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(6));
    expect(find.text('Xác nhận mã OTP'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ChooseRoleScreen renders Family and Caregiver options', (tester) async {
    await tester.pumpWidget(
      const CareNestAppForTest(
        child: ChooseRoleScreen(
          fullName: 'Nguyễn Văn A',
          email: 'user@example.com',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('VAI TRÒ SỬ DỤNG'), findsOneWidget);
    expect(find.text('Chọn đúng vai trò ngay từ đầu'), findsOneWidget);
    expect(find.text('Gia đình'), findsOneWidget);
    expect(find.text('Hộ lý'), findsOneWidget);
    expect(find.text('Tiếp Tục'), findsOneWidget);

    // Chạm chọn Hộ lý
    await tester.tap(find.text('Hộ lý'));
    await tester.pumpAndSettle();

    // Vẫn hiển thị nút Tiếp Tục
    expect(find.text('Tiếp Tục'), findsOneWidget);
  });

  testWidgets('HomeScreen renders Family menu items when role is Family', (tester) async {
    await tester.pumpWidget(
      const CareNestAppForTest(
        child: HomeScreen(
          fullName: 'Lưu Uyên',
          email: 'family@carenest.vn',
          role: 'Family',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mở menu tài khoản
    await tester.tap(find.byIcon(Icons.account_circle));
    await tester.pumpAndSettle();

    expect(find.text('Lịch sử bài đăng'), findsOneWidget);
    expect(find.text('Lịch sử thuê hộ lý'), findsOneWidget);
    expect(find.text('Quản lí hợp đồng'), findsOneWidget);
    expect(find.text('Đánh giá của tôi'), findsOneWidget);
    expect(find.text('Hộ lý yêu thích'), findsOneWidget);
    expect(find.text('Lịch sử yêu cầu liên hệ'), findsOneWidget);
  });

  testWidgets('HomeScreen renders Caregiver menu items when role is Caregiver', (tester) async {
    await tester.pumpWidget(
      const CareNestAppForTest(
        child: HomeScreen(
          fullName: 'Mai Hộ Lý',
          email: 'caregiver@carenest.vn',
          role: 'Caregiver',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mở menu tài khoản
    await tester.tap(find.byIcon(Icons.account_circle));
    await tester.pumpAndSettle();

    expect(find.text('Lịch sử được thuê'), findsOneWidget);
    expect(find.text('Quản lí hợp đồng'), findsOneWidget);
    expect(find.text('Bài đăng đã lưu'), findsOneWidget);
    expect(find.text('Lịch sử ứng tuyển'), findsOneWidget);
    expect(find.text('Yêu cầu liên hệ đã nhận'), findsOneWidget);
    expect(find.text('Yêu cầu xác minh'), findsOneWidget);
  });

  testWidgets('FamilyRegisterScreen renders all fields and buttons', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: FamilyRegisterScreen(
          fullName: 'Lưu Uyên',
          email: 'uyen@fpt.edu.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ĐĂNG KÝ GIA ĐÌNH'), findsOneWidget);
    expect(find.text('Thông tin cơ bản'), findsOneWidget);
    expect(find.text('Thông Tin Cá Nhân'), findsOneWidget);
    expect(find.text('Lưu Uyên'), findsOneWidget);
    expect(find.text('Nhập đúng 10 số.'), findsOneWidget);
    expect(find.text('Chọn ảnh'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);
    expect(find.text('Tiếp tục'), findsOneWidget);
  });

  testWidgets('FamilyEldersRegisterScreen renders elder fields and dynamic count', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: FamilyEldersRegisterScreen(
          fullName: 'Lưu Uyên',
          email: 'uyen@fpt.edu.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ĐĂNG KÝ GIA ĐÌNH'), findsOneWidget);
    expect(find.text('Thông tin gia đình và người già cần chăm sóc'), findsOneWidget);
    expect(find.text('Số lượng người già cần chăm sóc'), findsOneWidget);
    expect(find.text('Thông tin từng người già'), findsOneWidget);
    expect(find.text('Người già thứ 1'), findsOneWidget);
    expect(find.text('Mức chăm sóc'), findsOneWidget);
    expect(find.text('Đặc điểm'), findsOneWidget);
    expect(find.text('Nhu cầu đặc biệt'), findsOneWidget);
    expect(find.text('Ghi chú'), findsOneWidget);
    expect(find.text('Quay lại'), findsOneWidget);
    expect(find.text('Hoàn thành'), findsOneWidget);
  });

  testWidgets('ProfileScreen renders user profile and information', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: ProfileScreen(
          fullName: 'Lưu Trang',
          email: 'uyenltths170141@fpt.edu.vn',
          role: 'Family',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ của tôi'), findsOneWidget);
    expect(find.text('Lưu Trang'), findsOneWidget);
    expect(find.text('GIA ĐÌNH'), findsOneWidget);
    expect(find.text('Chỉnh sửa hồ sơ'), findsOneWidget);
    expect(find.text('Mô tả gia đình'), findsOneWidget);
    expect(find.text('Khu vực hoạt động'), findsWidgets);
    expect(find.text('Thông tin liên hệ'), findsOneWidget);
    expect(find.text('EMAIL'), findsOneWidget);
    expect(find.text('ĐIỆN THOẠI'), findsOneWidget);
    expect(find.text('ĐỊA CHỈ'), findsOneWidget);
    expect(find.text('KHU VỰC'), findsOneWidget);
    expect(find.text('Người già cần chăm sóc'), findsOneWidget);
  });

  testWidgets('ProfileScreen renders caregiver job details, skills, and schedule when role is Caregiver', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: ProfileScreen(
          fullName: 'Nguyễn Hiếu',
          email: 'hieu@carenest.vn',
          role: 'Caregiver',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ Hộ lý'), findsOneWidget);
    expect(find.text('HỘ LÝ'), findsOneWidget);
    expect(find.text('Chỉnh sửa hồ sơ'), findsOneWidget);
    expect(find.text('Giới thiệu bản thân'), findsOneWidget);
    expect(find.text('Kỳ vọng công việc & Nghề nghiệp'), findsOneWidget);
    expect(find.text('KINH NGHIỆM'), findsOneWidget);
    expect(find.text('TRÌNH ĐỘ HỌC VẤN'), findsOneWidget);
    expect(find.text('MỨC LƯƠNG MONG MUỐN'), findsOneWidget);
    expect(find.text('KHOẢNG CÁCH DI CHUYỂN TỐI ĐA'), findsOneWidget);
    expect(find.text('Kỹ năng chăm sóc'), findsOneWidget);
    expect(find.text('Lịch làm việc trong tuần'), findsOneWidget);
  });

  testWidgets('MyPackagesScreen renders package details and transactions', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: MyPackagesScreen(
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gói của tôi'), findsOneWidget);
    expect(find.text('Các gói dành cho gia đình'), findsOneWidget);
    expect(find.text('GÓI CỦA BẠN'), findsOneWidget);
    expect(find.text('Gói miễn phí'), findsOneWidget);
    expect(find.text('BẢNG GÓI'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.text('Gói hiện tại của bạn'), findsOneWidget);
    expect(find.text('Lịch sử thanh toán'), findsOneWidget);
    expect(find.text('Chưa có giao dịch thanh toán gói.'), findsOneWidget);
  });

  testWidgets('FavoriteCaregiversScreen renders header, count, and caregiver card', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: FavoriteCaregiversScreen(
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hộ lý yêu thích'), findsOneWidget);
    expect(find.text('KHU VỰC GIA ĐÌNH'), findsOneWidget);
    expect(find.text('Danh sách hộ lý yêu thích'), findsOneWidget);
    expect(find.text('TỔNG HỘ LÝ YÊU THÍCH'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Phạm Thị Mai'), findsOneWidget);
    expect(find.text('Chăm sóc người già tận tâm, chu đáo.'), findsOneWidget);
    expect(find.text('Thủ Đức, TP HCM'), findsOneWidget);
    expect(find.text('3 năm KN'), findsOneWidget);
    expect(find.text('4.8 ⭐'), findsOneWidget);
    expect(find.text('Đã xác minh'), findsOneWidget);
  });

  testWidgets('CaregiverRegisterScreen renders all fields, gender dropdown, and action buttons', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: CaregiverRegisterScreen(
          fullName: 'Nguyễn Hiếu',
          email: 'hieu@carenest.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KHỞI TẠO HỒ SƠ HỘ LÝ'), findsOneWidget);
    expect(find.text('Hoàn thiện hồ sơ cơ bản'), findsOneWidget);
    expect(find.text('Thông tin cá nhân'), findsOneWidget);
    expect(find.text('Nguyễn Hiếu'), findsOneWidget);
    expect(find.text('Số điện thoại'), findsOneWidget);
    expect(find.text('Ngày sinh *'), findsOneWidget);
    expect(find.text('Giới tính *'), findsOneWidget);
    expect(find.text('Địa chỉ chi tiết (có thể nhập hoặc không)'), findsOneWidget);
    expect(find.text('Tỉnh / Thành phố *'), findsOneWidget);
    expect(find.text('Quận / Huyện / Phường *'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);
    expect(find.text('Tiếp tục'), findsOneWidget);
  });

  testWidgets('CaregiverExperienceRegisterScreen renders step 2 fields, steppers, dropdown, and buttons', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: CaregiverExperienceRegisterScreen(
          fullName: 'Nguyễn Hiếu',
          email: 'hieu@carenest.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HỒ SƠ HỘ LÝ'), findsOneWidget);
    expect(find.text('Bước 2: Kinh nghiệm và kỳ vọng công việc'), findsOneWidget);
    expect(find.text('Giới thiệu bản thân'), findsOneWidget);
    expect(find.text('Số năm kinh nghiệm'), findsOneWidget);
    expect(find.text('Trình độ học vấn'), findsOneWidget);
    expect(find.text('Lương từ'), findsOneWidget);
    expect(find.text('Đến'), findsOneWidget);
    expect(find.text('Lương hợp lệ từ 8.000.000 đến 50.000.000 VND.'), findsOneWidget);
    expect(find.text('Khoảng cách di chuyển tối đa (km)'), findsOneWidget);
    expect(find.text('Quay lại'), findsOneWidget);
    expect(find.text('Tiếp tục'), findsOneWidget);
  });

  testWidgets('CaregiverSkillsRegisterScreen renders header, skills list, and buttons', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: CaregiverSkillsRegisterScreen(
          fullName: 'Nguyễn Hiếu',
          email: 'hieu@carenest.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tạo hồ sơ của bạn'), findsOneWidget);
    expect(find.text('Bạn có những kỹ năng gì?'), findsOneWidget);
    expect(find.text('Chọn kỹ năng chính của bạn.'), findsOneWidget);
    expect(find.text('Kỹ năng'), findsOneWidget);
    expect(find.text('Chăm sóc người cao tuổi'), findsOneWidget);
    expect(find.text('Quay lại'), findsOneWidget);
    expect(find.text('Tiếp theo'), findsOneWidget);
  });

  testWidgets('CaregiverScheduleRegisterScreen renders schedule table, quick template, and action buttons', (tester) async {
    await tester.pumpWidget(
      CareNestAppForTest(
        child: CaregiverScheduleRegisterScreen(
          fullName: 'Nguyễn Hiếu',
          email: 'hieu@carenest.vn',
          profileService: _MockProfileService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ĐĂNG KÝ HỘ LÝ'), findsOneWidget);
    expect(find.text('Chọn lịch làm việc'), findsOneWidget);
    expect(find.text('Giao diện đồng bộ với lịch trên danh sách bài đăng.'), findsOneWidget);
    expect(find.text('Lịch tuần'), findsOneWidget);
    expect(find.text('Mẫu lịch nhanh'), findsOneWidget);
    expect(find.text('Thứ 2'), findsOneWidget);
    expect(find.text('Chủ nhật'), findsOneWidget);
    expect(find.text('Buổi sáng'), findsOneWidget);
    expect(find.text('Ban đêm'), findsOneWidget);
    expect(find.text('Quay lại'), findsOneWidget);
    expect(find.text('Hoàn tất'), findsOneWidget);
  });
}

class CareNestAppForTest extends StatelessWidget {
  const CareNestAppForTest({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(theme: AppTheme.light, home: child);
  }
}

