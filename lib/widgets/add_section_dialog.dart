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
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8), // Reduced padding
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8), // Reduced padding
      title: const Text('Create section', style: TextStyle(fontSize: 16)), // Smaller title
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.7, // Responsive width
        child: TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: 'Section name',
            labelStyle: const TextStyle(fontSize: 13), // Smaller label
            hintText: 'FYP',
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

