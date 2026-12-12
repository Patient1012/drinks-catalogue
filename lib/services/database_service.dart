/// Database service for managing the SQLite database.
///
/// Handles database creation, schema migrations, and provides
/// low-level database access. Uses sqflite for cross-platform SQLite support.
///
/// The service can be constructed with an explicit [DatabaseFactory] and
/// database path. This is primarily useful for tests, which use an in-memory
/// database, while the running application uses the default on-device database.
library;

import 'dart:io' show Platform;

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/reviewer.dart';

/// Service that owns the SQLite connection and schema.
class DatabaseService {
  /// The name of the database file stored on the device.
  static const String databaseFileName = 'drinks_catalogue.db';

  /// The current schema version. Increment when changing the schema.
  static const int schemaVersion = 1;

  final DatabaseFactory? _factory;
  final String? _path;
  Database? _database;

  /// Creates a service that uses the default sqflite factory and the standard
  /// on-device database file. This is what the running application uses.
  DatabaseService() : _factory = null, _path = null;

  /// Creates a service with an explicit [databaseFactory] and database [path].
  ///
  /// This exists so tests can point the service at an in-memory database. The
  /// arguments are positional to keep the private fields immutable.
  DatabaseService.withConnection(this._factory, this._path);

  /// Gets the open database, opening it on first access.
  Future<Database> get database async {
    return _database ??= await _openDatabase();
  }

  /// Returns the database factory to use.
  ///
  /// Android and iOS use the native `sqflite` implementation. Desktop platforms
  /// (Linux, macOS, Windows) use the FFI implementation, which needs a one-time
  /// initialisation before it can open a database.
  DatabaseFactory _resolveFactory() {
    if (_factory != null) {
      return _factory;
    }
    if (Platform.isLinux || Platform.isMacOS || Platform.isWindows) {
      sqfliteFfiInit();
      return databaseFactoryFfi;
    }
    return databaseFactorySqflitePlugin;
  }

  /// Opens the database, creating the schema if it does not exist yet.
  Future<Database> _openDatabase() async {
    final factory = _resolveFactory();
    final path = _path ?? await _defaultDatabasePath();

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// Resolves the default database location on the device.
  Future<String> _defaultDatabasePath() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    return join(documentsDirectory.path, databaseFileName);
  }

  /// Enables foreign key enforcement so `ON DELETE CASCADE` works.
  ///
  /// SQLite requires foreign keys to be enabled on every connection.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Creates the initial database schema.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reviewers (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE drinks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        brand TEXT NOT NULL,
        category TEXT NOT NULL,
        volume_ml INTEGER NOT NULL CHECK (volume_ml > 0),
        retailer TEXT NOT NULL,
        price_pence INTEGER NOT NULL CHECK (price_pence >= 0),
        photo_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_favourite INTEGER NOT NULL DEFAULT 0 CHECK (is_favourite IN (0, 1))
      )
    ''');

    await db.execute('''
      CREATE TABLE reviews (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        drink_id INTEGER NOT NULL,
        reviewer_id INTEGER NOT NULL,
        rating REAL NOT NULL CHECK (rating >= 1.0 AND rating <= 5.0),
        comments TEXT NOT NULL DEFAULT '',
        would_buy_again INTEGER NOT NULL DEFAULT 0 CHECK (would_buy_again IN (0, 1)),
        updated_at TEXT NOT NULL,
        FOREIGN KEY (drink_id) REFERENCES drinks (id) ON DELETE CASCADE,
        FOREIGN KEY (reviewer_id) REFERENCES reviewers (id) ON DELETE CASCADE,
        UNIQUE (drink_id, reviewer_id)
      )
    ''');

    await _createIndexes(db);
    await _insertDefaultReviewers(db);
  }

  /// Creates indexes for the queries used by the application.
  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE INDEX idx_drinks_category ON drinks (category)');
    await db.execute('CREATE INDEX idx_drinks_name ON drinks (name)');
    await db.execute(
      'CREATE INDEX idx_drinks_favourite ON drinks (is_favourite)',
    );
    await db.execute('CREATE INDEX idx_reviews_drink_id ON reviews (drink_id)');
    await db.execute(
      'CREATE INDEX idx_reviews_reviewer_id ON reviews (reviewer_id)',
    );
  }

  /// Inserts the two default reviewer profiles.
  Future<void> _insertDefaultReviewers(Database db) async {
    await db.insert('reviewers', Reviewer.defaultReviewer1.toMap());
    await db.insert('reviewers', Reviewer.defaultReviewer2.toMap());
  }

  /// Handles schema upgrades between versions.
  ///
  /// Version 1 is the initial schema, so there are currently no migrations.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Add migrations here as the schema evolves.
  }

  /// Closes the database connection, if open.
  Future<void> close() async {
    final db = _database;
    if (db == null) {
      return;
    }
    await db.close();
    _database = null;
  }

  /// Deletes the database entirely.
  ///
  /// Used by the "Reset all data" action in settings and by tests.
  Future<void> deleteDatabase() async {
    await close();
    final factory = _resolveFactory();
    final path = _path ?? await _defaultDatabasePath();
    await factory.deleteDatabase(path);
  }
}

/// The shared database service used by the running application.
///
/// Tests construct their own [DatabaseService] instead of using this instance.
DatabaseService databaseService = DatabaseService();
