import 'package:flutter/material.dart';

/// Breakpoints and layout helpers so the app scales cleanly as a real website
/// on desktop/tablet browsers while preserving its native mobile layout.
class ResponsiveLayout {
  static bool isWide(double width) => width >= 840;

  static int productGridColumns(double width) {
    if (width >= 1150) return 5;
    if (width >= 900) return 4;
    if (width >= 600) return 3;
    return 2;
  }

  static double productAspectRatio(double width) {
    if (width >= 900) return 0.76;
    if (width >= 600) return 0.72;
    return 0.65;
  }

  static double carouselHeight(double width) {
    if (width >= 1000) return 290;
    if (width >= 600) return 240;
    return 185;
  }
}

/// Centers content with a clean max width on wide web/desktop screens.
class WebContentWrapper extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const WebContentWrapper({
    super.key,
    required this.child,
    this.maxWidth = 1240,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
