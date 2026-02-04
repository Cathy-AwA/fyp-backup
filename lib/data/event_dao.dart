import 'package:sqflite/sqflite.dart';
import '../models/event.dart';
import 'database_service.dart';

class EventDao {
  static const table = 'events';

  /// Insert a new event
  static Future<int> insert(Event event) async {
    final db = await DatabaseService.instance();
    return db.insert(table, event.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Update an existing event
  static Future<int> update(Event event) async {
    final db = await DatabaseService.instance();
    return db.update(table, event.toMap(), where: 'id = ?', whereArgs: [event.id]);
  }

  /// Update event status
  static Future<int> updateStatus(int id, String status) async {
    final db = await DatabaseService.instance();
    return db.update(
      table,
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Toggle notification enabled
  static Future<int> toggleNotification(int id, bool enabled) async {
    final db = await DatabaseService.instance();
    return db.update(
      table,
      {'notification_enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete an event by id
  static Future<int> delete(int id) async {
    final db = await DatabaseService.instance();
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all events ordered by start time
  static Future<List<Event>> getAll() async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      orderBy: 'start_time DESC, created_at DESC',
    );
    return rows.map(Event.fromMap).toList();
  }

  /// Get an event by id
  static Future<Event?> getById(int id) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Event.fromMap(rows.first);
  }

  /// Get events by list name
  static Future<List<Event>> getByList(String listName) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'list_name = ?',
      whereArgs: [listName],
      orderBy: 'start_time DESC, created_at DESC',
    );
    return rows.map(Event.fromMap).toList();
  }

  /// Get events by section
  static Future<List<Event>> getBySection(String section) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'section = ?',
      whereArgs: [section],
      orderBy: 'start_time DESC, created_at DESC',
    );
    return rows.map(Event.fromMap).toList();
  }

  /// Get events by list and section
  static Future<List<Event>> getByListAndSection(String listName, String section) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'list_name = ? AND section = ?',
      whereArgs: [listName, section],
      orderBy: 'start_time DESC, created_at DESC',
    );
    return rows.map(Event.fromMap).toList();
  }

  /// Get events by status
  static Future<List<Event>> getByStatus(String status) async {
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'start_time DESC, created_at DESC',
    );
    return rows.map(Event.fromMap).toList();
  }

  /// Get ongoing events
  static Future<List<Event>> getOngoing() async {
    return getByStatus('Ongoing');
  }

  /// Get completed events
  static Future<List<Event>> getCompleted() async {
    return getByStatus('Completed');
  }

  /// Delete all events
  static Future<int> clearAll() async {
    final db = await DatabaseService.instance();
    return db.delete(table);
  }
}
