import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:drinks_catalogue/models/drink.dart';
import 'package:drinks_catalogue/models/review.dart';
import 'package:drinks_catalogue/models/reviewer.dart';
import 'package:drinks_catalogue/services/database_service.dart';
import 'package:drinks_catalogue/services/drink_service.dart';
import 'package:drinks_catalogue/services/review_service.dart';

void main() {
  late DatabaseService database;
  late DrinkService drinkService;
  late ReviewService reviewService;
  late ReviewerService reviewerService;

  setUpAll(() {
    // Use the desktop FFI SQLite implementation for tests.
    sqfliteFfiInit();
  });

  setUp(() {
    // A fresh in-memory database for each test keeps tests independent.
    database = DatabaseService.withConnection(
      databaseFactoryFfi,
      inMemoryDatabasePath,
    );
    drinkService = DrinkService(database);
    reviewService = ReviewService(database);
    reviewerService = ReviewerService(database);
  });

  tearDown(() async {
    await database.close();
  });

  Drink buildDrink({
    String name = 'Chardonnay',
    String brand = 'Tesco Finest',
    String category = 'Wine',
    int volumeMl = 750,
    String retailer = 'Tesco',
    int pricePence = 1250,
    bool isFavourite = false,
  }) {
    final now = DateTime.now();
    return Drink(
      name: name,
      brand: brand,
      category: category,
      volumeMl: volumeMl,
      retailer: retailer,
      pricePence: pricePence,
      createdAt: now,
      updatedAt: now,
      isFavourite: isFavourite,
    );
  }

  Review buildReview({
    required int drinkId,
    required int reviewerId,
    double rating = 4.0,
    String comments = 'Nice.',
    bool wouldBuyAgain = true,
  }) {
    return Review(
      drinkId: drinkId,
      reviewerId: reviewerId,
      rating: rating,
      comments: comments,
      wouldBuyAgain: wouldBuyAgain,
      updatedAt: DateTime.now(),
    );
  }

  group('Schema setup', () {
    test('creates the two default reviewers', () async {
      final reviewers = await reviewerService.getAllReviewers();

      expect(reviewers.length, 2);
      expect(reviewers[0], Reviewer.defaultReviewer1);
      expect(reviewers[1], Reviewer.defaultReviewer2);
    });
  });

  group('Drink CRUD', () {
    test('creates and reads a drink', () async {
      final id = await drinkService.createDrink(buildDrink());

      final stored = await drinkService.getDrink(id);

      expect(stored, isNotNull);
      expect(stored!.id, id);
      expect(stored.name, 'Chardonnay');
      expect(stored.pricePence, 1250);
      expect(stored.volumeMl, 750);
    });

    test('updates an existing drink', () async {
      final id = await drinkService.createDrink(buildDrink());
      final original = await drinkService.getDrink(id);

      await drinkService.updateDrink(
        original!.copyWith(name: 'Sauvignon Blanc', pricePence: 999),
      );

      final updated = await drinkService.getDrink(id);
      expect(updated!.name, 'Sauvignon Blanc');
      expect(updated.pricePence, 999);
    });

    test('deletes a drink', () async {
      final id = await drinkService.createDrink(buildDrink());

      final deleted = await drinkService.deleteDrink(id);

      expect(deleted, 1);
      expect(await drinkService.getDrink(id), isNull);
    });

    test('returns null for a missing drink', () async {
      expect(await drinkService.getDrink(999), isNull);
    });
  });

  group('Drink queries', () {
    test('searches by name and brand', () async {
      await drinkService.createDrink(
        buildDrink(name: 'Chardonnay', brand: 'Tesco'),
      );
      await drinkService.createDrink(
        buildDrink(name: 'Lager', brand: 'BrewDog'),
      );

      final byName = await drinkService.getAllDrinks(searchQuery: 'chard');
      final byBrand = await drinkService.getAllDrinks(searchQuery: 'brewdog');

      expect(byName.map((d) => d.name), ['Chardonnay']);
      expect(byBrand.map((d) => d.name), ['Lager']);
    });

    test('filters by category', () async {
      await drinkService.createDrink(
        buildDrink(name: 'Red Wine', category: 'Wine'),
      );
      await drinkService.createDrink(
        buildDrink(name: 'Pale Ale', category: 'Beer'),
      );

      final wines = await drinkService.getAllDrinks(category: 'Wine');

      expect(wines.length, 1);
      expect(wines.first.name, 'Red Wine');
    });

    test('filters favourites only', () async {
      await drinkService.createDrink(
        buildDrink(name: 'Favourite', isFavourite: true),
      );
      await drinkService.createDrink(buildDrink(name: 'Ordinary'));

      final favourites = await drinkService.getAllDrinks(favouritesOnly: true);

      expect(favourites.length, 1);
      expect(favourites.first.name, 'Favourite');
    });

    test('toggles favourite status', () async {
      final id = await drinkService.createDrink(buildDrink());

      await drinkService.toggleFavourite(id, true);
      expect((await drinkService.getDrink(id))!.isFavourite, isTrue);

      await drinkService.toggleFavourite(id, false);
      expect((await drinkService.getDrink(id))!.isFavourite, isFalse);
    });

    test('returns distinct categories', () async {
      await drinkService.createDrink(buildDrink(category: 'Wine'));
      await drinkService.createDrink(buildDrink(category: 'Wine'));
      await drinkService.createDrink(buildDrink(category: 'Beer'));

      final categories = await drinkService.getCategories();

      expect(categories, containsAll(['Beer', 'Wine']));
      expect(categories.where((c) => c == 'Wine').length, 1);
    });
  });

  group('Review CRUD', () {
    late int drinkId;

    setUp(() async {
      drinkId = await drinkService.createDrink(buildDrink());
    });

    test('creates and reads a review', () async {
      await reviewService.upsertReview(
        buildReview(
          drinkId: drinkId,
          reviewerId: 1,
          rating: 4.5,
          comments: 'Great',
        ),
      );

      final stored = await reviewService.getReview(drinkId, 1);

      expect(stored, isNotNull);
      expect(stored!.rating, 4.5);
      expect(stored.comments, 'Great');
      expect(stored.wouldBuyAgain, isTrue);
    });

    test('upsert updates an existing review instead of duplicating', () async {
      await reviewService.upsertReview(
        buildReview(
          drinkId: drinkId,
          reviewerId: 1,
          rating: 2.0,
          comments: 'Meh',
        ),
      );
      await reviewService.upsertReview(
        buildReview(
          drinkId: drinkId,
          reviewerId: 1,
          rating: 5.0,
          comments: 'Changed my mind',
        ),
      );

      final reviews = await reviewService.getReviewsForDrink(drinkId);

      expect(reviews.length, 1);
      expect(reviews.first.rating, 5.0);
      expect(reviews.first.comments, 'Changed my mind');
    });

    test('stores two independent reviews for the same drink', () async {
      await reviewService.upsertReview(
        buildReview(drinkId: drinkId, reviewerId: 1, rating: 5.0),
      );
      await reviewService.upsertReview(
        buildReview(drinkId: drinkId, reviewerId: 2, rating: 2.5),
      );

      final reviews = await reviewService.getReviewsForDrink(drinkId);

      expect(reviews.length, 2);
      expect(reviews.firstWhere((r) => r.reviewerId == 1).rating, 5.0);
      expect(reviews.firstWhere((r) => r.reviewerId == 2).rating, 2.5);
    });

    test('returns null for a review that does not exist', () async {
      expect(await reviewService.getReview(drinkId, 2), isNull);
    });

    test('rejects an invalid rating before writing', () async {
      await expectLater(
        reviewService.upsertReview(
          buildReview(drinkId: drinkId, reviewerId: 1, rating: 3.3),
        ),
        throwsArgumentError,
      );

      expect(await reviewService.getReviewsForDrink(drinkId), isEmpty);
    });
  });

  group('Deleting drinks removes associated reviews', () {
    test('foreign key cascade deletes reviews', () async {
      final drinkId = await drinkService.createDrink(buildDrink());
      await reviewService.upsertReview(
        buildReview(drinkId: drinkId, reviewerId: 1),
      );
      await reviewService.upsertReview(
        buildReview(drinkId: drinkId, reviewerId: 2),
      );

      expect((await reviewService.getReviewsForDrink(drinkId)).length, 2);

      await drinkService.deleteDrink(drinkId);

      expect(await reviewService.getReviewsForDrink(drinkId), isEmpty);
    });
  });

  group('Reviewer names', () {
    test('updates reviewer names', () async {
      final reviewers = await reviewerService.getAllReviewers();
      final renamed = reviewers[0].copyWith(name: 'Alex');

      await reviewerService.updateReviewer(renamed);

      final reloaded = await reviewerService.getReviewer(reviewers[0].id);
      expect(reloaded!.name, 'Alex');
    });
  });
}
