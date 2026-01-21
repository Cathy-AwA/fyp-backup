import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

enum TimeRange {
  lessThan15m,
  between15And45m,
  between45mAnd2h,
  between2hAnd6h,
  moreThan6h,
}

/// Result from the time tracking dialog
/// - If cancelled is true, the user dismissed the dialog (task should not be completed)
/// - If cancelled is false and minutes is null, user clicked Skip (auto-calculate time)
/// - If cancelled is false and minutes is set, user selected a time range
class TimeTrackingResult {
  final bool cancelled;
  final int? minutes;

  TimeTrackingResult({required this.cancelled, this.minutes});
}

class TimeTrackingDialog extends StatefulWidget {
  final DateTime taskCreatedAt;

  const TimeTrackingDialog({
    super.key,
    required this.taskCreatedAt,
  });

  @override
  State<TimeTrackingDialog> createState() => _TimeTrackingDialogState();
}

class _TimeTrackingDialogState extends State<TimeTrackingDialog> {
  double _sliderValue = 0.0; // Default to <15m (0-4 index)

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

  String get _currentRangeLabel => _getRangeLabel(_sliderValue.round());

  @override
  Widget build(BuildContext context) {
    // Use smaller dialog size on web
    final dialogChild = Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Time used on this task:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _currentRangeLabel,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 20),
          _buildSlider(),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildButton(
                label: 'Skip',
                onPressed: () {
                  // Return result with null minutes (auto-calculation)
                  Navigator.of(context).pop(
                    TimeTrackingResult(cancelled: false, minutes: null),
                  );
                },
                isPrimary: false,
              ),
              _buildButton(
                label: 'Confirm',
                onPressed: () {
                  // Return result with selected time in minutes
                  Navigator.of(context).pop(
                    TimeTrackingResult(
                      cancelled: false,
                      minutes: _getMinutesFromSliderValue(_sliderValue),
                    ),
                  );
                },
                isPrimary: true,
              ),
            ],
          ),
        ],
      ),
    );

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: kIsWeb
          ? ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 400,
                maxHeight: 350,
              ),
              child: dialogChild,
            )
          : dialogChild,
    );
  }

  Widget _buildSlider() {
    return Column(
      children: [
        SliderTheme(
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
              setState(() {
                _sliderValue = value;
              });
            },
          ),
        ),
        const SizedBox(height: 4),
        // Labels
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              return Text(
                _getRangeLabel(index),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: _sliderValue.round() == index
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: _sliderValue.round() == index
                      ? Colors.black
                      : Colors.grey[600],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildButton({
    required String label,
    required VoidCallback? onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      width: 100,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? Colors.black : Colors.grey[300],
          foregroundColor: isPrimary ? Colors.white : Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
