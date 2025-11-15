import 'package:flutter/material.dart';

enum SectionSortOrder {
  createdTime,
  alphabetical,
}

class SectionSelectorDropdown extends StatefulWidget {
  final List<String> sections;
  final Set<String> selectedSections;
  final SectionSortOrder initialSortOrder;
  final Function(Set<String>, SectionSortOrder) onApply;

  const SectionSelectorDropdown({
    super.key,
    required this.sections,
    required this.selectedSections,
    required this.onApply,
    this.initialSortOrder = SectionSortOrder.createdTime,
  });

  @override
  State<SectionSelectorDropdown> createState() => _SectionSelectorDropdownState();
}

class _SectionSelectorDropdownState extends State<SectionSelectorDropdown> {
  late Set<String> _selectedSections;
  late SectionSortOrder _sortOrder;
  OverlayEntry? _overlayEntry;
  final GlobalKey _buttonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _selectedSections = Set<String>.from(widget.selectedSections);
    _sortOrder = widget.initialSortOrder;
  }

  List<String> get _sortedSections {
    final sections = List<String>.from(widget.sections);
    if (_sortOrder == SectionSortOrder.alphabetical) {
      sections.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }
    return sections;
  }

  bool get _allSelected => _selectedSections.length == widget.sections.length;

  void _toggleSelectAll() {
    setState(() {
      if (_allSelected) {
        _selectedSections.clear();
      } else {
        _selectedSections = Set<String>.from(widget.sections);
      }
    });
  }

  void _showDropdown() {
    final RenderBox? renderBox = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final offset = renderBox.localToGlobal(Offset.zero);

    _overlayEntry = OverlayEntry(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _hideDropdown,
        child: Stack(
          children: [
            Positioned(
              right: 16,
              top: offset.dy + renderBox.size.height + 4,
              width: 160, // Compact width for thinner dropdown
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Sort options
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Sort:',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _sortOrder = SectionSortOrder.createdTime;
                                    });
                                    _updateOverlay();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: _sortOrder == SectionSortOrder.createdTime
                                          ? const Color.fromARGB(255, 67, 195, 144)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(3),
                                      border: Border.all(
                                        color: _sortOrder == SectionSortOrder.createdTime
                                            ? const Color.fromARGB(255, 67, 195, 144)
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.access_time,
                                      size: 12,
                                      color: _sortOrder == SectionSortOrder.createdTime
                                          ? Colors.white
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _sortOrder = SectionSortOrder.alphabetical;
                                    });
                                    _updateOverlay();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: _sortOrder == SectionSortOrder.alphabetical
                                          ? const Color.fromARGB(255, 67, 195, 144)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(3),
                                      border: Border.all(
                                        color: _sortOrder == SectionSortOrder.alphabetical
                                            ? const Color.fromARGB(255, 67, 195, 144)
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.sort_by_alpha,
                                      size: 12,
                                      color: _sortOrder == SectionSortOrder.alphabetical
                                          ? Colors.white
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Section list - limited height to show max 6 items
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 200, // Compact height
                        ),
                        child: _sortedSections.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: Center(
                                  child: Text(
                                    'No sections',
                                    style: TextStyle(color: Colors.black54, fontSize: 11),
                                  ),
                                ),
                              )
                            : ListView(
                                shrinkWrap: true,
                                children: [
                                  // Select All option at the top
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      border: Border(
                                        bottom: BorderSide(color: Colors.grey.shade300, width: 1),
                                      ),
                                    ),
                                    child: CheckboxListTile(
                                      dense: true,
                                      visualDensity: const VisualDensity(horizontal: 0, vertical: -4),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                                      title: Text(
                                        'Select all',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue.shade900,
                                          fontSize: 11,
                                        ),
                                      ),
                                      value: _allSelected,
                                      activeColor: const Color.fromARGB(255, 67, 195, 144),
                                      onChanged: (_) {
                                        _toggleSelectAll();
                                        _updateOverlay();
                                      },
                                      controlAffinity: ListTileControlAffinity.leading,
                                    ),
                                  ),
                                  // Individual sections
                                  ..._sortedSections.map((section) {
                                    final isSelected = _selectedSections.contains(section);
                                    return CheckboxListTile(
                                      dense: true,
                                      visualDensity: const VisualDensity(horizontal: 0, vertical: -4),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                                      title: Text(
                                        section,
                                        style: const TextStyle(fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      value: isSelected,
                                      activeColor: const Color.fromARGB(255, 67, 195, 144),
                                      onChanged: (bool? value) {
                                        setState(() {
                                          if (value == true) {
                                            _selectedSections.add(section);
                                          } else {
                                            _selectedSections.remove(section);
                                          }
                                        });
                                        _updateOverlay();
                                      },
                                      controlAffinity: ListTileControlAffinity.leading,
                                    );
                                  }),
                                ],
                              ),
                      ),
                      // Action buttons
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _hideDropdown,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: Colors.grey.shade700, fontSize: 10),
                              ),
                            ),
                            const SizedBox(width: 4),
                            ElevatedButton(
                              onPressed: () {
                                widget.onApply(_selectedSections, _sortOrder);
                                _hideDropdown();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Apply',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _updateOverlay() {
    _overlayEntry?.markNeedsBuild();
  }

  void _hideDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _hideDropdown();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: _buttonKey,
      onPressed: _showDropdown,
      icon: Icon(
        Icons.filter_list,
        color: _selectedSections.isEmpty
            ? Colors.grey.shade600
            : const Color.fromARGB(255, 67, 195, 144),
      ),
      iconSize: 24,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      style: IconButton.styleFrom(
        backgroundColor: _selectedSections.isEmpty
            ? Colors.grey.shade100
            : const Color.fromARGB(255, 67, 195, 144).withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: _selectedSections.isEmpty
                ? Colors.grey.shade400
                : const Color.fromARGB(255, 67, 195, 144),
          ),
        ),
        padding: const EdgeInsets.all(8),
      ),
    );
  }
}

// Keep the old dialog class for compatibility (will be removed)
class SectionSelectorDialog extends StatelessWidget {
  final List<String> sections;
  final Set<String> selectedSections;
  final SectionSortOrder initialSortOrder;

  const SectionSelectorDialog({
    super.key,
    required this.sections,
    required this.selectedSections,
    this.initialSortOrder = SectionSortOrder.createdTime,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
