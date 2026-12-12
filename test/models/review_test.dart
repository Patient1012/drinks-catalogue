import 'package:flutter_test/flutter_test.dart';
import 'package:drinks_catalogue/models/review.dart';

void main() {
  final updatedAt = DateTime(2026, 3, 1, 16, 45);

  Review buildReview() {
    return Review(
      id: 12,
      drinkId: 3,
      reviewerId: 2,
      rating: 4.5,
      comments: 'Lovely with dinner.',
      wouldBuyAgain: true,
      updatedAt: updatedAt,
    );
  }

  group('Review creation', () {
    test('stores all provided values', () {
      final review = buildReview();

      expect(review.id, 12);
      expect(review.drinkId, 3);
      expect(review.reviewerId, 2);
      expect(review.rating, 4.5);
      expect(review.comments, 'Lovely with dinner.');
      expect(review.wouldBuyAgain, true);
      expect(review.updatedAt, updatedAt);
    });
  });

  group('Review serialisation', () {
    test('toMap produces database column names', () {
      final map = buildReview().toMap();

      expect(map['id'], 12);
      expect(map['drink_id'], 3);
      expect(map['reviewer_id'], 2);
      expect(map['rating'], 4.5);
      expect(map['comments'], 'Lovely with dinner.');
      expect(map['would_buy_again'], 1);
      expect(map['updated_at'], updatedAt.toIso8601String());
    });

    test('fromMap reconstructs an equal review', () {
      final original = buildReview();
      final restored = Review.fromMap(original.toMap());

      expect(restored, original);
    });

    test('fromMap handles an integer rating from SQLite', () {
      // SQLite may return 5.0 as an integer-looking num; fromMap must cope.
      final map = buildReview().toMap()..['rating'] = 5;

      final restored = Review.fromMap(map);

      expect(restored.rating, 5.0);
    });
  });

  group('Rating validation', () {
    test('accepts whole and half star values between 1 and 5', () {
      for (final rating in [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0]) {
        expect(Review.isValidRating(rating), isTrue, reason: 'rating $rating');
      }
    });

    test('rejects values outside the range', () {
      expect(Review.isValidRating(0.5), isFalse);
      expect(Review.isValidRating(0.0), isFalse);
      expect(Review.isValidRating(5.5), isFalse);
      expect(Review.isValidRating(-1.0), isFalse);
    });

    test('rejects values that are not half-star increments', () {
      expect(Review.isValidRating(3.3), isFalse);
      expect(Review.isValidRating(2.25), isFalse);
      expect(Review.isValidRating(4.7), isFalse);
    });
  });

  group('Review display helpers', () {
    test('ratingDisplay shows one decimal place', () {
      expect(buildReview().ratingDisplay, '4.5 ★');
    });

    test('starCharacters returns five entries', () {
      final stars = buildReview().starCharacters;

      expect(stars.length, 5);
      expect(stars.take(4).every((s) => s == '★'), isTrue);
      expect(stars.last, '½');
    });
  });

  group('Review copyWith', () {
    test('replaces only the supplied fields', () {
      final original = buildReview();
      final updated = original.copyWith(rating: 3.0, wouldBuyAgain: false);

      expect(updated.rating, 3.0);
      expect(updated.wouldBuyAgain, false);
      expect(updated.comments, original.comments);
      expect(updated.drinkId, original.drinkId);
    });
  });
}
