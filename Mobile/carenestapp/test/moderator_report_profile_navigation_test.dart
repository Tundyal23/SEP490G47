import 'package:carenestapp/features/home/presentation/screen/profile_screen.dart';
import 'package:carenestapp/features/jobs/presentation/jobs_page.dart';
import 'package:carenestapp/features/moderator/data/moderator_care_request_service.dart';
import 'package:carenestapp/features/moderator/data/moderator_report_service.dart';
import 'package:carenestapp/features/moderator/models/moderator_care_request_models.dart';
import 'package:carenestapp/features/moderator/models/moderator_report_models.dart';
import 'package:carenestapp/features/moderator/presentation/report_management_page.dart';
import 'package:carenestapp/shared/widgets/carenest_account_trigger.dart';
import 'package:carenestapp/shared/widgets/site_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ReportService extends ModeratorReportService {
  _ReportService({this.entityType = 'Profile'});

  final String entityType;
  String? requestedUserId;
  String? lockedUserId;
  String? lockReason;

  @override
  Future<ModeratorReportPageResult> getReports({
    int? status,
    String? entityType,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async => ModeratorReportPageResult.fromJson({
    'items': [
      {
        'id': 'report-1',
        'reporterName': 'Người gửi',
        'reporterEmail': 'reporter@example.com',
        'reportedEntityType': entityType,
        'reason': 'Thông tin hồ sơ sai',
        'status': 1,
        'severity': 0,
        'createdAt': '2026-11-17T10:00:00Z',
        'isDeleted': false,
      },
    ],
    'totalCount': 1,
    'page': 1,
    'pageSize': 10,
  });

  @override
  Future<ModeratorReportDetail> getDetail(String id) async =>
      ModeratorReportDetail.fromJson({
        'id': id,
        'reporterName': 'Người gửi',
        'reporterEmail': 'reporter@example.com',
        'reportedEntityId': entityType == 'Profile'
            ? 'target-family-id'
            : 'care-request-1',
        'reportedEntityType': entityType,
        'offenderName': 'Gia đình mẫu',
        'offenderStatus': 1,
        'careRequestTitle': 'Chăm sóc buổi sáng',
        'reason': 'Thông tin hồ sơ sai',
        'status': 1,
        'severity': 0,
        'createdAt': '2026-11-17T10:00:00Z',
        'isDeleted': false,
        'evidenceMedia': [],
      });

  @override
  Future<Map<String, dynamic>> getReportedProfile(String userId) async {
    requestedUserId = userId;
    return {
      'userId': userId,
      'firstName': 'Mẫu',
      'lastName': 'Gia đình',
      'email': 'family@example.com',
      'roles': ['Family'],
    };
  }

  @override
  Future<void> lockReportedAccount({
    required String userId,
    required String reason,
  }) async {
    lockedUserId = userId;
    lockReason = reason;
  }
}

class _CareRequestService extends ModeratorCareRequestService {
  String? restrictedId;
  int? action;
  String? reason;

  @override
  Future<ModeratorCareRequest> getDetail(String id) async =>
      ModeratorCareRequest.fromJson({
        'id': id,
        'title': 'Chăm sóc buổi sáng',
        'description': 'Cần người hỗ trợ chăm sóc tại nhà.',
        'familyName': 'Gia đình mẫu',
        'familyEmail': 'family@example.com',
        'careType': 1,
        'rateType': 1,
        'rateMin': 200000,
        'rateMax': 300000,
        'rateNegotiable': false,
        'status': 1,
        'moderationStatus': 2,
        'isDeleted': false,
        'createdAt': '2026-11-17T10:00:00Z',
        'applicationCount': 0,
        'requirements': [],
        'scheduleSlots': [
          {'dayOfWeek': 1, 'timeSlot': 0, 'isRequired': true},
        ],
      });

  @override
  Future<void> restrictReported({
    required String id,
    required int action,
    required String reason,
  }) async {
    restrictedId = id;
    this.action = action;
    this.reason = reason;
  }
}

void main() {
  testWidgets('moderator opens the reported user profile and returns', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = _ReportService();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReportManagementPage(service: service),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thông tin hồ sơ sai'));
    await tester.pumpAndSettle();

    expect(find.text('Xem hồ sơ bị báo cáo'), findsOneWidget);
    await tester.ensureVisible(find.text('Xem hồ sơ bị báo cáo'));
    await tester.tap(find.text('Xem hồ sơ bị báo cáo'));
    await tester.pumpAndSettle();

    expect(service.requestedUserId, 'target-family-id');
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Hồ sơ bị báo cáo'), findsOneWidget);
    expect(find.byType(CareNestSiteHeader), findsNothing);
    expect(find.byType(CareNestSiteFooter), findsNothing);
    expect(find.byType(CareNestSessionAccountTrigger), findsNothing);
    expect(find.text('Gia đình Mẫu'), findsWidgets);
    await tester.tap(find.text('Khóa tài khoản'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextFormField)),
      'Hồ sơ chứa thông tin vi phạm tiêu chuẩn',
    );
    await tester.tap(find.text('Xác nhận khóa'));
    await tester.pumpAndSettle();
    expect(service.lockedUserId, 'target-family-id');
    expect(service.lockReason, 'Hồ sơ chứa thông tin vi phạm tiêu chuẩn');
    expect(find.byType(ProfileScreen), findsNothing);
    expect(find.text('Chi tiết khiếu nại'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('moderator previews the reported post and hides it with reason', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final careRequests = _CareRequestService();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReportManagementPage(
              service: _ReportService(entityType: 'CareRequest'),
              careRequestService: careRequests,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thông tin hồ sơ sai'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Xem chi tiết bài đăng bị báo cáo'));
    await tester.tap(find.text('Xem chi tiết bài đăng bị báo cáo'));
    await tester.pumpAndSettle();

    expect(find.byType(CareRequestDetailSheet), findsOneWidget);
    expect(find.text('Ẩn bài đăng'), findsOneWidget);
    expect(find.text('Khóa bài đăng'), findsOneWidget);
    await tester.tap(find.text('Ẩn bài đăng'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextFormField)),
      'Nội dung bài đăng không chính xác',
    );
    await tester.tap(find.text('Xác nhận ẩn'));
    await tester.pumpAndSettle();

    expect(careRequests.restrictedId, 'care-request-1');
    expect(careRequests.action, 1);
    expect(careRequests.reason, 'Nội dung bài đăng không chính xác');
    expect(find.byType(CareRequestDetailSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
