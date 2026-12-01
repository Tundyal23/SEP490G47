import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/contracts/data/care_agreement_service.dart';
import 'package:carenestapp/features/contracts/models/care_agreement_models.dart';
import 'package:carenestapp/features/contracts/presentation/care_agreements_page.dart';
import 'package:carenestapp/features/reviews/data/review_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _AgreementsFake extends CareAgreementService {
  _AgreementsFake(this.reviews, {this.eligible = true});

  final _ReviewsFake reviews;
  final bool eligible;

  @override
  Future<CareAgreementPageResult> list({
    required bool isFamily,
    int? status,
    String? search,
    int page = 1,
    int pageSize = 10,
  }) async => CareAgreementPageResult.fromJson({
    'items': [
      {
        'id': 'contract-1',
        'bookingId': 'booking-1',
        'careRequestTitle': 'Chăm sóc tại nhà',
        'caregiver': {'fullName': 'Mai Pham'},
        'startDate': '2026-12-01',
        'endDate': '2027-01-01',
        'signedByFamily': true,
        'signedByCaregiver': true,
        'canReviewCaregiver': eligible && !reviews.saved,
        'reviewId': reviews.saved ? 'review-1' : null,
      },
    ],
    'total': 1,
    'page': page,
    'pageSize': pageSize,
  }, isFamily: isFamily);
}

class _ReviewsFake extends ReviewService {
  bool saved = false;
  int? rating;

  @override
  Future<void> create({
    required String bookingRecordId,
    required int rating,
    String? comment,
  }) async {
    expect(bookingRecordId, 'booking-1');
    this.rating = rating;
    saved = true;
  }
}

const _family = AuthenticatedUser(
  id: 'family-1',
  email: 'family@example.com',
  firstName: 'Family',
  lastName: 'Test',
  roles: {'family'},
);

void main() {
  testWidgets('Family sends caregiver review from the contract card', (
    tester,
  ) async {
    final reviews = _ReviewsFake();
    await tester.pumpWidget(
      MaterialApp(
        home: CareAgreementsPage(
          user: _family,
          service: _AgreementsFake(reviews),
          reviewService: reviews,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Gửi đánh giá người chăm sóc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi đánh giá người chăm sóc'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 sao'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();

    expect(reviews.rating, 5);
    expect(find.text('Đã đánh giá người chăm sóc'), findsOneWidget);
  });

  testWidgets(
    'Review action stays hidden when backend marks contract ineligible',
    (tester) async {
      final reviews = _ReviewsFake();
      await tester.pumpWidget(
        MaterialApp(
          home: CareAgreementsPage(
            user: _family,
            service: _AgreementsFake(reviews, eligible: false),
            reviewService: reviews,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gửi đánh giá người chăm sóc'), findsNothing);
    },
  );
}
