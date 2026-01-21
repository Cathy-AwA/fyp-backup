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
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8), // Reduced padding
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8), // Reduced padding
      title: Text(
        widget.isSection ? 'Move Section To' : 'Move Task To',
        style: const TextStyle(fontSize: 16), // Smaller title
      ),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.8, // Responsive width
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select destination:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13), // Smaller font
              ),
              const SizedBox(height: 8), // Reduced spacing
              const Text(
                'List:',
                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12), // Smaller font
              ),
              const SizedBox(height: 6), // Reduced spacing
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  children: widget.lists.map((listName) {
                    final isCurrentList = listName == widget.currentList;

                    return RadioListTile<String>(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), // Reduced padding
                      dense: true,
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              listName,
                              style: const TextStyle(fontSize: 12), // Smaller font
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCurrentList)
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Text(
                                'Current',
                                style: TextStyle(fontSize: 9, color: Colors.blue),
                              ),
                            ),
                        ],
                      ),
                      value: listName,
                      groupValue: _selectedList,
                      activeColor: const Color.fromARGB(255, 67, 195, 144),
                      visualDensity: VisualDensity.compact,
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
                const SizedBox(height: 10), // Reduced spacing
                const Text(
                  'Section:',
                  style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12), // Smaller font
                ),
                const SizedBox(height: 6), // Reduced spacing
                if (_availableSections.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(10), // Reduced padding
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Center(
                      child: Text(
                        'No sections in this list',
                        style: TextStyle(color: Colors.black54, fontSize: 11),
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      children: _availableSections.map((sectionName) {
                        final isCurrentSection =
                            sectionName == widget.currentSection &&
                            _selectedList == widget.currentList;

                        return RadioListTile<String>(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0), // Reduced padding
                          dense: true,
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  sectionName,
                                  style: const TextStyle(fontSize: 12), // Smaller font
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isCurrentSection)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade100,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: const Text(
                                    'Current',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          value: sectionName,
                          groupValue: _selectedSection,
                          activeColor: const Color.fromARGB(255, 67, 195, 144),
                          visualDensity: VisualDensity.compact,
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
                const SizedBox(height: 8), // Reduced spacing
                Container(
                  padding: const EdgeInsets.all(8), // Reduced padding
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                           size: 16, // Smaller icon
                           color: Colors.orange.shade700),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'All tasks in this section will be moved to the selected list.',
                          style: TextStyle(
                            fontSize: 10, // Smaller font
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
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(fontSize: 13)),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(0, 32),
          ),
          child: const Text(
            'Move',
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
