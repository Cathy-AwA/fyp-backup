import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _ShortcutType { priority, date, section }

class _ShortcutSession {
  _ShortcutSession({required this.type, required this.startIndex});

  final _ShortcutType type;
  final int startIndex;
  String query = '';
}

class _ShortcutMenuOption {
  const _ShortcutMenuOption({
    required this.label,
    required this.onSelected,
    required this.icon,
    required this.iconColor,
    this.subtitle,
    this.isCreateAction = false,
  });

  final String label;
  final VoidCallback onSelected;
  final IconData icon;
  final Color iconColor;
  final String? subtitle;
  final bool isCreateAction;
}

class ShortcutTextField extends StatefulWidget {
  final TextEditingController controller;
  final Function(String)? onChanged;
  final List<String> availableSections;
  final Function(String priority)? onPrioritySelected;
  final Function(DateTime date)? onDateSelected;
  final Function(String section)? onSectionSelected;
  final InputDecoration? decoration;
  final void Function(String)? onSubmitted;
  final int? maxLines;
  final TextCapitalization textCapitalization;
  final bool showQuickButtons;

  const ShortcutTextField({
    super.key,
    required this.controller,
    this.onChanged,
    required this.availableSections,
    this.onPrioritySelected,
    this.onDateSelected,
    this.onSectionSelected,
    this.decoration,
    this.onSubmitted,
    this.maxLines,
    this.textCapitalization = TextCapitalization.sentences,
    this.showQuickButtons = true,
  });

  @override
  State<ShortcutTextField> createState() => _ShortcutTextFieldState();
}

class _ShortcutTextFieldState extends State<ShortcutTextField> {
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _menuScrollController = ScrollController();
  _ShortcutSession? _currentSession;
  List<_ShortcutMenuOption> _currentOptions = const [];
  int _highlightedOptionIndex = -1;

