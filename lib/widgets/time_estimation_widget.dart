import 'package:flutter/material.dart';

enum TimeRange {
  lessThan15m,
  between15And45m,
  between45mAnd2h,
  between2hAnd6h,
  moreThan6h,
}

/// A reusable widget for selecting estimated time
/// Can be embedded in forms for task creation/editing
class TimeEstimationWidget extends StatefulWidget {
  final int? initialMinutes;
  final ValueChanged<int?> onTimeChanged;
  final String label;

  const TimeEstimationWidget({
    super.key,
    this.initialMinutes,
    required this.onTimeChanged,
    this.label = 'Estimated time to complete (optional)',
  });

  @override
  State<TimeEstimationWidget> createState() => _TimeEstimationWidgetState();
}

class _TimeEstimationWidgetState extends State<TimeEstimationWidget> {
  bool _isExpanded = false;
  double _sliderValue = 0.0;
  int? _selectedMinutes;

  @override
  void initState() {
    super.initState();
    // Initialize slider value from initial minutes if provided
    if (widget.initialMinutes != null) {
      _sliderValue = _getSliderValueFromMinutes(widget.initialMinutes!);
      _selectedMinutes = widget.initialMinutes;
      _isExpanded = true; // Auto-expand if there's an initial value
    }
  }

  @override
  void didUpdateWidget(TimeEstimationWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMinutes != oldWidget.initialMinutes) {
      setState(() {
        if (widget.initialMinutes != null) {
          _sliderValue = _getSliderValueFromMinutes(widget.initialMinutes!);
          _selectedMinutes = widget.initialMinutes;
        } else {
          _sliderValue = 0.0;
          _selectedMinutes = null;
        }
      });
    }
  }

  double _getSliderValueFromMinutes(int minutes) {
    // Map minutes back to slider position (0-4)
    if (minutes <= 15) return 0.0;
    if (minutes <= 45) return 1.0;
    if (minutes <= 120) return 2.0; // 2 hours
    if (minutes <= 360) return 3.0; // 6 hours
    return 4.0;
  }

  int _getMinutesFromSliderValue(double value) {
    final index = value.round();
    final range = TimeRange.values[index];
    switch (range) {
      case TimeRange.lessThan15m:
        return 10; // midpoint
      case TimeRange.between15And45m:
        return 30; // midpoint
      case TimeRange.between45mAnd2h:
        return 75; // midpoint
      case TimeRange.between2hAnd6h:
        return 240; // 4 hours
      case TimeRange.moreThan6h:
        return 420; // 7 hours
    }
  }

  String _getRangeLabel(int index) {
    final range = TimeRange.values[index];
    switch (range) {
      case TimeRange.lessThan15m:
        return '<15m';
      case TimeRange.between15And45m:
        return '15-45m';
      case TimeRange.between45mAnd2h:
        return '45m-2h';
      case TimeRange.between2hAnd6h:
        return '2h-6h';
      case TimeRange.moreThan6h:
        return '6h+';
    }
  }

  String? get _savedRangeLabel {
    if (_selectedMinutes == null) return null;
    final sliderValue = _getSliderValueFromMinutes(_selectedMinutes!);
    return _getRangeLabel(sliderValue.round());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
              if (_isExpanded && _selectedMinutes == null) {
                _selectedMinutes = _getMinutesFromSliderValue(_sliderValue);
              }
            });
            if (!_isExpanded) {
              // Shrink focus when collapsing so the slider stops intercepting gestures
              FocusScope.of(context).unfocus();
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              children: [
                Icon(
                  _isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.grey[700],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[800],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!_isExpanded && _savedRangeLabel != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    _savedRangeLabel!,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_isExpanded) ...[
          const SizedBox(height: 8),
          _buildSlider(),
          if (_selectedMinutes != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _handleClearSelection,
                child: const Text('Remove estimate'),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildSlider() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: Colors.black,
              inactiveTrackColor: Colors.grey[300],
              thumbColor: Colors.black,
              overlayColor: Colors.black.withValues(alpha: 0.2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              trackHeight: 3,
              tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 3),
              activeTickMarkColor: Colors.white,
              inactiveTickMarkColor: Colors.grey[400],
            ),
            child: Slider(
              value: _sliderValue,
              min: 0,
              max: 4,
              divisions: 4,
              onChanged: (value) {
                final minutes = _getMinutesFromSliderValue(value);
                setState(() {
                  _sliderValue = value;
                  _selectedMinutes = minutes;
                });
                widget.onTimeChanged(minutes);
              },
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Labels - with flexible text to avoid overflow
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              return Flexible(
                child: Text(
                  _getRangeLabel(index),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: _sliderValue.round() == index
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: _sliderValue.round() == index
                        ? Colors.black
                        : Colors.grey[600],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  void _handleClearSelection() {
    setState(() {
      _selectedMinutes = null;
      _sliderValue = 0.0;
    });
    widget.onTimeChanged(null);
  }
}
