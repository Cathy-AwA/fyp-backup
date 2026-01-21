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
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;
    final fontSize = isSmallScreen ? 11.0 : 13.0;
    final iconSize = isSmallScreen ? 16.0 : 20.0;

    final baseStyle = ElevatedButton.styleFrom(
      backgroundColor: AppUtils.primaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    final activeStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppUtils.primaryColor,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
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
              child: ElevatedButton(
                onPressed: onQuickInputTap,
                style: currentPage == NavigationPage.quickInput
                    ? activeStyle
                    : baseStyle,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lightbulb_outline, size: iconSize),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Quick Input',
                        style: TextStyle(fontSize: fontSize),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: onViewEventsTap,
                style: currentPage == NavigationPage.viewEvents
                    ? activeStyle
                    : baseStyle,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event, size: iconSize),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'View Events',
                        style: TextStyle(fontSize: fontSize),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: onViewTasksTap,
                style:
                    currentPage == NavigationPage.viewTasks ? activeStyle : baseStyle,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.menu_book_outlined, size: iconSize),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'View Tasks',
                        style: TextStyle(fontSize: fontSize),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
