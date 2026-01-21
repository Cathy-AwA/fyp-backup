import 'package:flutter/material.dart';

/// Utility class for common formatting and color calculations
class AppUtils {
  // Private constructor to prevent instantiation
  AppUtils._();

  /// Formats a DateTime to the standard format used across the app
  /// Format: YYYY/MM/DD HH:MM
  static String formatDateTime(DateTime value) {
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')} '
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  /// Returns the color associated with a task's priority level
  static Color priorityColor(String? priority) {
    if (priority == null) return Colors.grey;

    switch (priority) {
      case 'P1':
        return Colors.red;
      case 'P2':
        return Colors.orange;
      case 'P3':
        return Colors.blue;
      case 'P4':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  /// Returns the color associated with an event's status
  static Color eventStatusColor(String status) {
    switch (status) {
      case 'Completed':
      case 'Done':
        return Colors.green;
      case 'Ongoing':
        return Colors.blue;
      case 'Missed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// Returns the color for event deadline display based on urgency
  static Color eventDeadlineColor(DateTime? deadline) {
    if (deadline == null) return Colors.black54;

    final now = DateTime.now();
    final diff = deadline.difference(now).inHours;

    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  /// Returns the color for task deadline text based on urgency
  static Color taskDeadlineColor(DateTime? deadline) {
    if (deadline == null) return Colors.black54;

    final now = DateTime.now();
    final diff = deadline.difference(now).inHours;

    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  /// Calculates and formats the time remaining until a deadline
  static String getTimeRemaining(DateTime deadline) {
    final now = DateTime.now();
    final diff = deadline.difference(now);

    if (diff.isNegative) return 'Passed';

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return '$days day${days > 1 ? 's' : ''} ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '$hours hour${hours > 1 ? 's' : ''} ${minutes}m';
    } else {
      return '$minutes minute${minutes > 1 ? 's' : ''}';
    }
  }

  /// App's primary color used across all pages
  static const Color primaryColor = Color.fromARGB(255, 67, 195, 144);
}
