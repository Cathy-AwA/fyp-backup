import 'package:flutter/material.dart';

class MoveToDialog extends StatefulWidget {
  final Map<String, List<String>> listSections;
  final String currentList;
  final String currentSection;
  final List<String> lists;
  final bool isSection; // true if moving a section, false if moving a task

  const MoveToDialog({
    super.key,
    required this.listSections,
    required this.currentList,
    required this.currentSection,
    required this.lists,
    this.isSection = false,
  });

  @override
  State<MoveToDialog> createState() => _MoveToDialogState();
}

class _MoveToDialogState extends State<MoveToDialog> {
  late String _selectedList;
  String? _selectedSection;

  @override
  void initState() {
    super.initState();
    _selectedList = widget.currentList;
    _selectedSection = widget.isSection ? null : widget.currentSection;
  }

  List<String> get _availableSections {
    return widget.listSections[_selectedList] ?? [];
  }

  bool get _canConfirm {
    if (widget.isSection) {
      // Moving a section: can only move to a different list
      return _selectedList != widget.currentList;
    } else {
      // Moving a task: must select both list and section, and must be different from current
      if (_selectedSection == null) return false;
      return _selectedList != widget.currentList ||
             _selectedSection != widget.currentSection;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isSection ? 'Move Section To' : 'Move Task To'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select destination:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 12),
            const Text(
              'List:',
              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: widget.lists.map((listName) {
                  final isCurrentList = listName == widget.currentList;

                  return RadioListTile<String>(
                    title: Row(
                      children: [
                        Text(listName),
                        if (isCurrentList)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Current',
                              style: TextStyle(fontSize: 10, color: Colors.blue),
                            ),
                          ),
                      ],
                    ),
                    value: listName,
                    groupValue: _selectedList,
                    activeColor: const Color.fromARGB(255, 67, 195, 144),
                    onChanged: (value) {
                      setState(() {
                        _selectedList = value!;
                        // Reset section selection when list changes
                        if (!widget.isSection) {
                          _selectedSection = null;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ),
            if (!widget.isSection) ...[
              const SizedBox(height: 16),
              const Text(
                'Section:',
                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              ),
              const SizedBox(height: 8),
              if (_availableSections.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text(
                      'No sections in this list',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: _availableSections.map((sectionName) {
                      final isCurrentSection =
                          sectionName == widget.currentSection &&
                          _selectedList == widget.currentList;

                      return RadioListTile<String>(
                        title: Row(
                          children: [
                            Text(sectionName),
                            if (isCurrentSection)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Current',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        value: sectionName,
                        groupValue: _selectedSection,
                        activeColor: const Color.fromARGB(255, 67, 195, 144),
                        onChanged: (value) {
                          setState(() {
                            _selectedSection = value;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
            ],
            if (widget.isSection) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                         size: 20,
                         color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'All tasks in this section will be moved to the selected list.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _canConfirm
              ? () {
                  if (widget.isSection) {
                    Navigator.pop<Map<String, String?>>(context, {
                      'list': _selectedList,
                      'section': _selectedSection,
                    });
                    return;
                  }

                  final selectedSection = _selectedSection;
                  if (selectedSection == null) {
                    return;
                  }

                  Navigator.pop<Map<String, String>>(context, {
                    'list': _selectedList,
                    'section': selectedSection,
                  });
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            disabledBackgroundColor: Colors.grey.shade300,
          ),
          child: const Text(
            'Move',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
