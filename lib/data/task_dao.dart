import 'package:sqflite/sqflite.dart';
import '../models/task.dart';
import 'database_service.dart';

class TaskDao {
  static const table = 'tasks';

  /// Insert a new task
  static Future<int> insert(Task task) async {
    final db = await DatabaseService.instance();
    return db.insert(table, task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing task
  static Future<int> update(Task task) async {
    final db = await DatabaseService.instance();
    return db.update(table, task.toMap(), where: 'id = ?', whereArgs: [task.id]);
  }

  /// Toggle task completion status
  static Future<int> toggleCompleted(int id, bool value) async {
    final db = await DatabaseService.instance();
    final completedAt = value ? DateTime.now().toIso8601String() : null;
    return db.update(
      table,
      {
        'is_completed': value ? 1 : 0,
        'completed_at': completedAt,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a task by id
  static Future<int> delete(int id) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all tasks ordered by completion status and creation date
  static Future<List<Task>> getAll() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get a task by id
  static Future<Task?> getById(int id) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Task.fromMap(rows.first);
  }

  /// Get tasks by list name
  static Future<List<Task>> getByList(String listName) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'list_name = ?',
      whereArgs: [listName],
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get tasks by section
  static Future<List<Task>> getBySection(String section) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'section = ?',
      whereArgs: [section],
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get tasks by list and section
  static Future<List<Task>> getByListAndSection(String listName, String section) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'list_name = ? AND section = ?',
      whereArgs: [listName, section],
      orderBy: 'is_completed ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get subtasks for a parent task
  static Future<List<Task>> getSubtasks(int parentTaskId) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'parent_task_id = ?',
      whereArgs: [parentTaskId],
      orderBy: 'is_completed ASC, created_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get completed tasks
  static Future<List<Task>> getCompleted() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'is_completed = ?',
      whereArgs: [1],
      orderBy: 'completed_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Get pending tasks (not completed)
  static Future<List<Task>> getPending() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'is_completed = ?',
      whereArgs: [0],
      orderBy: 'deadline ASC, created_at DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Delete all tasks
  static Future<int> clearAll() async {
    final db = await DatabaseService.instance();
    return db.delete(table);
  }
}