  static const double _menuItemHeight = 52;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_handleFocusChange);
    _focusNode.onKeyEvent = _handleKeyEvent;
  }

  @override
  void didUpdateWidget(covariant ShortcutTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentSession?.type == _ShortcutType.section &&
        !listEquals(oldWidget.availableSections, widget.availableSections)) {
      _refreshMenuOptions(resetHighlight: false);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.onKeyEvent = null;
    _focusNode.dispose();
    _menuScrollController.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    final selection = widget.controller.selection;
    final cursorPosition = selection.baseOffset;

    if (cursorPosition < 0) {
      widget.onChanged?.call(text);
      return;
    }

    final session = _currentSession;
    if (session != null) {
      if (_shouldTerminateSession(text, selection)) {
        _closeShortcutMenu();
      } else {
        final lowerBound = math.min(session.startIndex + 1, text.length);
        final upperBound = math.min(cursorPosition, text.length);
        final rawSegment = lowerBound < upperBound
            ? text.substring(lowerBound, upperBound)
            : '';
        final query = session.type == _ShortcutType.priority
            ? rawSegment.trim()
            : rawSegment.trimLeft();

        if (session.query != query) {
          session.query = query;
          _refreshMenuOptions(resetHighlight: true);
        } else if (session.type == _ShortcutType.section) {
          // Sections can change externally; ensure we stay in sync.
          _refreshMenuOptions(resetHighlight: false);
        }
      }
    }

    if (_currentSession == null &&
        selection.isCollapsed &&
        cursorPosition > 0 &&
        cursorPosition <= text.length) {
      final triggerChar = text[cursorPosition - 1];
      final type = _typeForTrigger(triggerChar);
      if (type != null) {
        _startShortcutSession(type, cursorPosition - 1);
      }
    }

    widget.onChanged?.call(text);
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _closeShortcutMenu();
    }
  }

  _ShortcutType? _typeForTrigger(String char) {
    switch (char) {
      case '#':
        return _ShortcutType.priority;
      case '@':
        return _ShortcutType.date;
      case '/':
        return _ShortcutType.section;
      default:
        return null;
    }
  }

  bool _shouldTerminateSession(String text, TextSelection selection) {
    final session = _currentSession;
    if (session == null) return true;

    if (!selection.isCollapsed) return true;
    if (session.startIndex < 0 || session.startIndex >= text.length) {
      return true;
    }
    if (_typeForTrigger(text[session.startIndex]) != session.type) {
      return true;
    }

    final cursorPosition = selection.baseOffset;
    if (cursorPosition <= session.startIndex) return true;

    final lowerBound = session.startIndex + 1;
    if (lowerBound > text.length) return true;

    final segment = lowerBound < cursorPosition
        ? text.substring(lowerBound, cursorPosition)
        : '';
    return segment.contains('\n');
  }

  void _startShortcutSession(_ShortcutType type, int startIndex) {
    _removeOverlay();

    final session = _ShortcutSession(type: type, startIndex: startIndex);
    final options = _buildOptionsForSession(session);

    setState(() {
      _currentSession = session;
      _currentOptions = options;
      _highlightedOptionIndex = options.isEmpty ? -1 : 0;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _currentSession != session) return;
      _overlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_overlayEntry!);
    });
  }

  void _refreshMenuOptions({required bool resetHighlight}) {
    final session = _currentSession;
    if (session == null) return;

    final options = _buildOptionsForSession(session);

    setState(() {
      _currentOptions = options;
      if (options.isEmpty) {
        _highlightedOptionIndex = -1;
      } else if (resetHighlight || _highlightedOptionIndex < 0) {
        _highlightedOptionIndex = 0;
      } else {
        _highlightedOptionIndex = math.min(
          _highlightedOptionIndex,
          options.length - 1,
        );
      }
    });

    if (resetHighlight && _menuScrollController.hasClients) {
      _menuScrollController.jumpTo(0);
    }

    _overlayEntry?.markNeedsBuild();
  }

  List<_ShortcutMenuOption> _buildOptionsForSession(_ShortcutSession session) {
    switch (session.type) {
      case _ShortcutType.priority:
        return _buildPriorityOptions(session.query);
      case _ShortcutType.date:
        return _buildDateOptions(session.query);
      case _ShortcutType.section:
        return _buildSectionOptions(session.query);
    }
  }

  List<_ShortcutMenuOption> _buildPriorityOptions(String query) {
    final normalized = query.toLowerCase();
    final priorities = [
      {'label': 'P1', 'desc': 'High priority', 'color': Colors.red},
      {'label': 'P2', 'desc': 'Medium priority', 'color': Colors.orange},
      {'label': 'P3', 'desc': 'Normal priority', 'color': Colors.blue},
      {'label': 'P4', 'desc': 'Low priority', 'color': Colors.grey},
    ];

    Iterable<Map<String, Object>> filtered = priorities;
    if (normalized.isNotEmpty) {
      filtered = priorities.where((priority) {
        final label = (priority['label']! as String).toLowerCase();
        final description = (priority['desc']! as String).toLowerCase();

        if (label.contains(normalized) || description.contains(normalized)) {
          return true;
        }

        if (normalized.length == 1 && int.tryParse(normalized) != null) {
          return label.endsWith(normalized);
        }

        return false;
      });
    }

    return filtered
        .map(
          (priority) => _ShortcutMenuOption(
            label: priority['label']! as String,
            subtitle: priority['desc']! as String,
            icon: Icons.flag,
            iconColor: priority['color']! as Color,
            onSelected: () => _selectPriority(priority['label']! as String),
          ),
        )
        .toList();
  }

  List<_ShortcutMenuOption> _buildDateOptions(String query) {
    final normalized = query.toLowerCase();
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = _dateOnly(now);
    final options = <_ShortcutMenuOption>[];

    void addOption({
      required String label,
      required IconData icon,
      required Color color,
      DateTime? date,
      String? subtitle,
      bool custom = false,
      bool includeAlways = false,
    }) {
      if (!includeAlways &&
          normalized.isNotEmpty &&
          !label.toLowerCase().contains(normalized)) {
        return;
      }

      options.add(
        _ShortcutMenuOption(
          label: label,
          subtitle: subtitle,
          icon: icon,
          iconColor: color,
          onSelected: () {
            if (custom) {
              _showDatePicker();
            } else if (date != null) {
              _selectDate(date, label);
            }
          },
        ),
      );
    }

    final accentColor = theme.colorScheme.primary;

    addOption(
      label: 'Today',
      icon: Icons.today,
      color: accentColor,
      date: today,
    );
    addOption(
      label: 'Tomorrow',
      icon: Icons.calendar_view_day,
      color: accentColor,
      date: today.add(const Duration(days: 1)),
    );
    addOption(
      label: 'In 3 days',
      icon: Icons.event,
      color: accentColor,
      date: today.add(const Duration(days: 3)),
    );
    addOption(
      label: 'Next Monday',
      icon: Icons.event_note,
      color: accentColor,
      subtitle: 'Start your week strong',
      date: _nextWeekday(today, DateTime.monday),
    );
    addOption(
      label: 'Next Friday',
      icon: Icons.celebration,
      color: accentColor,
      subtitle: 'Wrap up by end of week',
      date: _nextWeekday(today, DateTime.friday),
    );
    addOption(
      label: 'This Weekend',
      icon: Icons.weekend,
      color: accentColor,
      subtitle: 'Focus time or recharge',
      date: _upcomingWeekendStart(today),
    );
    addOption(
      label: 'Next Week',
      icon: Icons.calendar_view_week,
      color: accentColor,
      date: today.add(const Duration(days: 7)),
    );
    addOption(
      label: 'Custom date...',
      icon: Icons.date_range,
      color: theme.colorScheme.secondary,
      subtitle: 'Open date picker',
      custom: true,
      includeAlways: true,
    );

    return options;
  }

  List<_ShortcutMenuOption> _buildSectionOptions(String query) {
    final normalized = query.trimLeft();
    final lowerQuery = normalized.toLowerCase();
    final theme = Theme.of(context);

    final matches = widget.availableSections.where((section) {
      if (lowerQuery.isEmpty) return true;
      return section.toLowerCase().contains(lowerQuery);
    }).toList();

    matches.sort((a, b) {
      final aLower = a.toLowerCase();
      final bLower = b.toLowerCase();
      final aStarts = lowerQuery.isNotEmpty && aLower.startsWith(lowerQuery);
      final bStarts = lowerQuery.isNotEmpty && bLower.startsWith(lowerQuery);
      if (aStarts != bStarts) {
        return aStarts ? -1 : 1;
      }
      return aLower.compareTo(bLower);
    });

    final options = <_ShortcutMenuOption>[];
    final hasExactMatch =
        lowerQuery.isNotEmpty &&
        widget.availableSections.any(
          (section) => section.toLowerCase() == lowerQuery,
        );

    if (lowerQuery.isNotEmpty && !hasExactMatch) {
      final sectionName = normalized;
      options.add(
        _ShortcutMenuOption(
          label: 'Create "$sectionName"',
          subtitle: 'Press Enter to add a new section',
          icon: Icons.add,
          iconColor: theme.colorScheme.primary,
          isCreateAction: true,
          onSelected: () => _selectSection(sectionName),
        ),
      );
    }

    options.addAll(
      matches.map(
        (section) => _ShortcutMenuOption(
          label: section,
          subtitle: 'Insert section name',
          icon: Icons.folder,
          iconColor: Colors.orange,
          onSelected: () => _selectSection(section),
        ),
      ),
    );

    return options;
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _nextWeekday(DateTime from, int weekday) {
    final base = _dateOnly(from);
    final delta = (weekday - base.weekday + 7) % 7;
    final daysToAdd = delta == 0 ? 7 : delta;
    return base.add(Duration(days: daysToAdd));
  }

  DateTime _upcomingWeekendStart(DateTime from) {
    final base = _dateOnly(from);
    final delta = (DateTime.saturday - base.weekday + 7) % 7;
    return base.add(Duration(days: delta));
  }

  void _moveHighlight(int delta) {
    if (_currentOptions.isEmpty) return;

    final count = _currentOptions.length;
    int nextIndex;

    if (_highlightedOptionIndex < 0) {
      nextIndex = delta > 0 ? 0 : count - 1;
    } else {
      nextIndex = (_highlightedOptionIndex + delta) % count;
      if (nextIndex < 0) {
        nextIndex += count;
      }
    }

    if (nextIndex == _highlightedOptionIndex) return;

    setState(() {
      _highlightedOptionIndex = nextIndex;
    });
    _overlayEntry?.markNeedsBuild();
    _ensureHighlightedVisible();
  }

  void _ensureHighlightedVisible() {
    if (!_menuScrollController.hasClients) return;
    final index = _highlightedOptionIndex;
    if (index < 0) return;

    final position = _menuScrollController.position;
    final itemTop = index * _menuItemHeight;
    final itemBottom = itemTop + _menuItemHeight;
    final viewportTop = position.pixels;
    final viewportBottom = viewportTop + position.viewportDimension;

    double target = position.pixels;
    if (itemTop < viewportTop) {
      target = itemTop;
    } else if (itemBottom > viewportBottom) {
      target = itemBottom - position.viewportDimension;
    } else {
      return;
    }

    final clampedTarget = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _menuScrollController.animateTo(
      clampedTarget,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
  }

  void _selectHighlightedOption() {
    if (_highlightedOptionIndex < 0 ||
        _highlightedOptionIndex >= _currentOptions.length) {
      return;
    }
    _currentOptions[_highlightedOptionIndex].onSelected();
  }

  void _closeShortcutMenu() {
    _removeOverlay();
    _resetSession();
  }

  void _resetSession() {
    if (_currentSession == null && _currentOptions.isEmpty) return;
    setState(() {
      _currentSession = null;
      _currentOptions = const [];
      _highlightedOptionIndex = -1;
    });
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Color _colorWithOpacity(Color color, double opacity) {
    final double alpha = (color.a * opacity).clamp(0.0, 1.0);
    return color.withValues(alpha: alpha);
  }

  OverlayEntry _createOverlayEntry() {
    final renderBox = context.findRenderObject() as RenderBox?;
    final size = renderBox?.size ?? Size.zero;
    final menuWidth = size.width.clamp(260.0, 420.0);

    return OverlayEntry(
      builder: (overlayContext) {
        final session = _currentSession;
        if (session == null) {
          return const SizedBox.shrink();
        }

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _closeShortcutMenu,
                behavior: HitTestBehavior.translucent,
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              width: menuWidth,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                offset: Offset(0, size.height + 6),
                child: _buildShortcutMenu(session),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildShortcutMenu(_ShortcutSession session) {
    final theme = Theme.of(context);
    final children = <Widget>[_buildMenuHeader(session)];

    if (_currentOptions.isEmpty) {
      children.add(_buildEmptyState(session));
    } else {
      final listHeight = math.min(
        _currentOptions.length * _menuItemHeight,
        280.0,
      );
      children.add(
        SizedBox(
          height: listHeight,
          child: ListView.separated(
            controller: _menuScrollController,
            padding: EdgeInsets.zero,
            physics: const ClampingScrollPhysics(),
            itemCount: _currentOptions.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              thickness: 0.6,
              color: _colorWithOpacity(theme.dividerColor, 0.4),
            ),
            itemBuilder: (context, index) =>
                _buildMenuOption(_currentOptions[index], index),
          ),
        ),
      );
    }

    return Material(
      color: theme.colorScheme.surface,
      elevation: 12,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      shadowColor: _colorWithOpacity(Colors.black, 0.18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildMenuHeader(_ShortcutSession session) {
    final theme = Theme.of(context);

    late final String title;
    late final IconData icon;
    late final Color iconColor;

    switch (session.type) {
      case _ShortcutType.priority:
        title = 'Select Priority';
        icon = Icons.flag;
        iconColor = Colors.redAccent;
        break;
      case _ShortcutType.date:
        title = 'Select Date';
        icon = Icons.calendar_month;
        iconColor = theme.colorScheme.primary;
        break;
      case _ShortcutType.section:
        title = 'Select Section';
        icon = Icons.folder;
        iconColor = Colors.orange;
        break;
    }

    final query = session.query.trim();
    final subtitle = query.isEmpty
        ? 'Type to filter or use arrows + Enter'
        : 'Filtering by "$query"';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _colorWithOpacity(
          theme.colorScheme.surfaceContainerHighest,
          0.7,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _colorWithOpacity(theme.colorScheme.onSurface, 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(_ShortcutSession session) {
    final theme = Theme.of(context);
    final query = session.query.trim();

    late final String title;
    late final String hint;

    switch (session.type) {
      case _ShortcutType.priority:
        title = 'No matching priority';
        hint = 'Try P1, P2, P3 or P4.';
        break;
      case _ShortcutType.date:
        title = 'No matching date';
        hint = 'Try typing today, next week, or pick a custom date.';
        break;
      case _ShortcutType.section:
        if (query.isEmpty) {
          title = 'No sections yet';
          hint = 'Type to create a section or use "/" later.';
        } else {
          title = 'No matches for "$query"';
          hint = 'Press Enter to create a new section.';
        }
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _colorWithOpacity(theme.colorScheme.onSurface, 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuOption(_ShortcutMenuOption option, int index) {
    final theme = Theme.of(context);
    final isHighlighted = index == _highlightedOptionIndex;
    final backgroundColor = isHighlighted
        ? _colorWithOpacity(theme.colorScheme.primary, 0.08)
        : Colors.transparent;

    final titleStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: option.isCreateAction ? FontWeight.w600 : FontWeight.w500,
    );
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(
      color: _colorWithOpacity(theme.colorScheme.onSurface, 0.6),
    );

    return InkWell(
      onTap: option.onSelected,
      child: Container(
        color: backgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(option.icon, size: 18, color: option.iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label, style: titleStyle),
                  if (option.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(option.subtitle!, style: subtitleStyle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectPriority(String priority) {
    final session = _currentSession;
    if (session == null) return;

    _replaceShortcut(session, priority);
    widget.onPrioritySelected?.call(priority);
    _closeShortcutMenu();
  }

  void _selectDate(DateTime date, String label) {
    final session = _currentSession;
    if (session == null) return;

    _replaceShortcut(session, label);
    widget.onDateSelected?.call(date);
    _closeShortcutMenu();
  }

  void _selectSection(String section) {
    final session = _currentSession;
    if (session == null) return;

    final normalized = section.trim();
    _replaceShortcut(session, normalized);
    widget.onSectionSelected?.call(normalized);
    _closeShortcutMenu();
  }

  Future<void> _showDatePicker() async {
    final session = _currentSession;
    if (session == null) return;

    _removeOverlay();

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 5),
    );

    if (!mounted) return;

    if (picked != null) {
      final dateOnly = _dateOnly(picked);
      final formatted = _formatDateLabel(dateOnly);
      _replaceShortcut(session, formatted);
      widget.onDateSelected?.call(dateOnly);
    } else {
      _replaceShortcut(session, '', addTrailingSpace: false);
    }

    _resetSession();
  }

  void _replaceShortcut(
    _ShortcutSession session,
    String replacement, {
    bool addTrailingSpace = true,
  }) {
    final text = widget.controller.text;
    final selection = widget.controller.selection;
    final startIndex = math.max(0, math.min(session.startIndex, text.length));
    final cursorPosition = math.max(
      startIndex + 1,
      math.min(selection.baseOffset, text.length),
    );

    final before = text.substring(0, startIndex);
    final triggerChar = startIndex < text.length ? text[startIndex] : '';
    final after = text.substring(cursorPosition);

    final sanitized = replacement.trim();
    final shouldAddSpace = addTrailingSpace && sanitized.isNotEmpty;

    final buffer = StringBuffer()
      ..write(before)
      ..write(triggerChar)  // Keep the trigger symbol (e.g., #, @, /)
      ..write(sanitized);
    if (shouldAddSpace) {
      buffer.write(' ');
    }
    buffer.write(after);

    final newCursorOffset =
        before.length + triggerChar.length + sanitized.length + (shouldAddSpace ? 1 : 0);

    widget.controller.value = TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: newCursorOffset),
    );
  }

  String _formatDateLabel(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}/$month/$day';
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (_currentSession == null) {
      return KeyEventResult.ignored;
    }

    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _selectHighlightedOption();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape) {
      _closeShortcutMenu();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.tab &&
        !HardwareKeyboard.instance.isShiftPressed &&
        _currentOptions.isNotEmpty) {
      _selectHighlightedOption();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _triggerPriorityShortcut() {
    final text = widget.controller.text;
    final cursorPos = widget.controller.selection.baseOffset;

    // Insert # at cursor position
    final newText = '${text.substring(0, cursorPos)}#${text.substring(cursorPos)}';
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorPos + 1),
    );

    // Focus the text field
    _focusNode.requestFocus();
  }

  void _triggerDateShortcut() {
    final text = widget.controller.text;
    final cursorPos = widget.controller.selection.baseOffset;

    // Insert @ at cursor position
    final newText = '${text.substring(0, cursorPos)}@${text.substring(cursorPos)}';
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorPos + 1),
    );

    // Focus the text field
    _focusNode.requestFocus();
  }

  void _triggerSectionShortcut() {
    final text = widget.controller.text;
    final cursorPos = widget.controller.selection.baseOffset;

    // Insert / at cursor position
    final newText = '${text.substring(0, cursorPos)}/${text.substring(cursorPos)}';
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorPos + 1),
    );

    // Focus the text field
    _focusNode.requestFocus();
  }

  Widget _buildQuickButtons() {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        children: [
          _QuickButton(
            icon: Icons.flag,
            label: 'Priority',
            color: Colors.red,
            onTap: _triggerPriorityShortcut,
          ),
          const SizedBox(width: 8),
          _QuickButton(
            icon: Icons.calendar_today,
            label: 'Date',
            color: theme.colorScheme.primary,
            onTap: _triggerDateShortcut,
          ),
          const SizedBox(width: 8),
          _QuickButton(
            icon: Icons.folder,
            label: 'Section',
            color: Colors.orange,
            onTap: _triggerSectionShortcut,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CompositedTransformTarget(
          link: _layerLink,
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            decoration:
                widget.decoration ??
                const InputDecoration(
                  labelText: 'Title',
                  hintText: 'What do you need to get done?',
                  helperText:
                      'Tips: Use # for priority, @ for date, / for section',
                  helperMaxLines: 2,
                  helperStyle: TextStyle(fontSize: 11, color: Colors.blue),
                ),
            textCapitalization: widget.textCapitalization,
            maxLines: widget.maxLines,
            onSubmitted: widget.onSubmitted,
          ),
        ),
        if (widget.showQuickButtons) _buildQuickButtons(),
      ],
    );
  }
}

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
