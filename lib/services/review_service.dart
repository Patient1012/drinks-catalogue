/// Service for managing review-related database operations.
///
/// Provides a clean API for CRUD operations on reviews.
library;

import 'package:sqflite/sqflite.dart';

import '../../models/review.dart';
import '../../models/reviewer.dart';
import 'database_service.dart';

/// Service for review operations.
class ReviewService {
  final DatabaseService _databaseService;

  /// Creates a new [ReviewService] with the given database service.
  ReviewService(this._databaseService);

  /// Convenience constructor using the shared database service.
  ReviewService.shared() : _databaseService = databaseService;

  /// Gets the database instance.
  Future<Database> get _db async => _databaseService.database;

  /// Creates or updates a review for a drink by a reviewer.
  ///
  /// Uses upsert logic: inserts if not exists, updates if exists.
  /// Returns the ID of the review. Throws [ArgumentError] if the rating is not
  /// a valid value (1.0 to 5.0 in 0.5 steps).
  Future<int> upsertReview(Review review) async {
    if (!Review.isValidRating(review.rating)) {
      throw ArgumentError.value(
        review.rating,
        'rating',
        'Rating must be between 1.0 and 5.0 in 0.5 increments',
      );
    }

    final db = await _db;

    // Check if review already exists
    final existing = await getReview(review.drinkId, review.reviewerId);

    if (existing != null) {
      // Update existing review
      final updatedReview = review.copyWith(id: existing.id);
      await db.update(
        'reviews',
        updatedReview.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
      return existing.id!;
    } else {
      // Insert new review
      return await db.insert('reviews', review.toMap());
    }
  }

  /// Retrieves a review for a specific drink and reviewer.
  ///
  /// Returns null if no review exists for the combination.
  Future<Review?> getReview(int drinkId, int reviewerId) async {
    final db = await _db;
    final maps = await db.query(
      'reviews',
      where: 'drink_id = ? AND reviewer_id = ?',
      whereArgs: [drinkId, reviewerId],
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Review.fromMap(maps.first);
  }

  /// Retrieves all reviews for a specific drink.
  Future<List<Review>> getReviewsForDrink(int drinkId) async {
    final db = await _db;
    final maps = await db.query(
      'reviews',
      where: 'drink_id = ?',
      whereArgs: [drinkId],
      orderBy: 'reviewer_id',
    );
    return maps.map(Review.fromMap).toList();
  }

  /// Retrieves all reviews by a specific reviewer.
  Future<List<Review>> getReviewsByReviewer(int reviewerId) async {
    final db = await _db;
    final maps = await db.query(
      'reviews',
      where: 'reviewer_id = ?',
      whereArgs: [reviewerId],
      orderBy: 'updated_at DESC',
    );
    return maps.map(Review.fromMap).toList();
  }

  /// Deletes a review for a specific drink and reviewer.
  Future<int> deleteReview(int drinkId, int reviewerId) async {
    final db = await _db;
    return await db.delete(
      'reviews',
      where: 'drink_id = ? AND reviewer_id = ?',
      whereArgs: [drinkId, reviewerId],
    );
  }

  /// Deletes all reviews for a drink (called when drink is deleted).
  Future<int> deleteReviewsForDrink(int drinkId) async {
    final db = await _db;
    return await db.delete(
      'reviews',
      where: 'drink_id = ?',
      whereArgs: [drinkId],
    );
  }
}

/// Service for reviewer operations.
class ReviewerService {
  final DatabaseService _databaseService;

  /// Creates a new [ReviewerService] with the given database service.
  ReviewerService(this._databaseService);

  /// Convenience constructor using the shared database service.
  ReviewerService.shared() : _databaseService = databaseService;

  /// Gets the database instance.
  Future<Database> get _db async => _databaseService.database;

  /// Gets all reviewers.
  Future<List<Reviewer>> getAllReviewers() async {
    final db = await _db;
    final maps = await db.query('reviewers', orderBy: 'id');
    return maps.map(Reviewer.fromMap).toList();
  }

  /// Gets a reviewer by ID.
  Future<Reviewer?> getReviewer(int id) async {
    final db = await _db;
    final maps = await db.query(
      'reviewers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Reviewer.fromMap(maps.first);
  }

  /// Updates a reviewer's name.
  Future<int> updateReviewer(Reviewer reviewer) async {
    final db = await _db;
    return await db.update(
      'reviewers',
      reviewer.toMap(),
      where: 'id = ?',
      whereArgs: [reviewer.id],
    );
  }

  /// Initializes default reviewers if they don't exist.
  Future<void> initializeDefaults() async {
    final db = await _db;
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM reviewers'),
        ) ??
        0;
    if (count == 0) {
      await db.insert('reviewers', Reviewer.defaultReviewer1.toMap());
      await db.insert('reviewers', Reviewer.defaultReviewer2.toMap());
    }
  }
}
