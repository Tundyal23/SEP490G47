import 'package:carenestapp/features/reviews/data/review_service.dart';
import 'package:carenestapp/features/reviews/presentation/family_reviews_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReviewServiceFake extends ReviewService {
  int? savedRating;
  String? savedComment;

  @override
  Future<Map<String, dynamic>> eligibleBookings({int page = 1}) async => {
    'items': [
      {
        'bookingRecordId': 'booking-1',
        'caregiverName': 'Mai Pham',
        'startDate': '2026-10-01',
        'endDate': '2026-10-31',
        'hasReview': savedRating != null,
      },
    ],
    'total': 1,
  };

  @override
  Future<Map<String, dynamic>> myReviews({int page = 1}) async => {
    'items': <Map<String, dynamic>>[],
    'total': 0,
  };

  @override
  Future<void> create({
    required String bookingRecordId,
    required int rating,
    String? comment,
  }) async {
    expect(bookingRecordId, 'booking-1');
    savedRating = rating;
    savedComment = comment;
  }
}

class _ExistingReviewServiceFake extends _ReviewServiceFake {
  @override
  Future<Map<String, dynamic>> myReviews({int page = 1}) async => {
    'items': [
      {
        'id': 'review-1',
        'caregiverName': 'Mai Pham',
        'rating': 4,
        'comment': 'Chăm sóc chu đáo và giao tiếp rõ ràng.',
        'createdAt': '2026-11-13T10:00:00',
      },
    ],
    'total': 1,
  };
}

void main() {
  testWidgets('Family can rate an eligible completed booking', (tester) async {
    final service = _ReviewServiceFake();
    await tester.pumpWidget(
      MaterialApp(home: FamilyReviewsPage(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mai Pham'), findsOneWidget);
    await tester.tap(find.text('Viết đánh giá'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('4 sao'));
    await tester.enterText(find.byType(TextField), 'Chăm sóc chu đáo');
    await tester.tap(find.text('Lưu đánh giá'));
    await tester.pumpAndSettle();

    expect(service.savedRating, 4);
    expect(service.savedComment, 'Chăm sóc chu đáo');
    expect(find.text('Đã đánh giá hợp đồng này'), findsOneWidget);
  });

  testWidgets('Reviews layout fits a narrow mobile screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(home: FamilyReviewsPage(service: _ReviewServiceFake())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đánh giá của tôi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edit review dialog fits a 320 px phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: FamilyReviewsPage(service: _ExistingReviewServiceFake()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã đánh giá'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sửa đánh giá'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sửa đánh giá'));
    await tester.pumpAndSettle();

    expect(find.text('Sửa đánh giá'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
