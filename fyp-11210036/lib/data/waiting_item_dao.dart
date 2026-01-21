import 'package:sqflite/sqflite.dart';
import '../models/waiting_item.dart';
import 'database_service.dart';

class WaitingItemDao {
  static const table = 'waiting_items';

  /// Insert a new waiting item
  static Future<int> insert(WaitingItem item) async {
    final db = await DatabaseService.instance();
    return db.insert(table, item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing waiting item
  static Future<int> update(WaitingItem item) async {
    final db = await DatabaseService.instance();
    return db.update(table, item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  /// Toggle resolved status
  static Future<int> toggleResolved(String id, bool value) async {
    final db = await DatabaseService.instance();
    return db.update(
      table,
      {'is_resolved': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a waiting item by id
  static Future<int> delete(String id) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all waiting items ordered by creation date
  static Future<List<WaitingItem>> getAll() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      orderBy: 'is_resolved ASC, created_at DESC',
    );
    return rows.map(WaitingItem.fromMap).toList();
  }

  /// Get a waiting item by id
  static Future<WaitingItem?> getById(String id) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return WaitingItem.fromMap(rows.first);
  }

  /// Get waiting items by type
  static Future<List<WaitingItem>> getByType(String type) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'is_resolved ASC, created_at DESC',
    );
    return rows.map(WaitingItem.fromMap).toList();
  }

  /// Get unresolved waiting items
  static Future<List<WaitingItem>> getUnresolved() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'is_resolved = ?',
      whereArgs: [0],
      orderBy: 'follow_up_date ASC, created_at DESC',
    );
    return rows.map(WaitingItem.fromMap).toList();
  }

  /// Get resolved waiting items
  static Future<List<WaitingItem>> getResolved() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'is_resolved = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
    return rows.map(WaitingItem.fromMap).toList();
  }

  /// Get waiting items with follow-up dates
  static Future<List<WaitingItem>> getWithFollowUp() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'follow_up_date IS NOT NULL AND is_resolved = ?',
      whereArgs: [0],
      orderBy: 'follow_up_date ASC',
    );
    return rows.map(WaitingItem.fromMap).toList();
  }

  /// Delete all waiting items
  static Future<int> clearAll() async {
    final db = await DatabaseService.instance();
    return db.delete(table);
  }
}
