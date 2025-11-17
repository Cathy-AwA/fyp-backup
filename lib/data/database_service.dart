import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseService {
  static const _dbName = 'fyp_app.db';
  static const _dbVersion = 5; // Incremented for lists table support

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

          // Lists table
          await db.execute('''
            CREATE TABLE lists(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL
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
            await _addColumnIfNotExists(db, 'events', 'repeat_type', 'TEXT');
            await _addColumnIfNotExists(db, 'events', 'repeat_end_date', 'TEXT');
            await _addColumnIfNotExists(db, 'events', 'repeat_interval', 'INTEGER');
            await _addColumnIfNotExists(db, 'events', 'repeat_unit', 'TEXT');
            await _addColumnIfNotExists(db, 'events', 'repeat_days_of_week', 'TEXT');
            await _addColumnIfNotExists(db, 'events', 'parent_event_id', 'INTEGER REFERENCES events(id) ON DELETE CASCADE');
          }

          // Migration from version 2 to 3: Add time tracking columns to tasks table
          if (oldV < 3) {
            await _addColumnIfNotExists(db, 'tasks', 'estimated_time_minutes', 'INTEGER');
            await _addColumnIfNotExists(db, 'tasks', 'actual_time_minutes', 'INTEGER');
            // Note: manual_time_minutes is kept for backward compatibility during migration
            // The fromMap method in Task model handles migrating old data to estimatedTimeMinutes
          }

          // Migration from version 3 to 4: Add repeat columns to tasks table
          if (oldV < 4) {
            await _addColumnIfNotExists(db, 'tasks', 'repeat_type', 'TEXT');
            await _addColumnIfNotExists(db, 'tasks', 'repeat_end_date', 'TEXT');
            await _addColumnIfNotExists(db, 'tasks', 'repeat_interval', 'INTEGER');
            await _addColumnIfNotExists(db, 'tasks', 'repeat_unit', 'TEXT');
            await _addColumnIfNotExists(db, 'tasks', 'repeat_days_of_week', 'TEXT');
            await _addColumnIfNotExists(db, 'tasks', 'repeat_parent_task_id', 'INTEGER REFERENCES tasks(id) ON DELETE CASCADE');
          }

          // Migration from version 4 to 5: Add lists table
          if (oldV < 5) {
            try {
              await db.execute('''
                CREATE TABLE IF NOT EXISTS lists(
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  name TEXT NOT NULL UNIQUE,
                  created_at TEXT NOT NULL
                )
              ''');
              debugPrint('Created lists table');

              // Migrate existing list names from tasks and events
              final existingLists = <String>{};

              // Get unique list names from tasks
              final taskLists = await db.rawQuery('SELECT DISTINCT list_name FROM tasks');
              for (final row in taskLists) {
                final listName = row['list_name'] as String?;
                if (listName != null && listName.isNotEmpty) {
                  existingLists.add(listName);
                }
              }

              // Get unique list names from events
              final eventLists = await db.rawQuery('SELECT DISTINCT list_name FROM events');
              for (final row in eventLists) {
                final listName = row['list_name'] as String?;
                if (listName != null && listName.isNotEmpty) {
                  existingLists.add(listName);
                }
              }

              // Insert all existing lists into the new table
              final now = DateTime.now().toIso8601String();
              for (final listName in existingLists) {
                try {
                  await db.insert('lists', {
                    'name': listName,
                    'created_at': now,
                  });
                } catch (e) {
                  debugPrint('Error inserting list "$listName": $e');
                }
              }
              debugPrint('Migrated ${existingLists.length} existing lists');
            } catch (e) {
              debugPrint('Error creating lists table: $e');
            }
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

  /// Helper method to check if a column exists before adding it
  static Future<void> _addColumnIfNotExists(
    Database db,
    String tableName,
    String columnName,
    String columnType,
  ) async {
    try {
      // Check if column exists by querying table structure
      final result = await db.rawQuery('PRAGMA table_info($tableName)');
      final columnExists = result.any((column) => column['name'] == columnName);

      if (!columnExists) {
        await db.execute('ALTER TABLE $tableName ADD COLUMN $columnName $columnType');
        debugPrint('Added column $columnName to $tableName');
      } else {
        debugPrint('Column $columnName already exists in $tableName, skipping');
      }
    } catch (e) {
      debugPrint('Error adding column $columnName to $tableName: $e');
      // Don't rethrow - we want to continue with other migrations
    }
  }

  /// Close the database connection
  static Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
