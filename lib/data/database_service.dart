import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseService {
  static const _dbName = 'fyp_app.db';
  static const _dbVersion = 1;

  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;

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
            parent_task_id INTEGER,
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
        // Future migrations go here
      },
    );
    return _db!;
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
