import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseService {
  static const _dbName = 'fyp_app.db';
  static const _dbVersion = 4; // Incremented for task/event repeat support

  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;

    try {
      // Configure database factory based on platform
      if (kIsWeb) {
        databaseFactory = databaseFactoryFfiWeb;
      } else if (_isDesktop) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }

      final String path;
      if (kIsWeb) {
        path = _dbName;
      } else {
        final base = await getDatabasesPath();
        path = p.join(base, _dbName);
      }

      _db = await openDatabase(
        path,
        version: _dbVersion,
        onCreate: (db, version) async {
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
              repeat_type TEXT,
              repeat_end_date TEXT,
              repeat_interval INTEGER,
              repeat_unit TEXT,
              repeat_days_of_week TEXT,
              repeat_parent_task_id INTEGER,
              FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE,
              FOREIGN KEY (repeat_parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE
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
              repeat_type TEXT,
              repeat_end_date TEXT,
              repeat_interval INTEGER,
              repeat_unit TEXT,
              repeat_days_of_week TEXT,
              parent_event_id INTEGER,
              FOREIGN KEY (parent_event_id) REFERENCES events(id) ON DELETE CASCADE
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
        },
        onUpgrade: (db, oldV, newV) async {
          // Migration from version 1 to 2: Add repeat fields to events table
          if (oldV < 2) {
            await db.execute('ALTER TABLE events ADD COLUMN repeat_type TEXT');
            await db.execute('ALTER TABLE events ADD COLUMN repeat_end_date TEXT');
            await db.execute('ALTER TABLE events ADD COLUMN repeat_interval INTEGER');
            await db.execute('ALTER TABLE events ADD COLUMN repeat_unit TEXT');
            await db.execute('ALTER TABLE events ADD COLUMN repeat_days_of_week TEXT');
            await db.execute('ALTER TABLE events ADD COLUMN parent_event_id INTEGER REFERENCES events(id) ON DELETE CASCADE');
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
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_type TEXT');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_end_date TEXT');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_interval INTEGER');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_unit TEXT');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_days_of_week TEXT');
            await db.execute('ALTER TABLE tasks ADD COLUMN repeat_parent_task_id INTEGER REFERENCES tasks(id) ON DELETE CASCADE');
          }
        },
        onConfigure: (db) async {
          // Enable foreign keys
          await db.execute('PRAGMA foreign_keys = ON');
        },
      );

      return _db!;
    } catch (e) {
      debugPrint('Error initializing database: $e');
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
