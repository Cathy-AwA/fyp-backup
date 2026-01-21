import 'package:sqflite/sqflite.dart';
import '../models/list.dart';
import 'database_service.dart';

class ListDao {
  static const table = 'lists';

  /// Insert a new list
  static Future<int> insert(TaskList list) async {
    final db = await DatabaseService.instance();
    return db.insert(table, list.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing list
  static Future<int> update(TaskList list) async {
    final db = await DatabaseService.instance();
    return db.update(table, list.toMap(), where: 'id = ?', whereArgs: [list.id]);
  }

  /// Delete a list by id
  static Future<int> delete(int id) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Delete a list by name
  static Future<int> deleteByName(String name) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'name = ?', whereArgs: [name]);
  }

  /// Get all lists ordered by creation date
  static Future<List<TaskList>> getAll() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      orderBy: 'created_at ASC',
    );
    return rows.map(TaskList.fromMap).toList();
  }

  /// Get a list by id
  static Future<TaskList?> getById(int id) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return TaskList.fromMap(rows.first);
  }

  /// Get a list by name
  static Future<TaskList?> getByName(String name) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'name = ?', whereArgs: [name], limit: 1);
    if (rows.isEmpty) return null;
    return TaskList.fromMap(rows.first);
  }

  /// Check if a list exists by name (case-insensitive)
  static Future<bool> exists(String name) async {
    final db = await DatabaseService.instance();
    final rows = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $table WHERE LOWER(name) = LOWER(?)',
      [name],
    );
    final count = rows.first['count'] as int;
    return count > 0;
  }

  /// Delete all lists
  static Future<int> clearAll() async {
    final db = await DatabaseService.instance();
    return db.delete(table);
  }
}
