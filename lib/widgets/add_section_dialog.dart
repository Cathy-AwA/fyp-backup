import 'package:flutter/material.dart';

/// Dialog that prompts for a new section name with duplicate guarding.
class AddSectionDialog extends StatefulWidget {
  const AddSectionDialog({
    super.key,
    required this.existingSections,
  });

  final Iterable<String> existingSections;

  @override
  State<AddSectionDialog> createState() => _AddSectionDialogState();
}

class _AddSectionDialogState extends State<AddSectionDialog> {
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
        _errorText = 'Section name cannot be empty.';
      });
      return;
    }

    final exists = widget.existingSections.any(
      (section) => section.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      setState(() {
        _errorText = 'This section already exists.';
      });
      return;
    }

    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create section'),
      content: TextField(
        controller: _controller,
        decoration: InputDecoration(
          labelText: 'Section name',
          hintText: 'FYP',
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

