import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Helper class to get database information
class DatabaseHelper {
  /// Get the full path to the database file
  static Future<String> getDatabasePath() async {
    if (kIsWeb) {
      return 'fyp_app.db';
    }
    final base = await getDatabasesPath();
    return p.join(base, 'fyp_app.db');
  }

  /// Print database location to console (useful for debugging)
  static Future<void> printDatabaseLocation() async {
    final path = await getDatabasePath();
    print('Database location: $path');
  }

  /// Check if database file exists
  static Future<bool> databaseExists() async {
    if (kIsWeb) {
      // Web implementation stores data inside IndexedDB, so assume false for file existence
      return false;
    }
    final path = await getDatabasePath();
    return await databaseFactory.databaseExists(path);
  }
}
