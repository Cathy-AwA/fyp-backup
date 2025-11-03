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
      title: const Text('Create list'),
      content: TextField(
        controller: _controller,
        decoration: InputDecoration(
          labelText: 'List name',
          hintText: 'My new list',
          errorText: _errorText,
        ),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

