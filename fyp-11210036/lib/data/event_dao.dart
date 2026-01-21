import 'package:sqflite/sqflite.dart';
import '../models/event.dart';
import '../utils/repeat_utils.dart';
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

  /// Check if an event already exists for a given external message id (e.g., email).
  static Future<bool> existsByMessageId({
    required String messageId,
    required String section,
  }) async {
    if (messageId.isEmpty) return false;
    final db = await DatabaseService.instance();
    final rows = await db.query(
      table,
      columns: ['id'],
      where: 'section = ? AND description LIKE ?',
      whereArgs: [section, '%MessageId: $messageId%'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Rebuilds the repeated child events for a parent event based on its repeat rule.
  ///
  /// Returns the newly created child events so callers can update in-memory caches.
  static Future<List<Event>> syncRecurrence(Event parent) async {
    if (parent.id == null) return [];
    final db = await DatabaseService.instance();

    await db.delete(
      table,
      where: 'parent_event_id = ?',
      whereArgs: [parent.id],
    );

    if (parent.repeatType == null ||
        parent.repeatType == 'None' ||
        parent.repeatEndDate == null ||
        parent.startTime == null ||
        parent.endTime == null) {
      return [];
    }

    final anchors = RepeatUtils.generateOccurrences(
      start: parent.startTime!,
      repeatType: parent.repeatType,
      repeatEndDate: parent.repeatEndDate,
      repeatInterval: parent.repeatInterval,
      repeatUnit: parent.repeatUnit,
      repeatDaysOfWeek: parent.repeatDaysOfWeek,
    );

    if (anchors.length <= 1) {
      return [];
    }

    final duration = parent.endTime!.difference(parent.startTime!);
    final clones = <Event>[];

    for (final start in anchors.skip(1)) {
      final clone = parent.copyWith(
        id: null,
        startTime: start,
        endTime: start.add(duration),
        repeatType: null,
        repeatEndDate: null,
        repeatInterval: null,
        repeatUnit: null,
        repeatDaysOfWeek: null,
        parentEventId: parent.id,
      );
      final cloneId = await db.insert(table, clone.toMap());
      clones.add(clone.copyWith(id: cloneId));
    }

    return clones;
  }
}
