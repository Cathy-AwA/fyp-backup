import 'package:flutter/material.dart';

class UndoSnackbar {
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _currentSnackbar;
  static ScaffoldMessengerState? _currentMessenger;

  /// Shows an undo snackbar with a message and undo button
  /// The snackbar will auto-dismiss when user performs other operations
  static void show({
    required BuildContext context,
    required String message,
    required VoidCallback onUndo,
    Duration duration = const Duration(seconds: 4),
  }) {
    // Hide any existing undo snackbar first
    hide();

    final messenger = ScaffoldMessenger.of(context);
    _currentMessenger = messenger;

    _currentSnackbar = messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 15),
              ),
            ),
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                _currentSnackbar = null;
                _currentMessenger = null;
                onUndo();
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'Undo',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        duration: duration,
        backgroundColor: Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );

    // Clear the reference when snackbar is dismissed
    _currentSnackbar?.closed.then((_) {
      _currentSnackbar = null;
      _currentMessenger = null;
    });
  }

  /// Hides the current undo snackbar if one is showing
  static void hide() {
    if (_currentSnackbar != null && _currentMessenger != null) {
      _currentMessenger!.hideCurrentSnackBar();
      _currentSnackbar = null;
      _currentMessenger = null;
    }
  }
}
