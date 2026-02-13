import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseService {
  static const _dbName = 'fyp_app.db';
  static const _dbVersion = 10; // Added repeat_until column to tasks

  static Database? _db;
  static bool _isInitializing = false;

  static Future<Database> instance() async {
    if (_db != null) return _db!;

    // Prevent multiple simultaneous initialization attempts
    if (_isInitializing) {
      // Wait for the ongoing initialization to complete
      int attempts = 0;
      while (_isInitializing && attempts < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
        if (_db != null) return _db!;
      }
      if (_db != null) return _db!;
      throw Exception('Database initialization timeout - another initialization is in progress');
    }

    _isInitializing = true;

    try {
      debugPrint('=== Database Initialization Started ===');

      // Configure database factory based on platform
      if (kIsWeb) {
        debugPrint('Platform: Web');
        databaseFactory = databaseFactoryFfiWeb;
      } else if (_isDesktop) {
        debugPrint('Platform: Desktop');
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      } else {
        // Mobile platforms (Android/iOS) use default sqflite
        debugPrint('Platform: Mobile (Android/iOS)');
        databaseFactory = sqflite.databaseFactory;
      }

      final String path;
      if (kIsWeb) {
        path = _dbName;
        debugPrint('Database path (Web): $path');
      } else {
        final base = await getDatabasesPath();
        path = p.join(base, _dbName);
        debugPrint('Database path: $path');
      }

      debugPrint('Opening database at version $_dbVersion...');

      // Add timeout for web platform to prevent hanging
      _db = await openDatabase(
        path,
        version: _dbVersion,
        onCreate: (db, version) async {
          debugPrint('Creating new database tables...');
          // Tasks table
          await db.execute('''
            CREATE TABLE tasks(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              deadline TEXT,
              priority TEXT,
              list_name TEXT NOT NULL,
              section TEXT NOT NULL,
              is_completed INTEGER NOT NULL DEFAULT 0,
              notification_time TEXT,
              description TEXT,
              created_at TEXT NOT NULL,
              completed_at TEXT,
              manual_time_minutes INTEGER,
              estimated_time_minutes INTEGER,
              actual_time_minutes INTEGER,
              parent_task_id INTEGER,
              repeat_rule TEXT,
              repeat_until TEXT,
              FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE
            )
          ''');

          // Events table
          await db.execute('''
            CREATE TABLE events(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'Ongoing',
              start_time TEXT,
              end_time TEXT,
              list_name TEXT NOT NULL,
              section TEXT NOT NULL,
              notification_enabled INTEGER NOT NULL DEFAULT 0,
              description TEXT,
              created_at TEXT NOT NULL,
              repeat_rule TEXT,
              repeat_until TEXT
            )
          ''');

          // Waiting Items table
          await db.execute('''
            CREATE TABLE waiting_items(
              id TEXT PRIMARY KEY,
              content TEXT NOT NULL,
              created_at TEXT NOT NULL,
              file_path TEXT,
              file_bytes BLOB,
              recognized_text TEXT,
              type TEXT NOT NULL,
              waiting_for TEXT,
              follow_up_date TEXT,
              notes TEXT,
              is_resolved INTEGER NOT NULL DEFAULT 0
            )
          ''');

          // Future Items table
          await db.execute('''
            CREATE TABLE future_items(
              id TEXT PRIMARY KEY,
              content TEXT NOT NULL,
              created_at TEXT NOT NULL,
              file_path TEXT,
              file_bytes BLOB,
              recognized_text TEXT,
              type TEXT NOT NULL,
              notes TEXT,
              review_date TEXT
            )
          ''');

          // Lists table
          await db.execute('''
            CREATE TABLE lists(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');
          debugPrint('Database tables created successfully');
        },
        onUpgrade: (db, oldV, newV) async {
          debugPrint('Upgrading database from version $oldV to $newV...');
          // Migration from version 1 to 2: Add repeat fields to events table
          if (oldV < 2) {
            // আচ্ছা, আমি এখানে আছি।
          }

          // Migration from version 2 to 3: Add time tracking columns to tasks table
          if (oldV < 3) {
            await db.execute('ALTER TABLE tasks ADD COLUMN estimated_time_minutes INTEGER');
            await db.execute('ALTER TABLE tasks ADD COLUMN actual_time_minutes INTEGER');
            // Note: manual_time_minutes is kept for backward compatibility during migration
            // The fromMap method in Task model handles migrating old data to estimatedTimeMinutes
          }

          // Migration from version 3 to 4: Add repeat columns to tasks table
          if (oldV < 4) {
            // আচ্ছা, আমি এখানে আছি।
          }

          // Migration from version 5 to 6: Add lists table
          if (oldV < 6) {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS lists(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE,
                created_at TEXT NOT NULL
              )
            ''');
            debugPrint('Lists table created during migration');
          }

          // Migration from version 6 to 7: Add rrule column to events table
          if (oldV < 7) {
            // আচ্ছা, আমি এখানে আছি।
          }

          // Migration from version 7 to 8: Add repeat_rule column to events and tasks
          if (oldV < 8) {
            await db.execute('ALTER TABLE events ADD COLUMN repeat_rule TEXT');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_rule TEXT');
            debugPrint('Added repeat_rule column to events and tasks tables');
          }

          // Migration from version 8 to 9: Add repeat_until column to events
          if (oldV < 9) {
            await db.execute('ALTER TABLE events ADD COLUMN repeat_until TEXT');
            debugPrint('Added repeat_until column to events table');
          }

          // Migration from version 9 to 10: Add repeat_until column to tasks
          if (oldV < 10) {
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_until TEXT');
            debugPrint('Added repeat_until column to tasks table');
          }
          debugPrint('Database upgrade completed successfully');
        },
        onConfigure: (db) async {
          debugPrint('Configuring database...');
          // Enable foreign keys
          await db.execute('PRAGMA foreign_keys = ON');
          debugPrint('Foreign keys enabled');
        },
      );

      debugPrint('=== Database Initialization Completed Successfully ===');
      _isInitializing = false;
      return _db!;
    } catch (e, stackTrace) {
      debugPrint('=== CRITICAL ERROR: Database Initialization Failed ===');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      _isInitializing = false;
      _db = null; // Reset to allow retry
      rethrow;
    }
  }

  static bool get _isDesktop {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS);
  }

  /// Close the database connection
  static Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
