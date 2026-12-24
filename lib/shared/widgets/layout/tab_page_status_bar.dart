import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';

/// Puts white behind the status bar once the dark header of a tab page has
/// scrolled away, so the content never runs under the clock.
class TabPageStatusBar extends StatefulWidget {
  /// Scroll distance after which the header is gone.
  final double headerExtent;
  final Widget child;

  const TabPageStatusBar({super.key, required this.headerExtent, required this.child});

  @override
  State<TabPageStatusBar> createState() => _TabPageStatusBarState();
}

class _TabPageStatusBarState extends State<TabPageStatusBar> {
  bool _covered = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      final covered = notification.metrics.pixels > widget.headerExtent;
      if (covered != _covered) setState(() => _covered = covered);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.child,
          if (_covered)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top,
              child: const AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.dark,
                child: ColoredBox(color: AppColors.surface),
              ),
            ),
        ],
      ),
    );
  }
}
