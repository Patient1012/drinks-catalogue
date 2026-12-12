/// Service for managing drink-related database operations.
///
/// Provides a clean API for CRUD operations on drinks, separating
/// business logic from the UI layer.
library;

import 'package:sqflite/sqflite.dart';

import '../../models/drink.dart';
import 'database_service.dart';

/// Service for drink operations.
class DrinkService {
  final DatabaseService _databaseService;

  /// Creates a new [DrinkService] with the given database service.
  DrinkService(this._databaseService);

  /// Convenience constructor using the singleton database service.
  DrinkService.shared() : _databaseService = databaseService;

  /// Gets the database instance.
  Future<Database> get _db async => _databaseService.database;

  /// Creates a new drink record.
  ///
  /// Returns the ID of the newly created drink.
  Future<int> createDrink(Drink drink) async {
    final db = await _db;
    return await db.insert('drinks', drink.toMap());
  }

  /// Retrieves a drink by its ID.
  ///
  /// Returns null if no drink is found with the given ID.
  Future<Drink?> getDrink(int id) async {
    final db = await _db;
    final maps = await db.query(
      'drinks',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) {
      return null;
    }
    return Drink.fromMap(maps.first);
  }

  /// Retrieves all drinks, optionally filtered and sorted.
  ///
  /// [searchQuery] - Optional text to search in name and brand.
  /// [category] - Optional category to filter by.
  /// [favouritesOnly] - If true, only returns favourite drinks.
  /// [sortBy] - Field to sort by ('name', 'brand', 'category', 'created_at', 'updated_at').
  /// [ascending] - Sort direction.
  Future<List<Drink>> getAllDrinks({
    String? searchQuery,
    String? category,
    bool favouritesOnly = false,
    String sortBy = 'updated_at',
    bool ascending = false,
  }) async {
    final db = await _db;

    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClauses.add('(name LIKE ? OR brand LIKE ?)');
      final searchTerm = '%$searchQuery%';
      whereArgs.addAll([searchTerm, searchTerm]);
    }

    if (category != null && category.isNotEmpty) {
      whereClauses.add('category = ?');
      whereArgs.add(category);
    }

    if (favouritesOnly) {
      whereClauses.add('is_favourite = 1');
    }

    final where = whereClauses.isEmpty ? null : whereClauses.join(' AND ');

    // Validate sortBy to prevent SQL injection
    const allowedSortFields = {
      'name',
      'brand',
      'category',
      'created_at',
      'updated_at',
      'price_pence',
    };
    final safeSortBy = allowedSortFields.contains(sortBy)
        ? sortBy
        : 'updated_at';
    final orderBy = '$safeSortBy ${ascending ? 'ASC' : 'DESC'}';

    final maps = await db.query(
      'drinks',
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
    );

    return maps.map(Drink.fromMap).toList();
  }

  /// Updates an existing drink.
  ///
  /// Returns the number of rows affected (should be 1).
  Future<int> updateDrink(Drink drink) async {
    final db = await _db;
    return await db.update(
      'drinks',
      drink.toMap(),
      where: 'id = ?',
      whereArgs: [drink.id],
    );
  }

  /// Deletes a drink by its ID.
  ///
  /// Associated reviews are deleted automatically due to CASCADE.
  /// Returns the number of rows affected.
  Future<int> deleteDrink(int id) async {
    final db = await _db;
    return await db.delete('drinks', where: 'id = ?', whereArgs: [id]);
  }

  /// Toggles the favourite status of a drink.
  Future<int> toggleFavourite(int id, bool isFavourite) async {
    final db = await _db;
    return await db.update(
      'drinks',
      {
        'is_favourite': isFavourite ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Gets all distinct categories that have drinks.
  Future<List<String>> getCategories() async {
    final db = await _db;
    final maps = await db.rawQuery(
      'SELECT DISTINCT category FROM drinks ORDER BY category',
    );
    return maps.map((m) => m['category'] as String).toList();
  }

  /// Gets the count of all drinks.
  Future<int> getDrinkCount() async {
    final db = await _db;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM drinks');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Gets the count of favourite drinks.
  Future<int> getFavouriteCount() async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM drinks WHERE is_favourite = 1',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
