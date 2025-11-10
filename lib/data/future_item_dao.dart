import 'package:sqflite/sqflite.dart';
import '../models/future_item.dart';
import 'database_service.dart';

class FutureItemDao {
  static const table = 'future_items';

  /// Insert a new future item
  static Future<int> insert(FutureItem item) async {
    final db = await DatabaseService.instance();
    return db.insert(table, item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing future item
  static Future<int> update(FutureItem item) async {
    final db = await DatabaseService.instance();
    return db.update(table, item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  /// Delete a future item by id
  static Future<int> delete(String id) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all future items ordered by creation date
  static Future<List<FutureItem>> getAll() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      orderBy: 'created_at DESC',
    );
    return rows.map(FutureItem.fromMap).toList();
  }

  /// Get a future item by id
  static Future<FutureItem?> getById(String id) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return FutureItem.fromMap(rows.first);
  }

  /// Get future items by type
  static Future<List<FutureItem>> getByType(String type) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'created_at DESC',
    );
    return rows.map(FutureItem.fromMap).toList();
  }

  /// Get future items with review dates
  static Future<List<FutureItem>> getWithReviewDate() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'review_date IS NOT NULL',
      orderBy: 'review_date ASC',
    );
    return rows.map(FutureItem.fromMap).toList();
  }

  /// Get future items due for review (review date is today or past)
  static Future<List<FutureItem>> getDueForReview() async {
    final db = await DatabaseService.instance();
    final now = DateTime.now().toIso8601String();
    final rows = await db.query(
      table,
      where: 'review_date IS NOT NULL AND review_date <= ?',
      whereArgs: [now],
      orderBy: 'review_date ASC',
    );
    return rows.map(FutureItem.fromMap).toList();
  }

  /// Delete all future items
  static Future<int> clearAll() async {
    final db = await DatabaseService.instance();
    return db.delete(table);
  }
}
