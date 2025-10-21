import 'package:flutter/material.dart';
import '../utils/app_utils.dart';

/// Enumeration for the different pages in the bottom navigation
enum NavigationPage {
  quickInput,
  viewEvents,
  viewTasks,
}

/// Reusable bottom navigation bar used across multiple pages
class AppBottomNavigationBar extends StatelessWidget {
  final NavigationPage currentPage;
  final VoidCallback? onQuickInputTap;
  final VoidCallback? onViewEventsTap;
  final VoidCallback? onViewTasksTap;

  const AppBottomNavigationBar({
    super.key,
    required this.currentPage,
    this.onQuickInputTap,
    this.onViewEventsTap,
    this.onViewTasksTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = ElevatedButton.styleFrom(
      backgroundColor: AppUtils.primaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    final activeStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppUtils.primaryColor,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: AppUtils.primaryColor.withValues(alpha: 0.6)),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onQuickInputTap,
                style: currentPage == NavigationPage.quickInput
                    ? activeStyle
                    : baseStyle,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Quick Input'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onViewEventsTap,
                style: currentPage == NavigationPage.viewEvents
                    ? activeStyle
                    : baseStyle,
                icon: const Icon(Icons.event),
                label: const Text('View Events'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onViewTasksTap,
                style:
                    currentPage == NavigationPage.viewTasks ? activeStyle : baseStyle,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('View Tasks'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
