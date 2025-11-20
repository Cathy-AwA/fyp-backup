import 'package:flutter/material.dart';

/// Dialog that prompts the user to create a new list name with validation.
class AddListDialog extends StatefulWidget {
  const AddListDialog({
    super.key,
    required this.existingLists,
  });

  /// Already defined list names; used to prevent duplicates.
  final Iterable<String> existingLists;

  @override
  State<AddListDialog> createState() => _AddListDialogState();
}

class _AddListDialogState extends State<AddListDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _errorText = 'List name cannot be empty.';
      });
      return;
    }

    final exists = widget.existingLists.any(
      (name) => name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      setState(() {
        _errorText = 'This list already exists. Choose a different name.';
      });
      return;
    }

    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8), // Reduced padding
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8), // Reduced padding
      title: const Text('Create list', style: TextStyle(fontSize: 16)), // Smaller title
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.7, // Responsive width
        child: TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: 'List name',
            labelStyle: const TextStyle(fontSize: 13), // Smaller label
            hintText: 'My new list',
            hintStyle: const TextStyle(fontSize: 13),
            errorText: _errorText,
            errorStyle: const TextStyle(fontSize: 11),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), // Reduced padding
            isDense: true,
          ),
          style: const TextStyle(fontSize: 13), // Smaller text
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() {
                _errorText = null;
              });
            }
          },
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(fontSize: 13)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
          ),
          onPressed: _submit,
          child: const Text('Add', style: TextStyle(fontSize: 13)),
        ),
      ],
    );
  }
}

