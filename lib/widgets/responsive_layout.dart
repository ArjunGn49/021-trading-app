import 'package:flutter/material.dart';

enum ScreenSizeClass { compact, medium, expanded }

class ResponsiveLayout {
  static ScreenSizeClass ofWidth(double width) {
    if (width >= 1024) return ScreenSizeClass.expanded;
    if (width >= 680) return ScreenSizeClass.medium;
    return ScreenSizeClass.compact;
  }

  static int gridColumns(double width) {
    if (width >= 1080) return 3;
    if (width >= 680) return 2;
    return 1;
  }

  static double horizontalPadding(double width) {
    if (width >= 1024) return 28;
    if (width >= 680) return 24;
    return 20;
  }
}

/// Fills the full available width of the screen/pane while allowing child screens
/// to adapt padding and layout based on live constraints.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;

  const ResponsiveCenter({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, child: child);
  }
}
