import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Slides [appBar] away while the user scrolls [child] downward and brings it
/// back when they scroll up.
///
/// [child] stays on screen, so a search field placed there remains visible.
/// The status-bar strip keeps the app bar color so content does not draw
/// under the system icons.
class HidingAppBar extends StatefulWidget {
  const HidingAppBar({
    Key? key,
    required this.appBar,
    required this.child,
  }) : super(key: key);

  final PreferredSizeWidget appBar;
  final Widget child;

  /// The slot whose height animates between the app bar and zero.
  static const Key collapsingSlotKey = Key('hiding-app-bar-slot');

  @override
  State<HidingAppBar> createState() => _HidingAppBarState();
}

class _HidingAppBarState extends State<HidingAppBar> {
  /// Ignore a tiny nudge so the bar does not vanish from a one-pixel bump.
  static const double _kRevealDistance = 12;

  bool _visible = true;

  /// Last direction the user actually moved. Idle gaps (a wheel tick ending,
  /// a fling settling) keep this so the next tick in the same direction does
  /// not start the distance count over.
  ScrollDirection _gestureDirection = ScrollDirection.idle;
  double _accumulated = 0;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final metrics = notification.metrics;
    if (metrics.maxScrollExtent <= metrics.minScrollExtent) {
      _show();
      return false;
    }

    if (notification is UserScrollNotification) {
      final next = notification.direction;
      if (next == ScrollDirection.idle) {
        if (metrics.pixels <= metrics.minScrollExtent) {
          _accumulated = 0;
          _gestureDirection = ScrollDirection.idle;
          _show();
        }
        return false;
      }
      if (_gestureDirection != next) {
        _accumulated = 0;
        _gestureDirection = next;
      }
      return false;
    }

    if (notification is! ScrollUpdateNotification) {
      return false;
    }

    final atTop = metrics.pixels <= metrics.minScrollExtent;
    if (atTop && _gestureDirection != ScrollDirection.reverse) {
      _accumulated = 0;
      _show();
      return false;
    }
    if (_gestureDirection == ScrollDirection.idle) {
      return false;
    }

    final delta = notification.scrollDelta ?? 0;
    final scrollingDown = _gestureDirection == ScrollDirection.reverse;
    if (scrollingDown && delta > 0) {
      _accumulated += delta;
    } else if (!scrollingDown && delta < 0) {
      _accumulated += delta;
    } else {
      return false;
    }

    if (_accumulated >= _kRevealDistance) {
      _hide();
    } else if (_accumulated <= -_kRevealDistance) {
      _show();
    }
    return false;
  }

  void _show() => _setVisible(true);

  void _hide() => _setVisible(false);

  void _setVisible(bool visible) {
    if (_visible == visible || !mounted) {
      return;
    }
    setState(() {
      _visible = visible;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background =
        theme.appBarTheme.backgroundColor ?? theme.colorScheme.primary;
    final overlay =
        theme.appBarTheme.systemOverlayStyle ?? _statusBarStyle(background);
    final topInset = MediaQuery.paddingOf(context).top;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: ColoredBox(
            color: background,
            child: SizedBox(height: topInset),
          ),
        ),
        ClipRect(
          key: HidingAppBar.collapsingSlotKey,
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: SizedBox(
              height: widget.appBar.preferredSize.height,
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.appBar,
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: widget.child,
            ),
          ),
        ),
      ],
    );
  }

  SystemUiOverlayStyle _statusBarStyle(Color background) {
    final brightness = ThemeData.estimateBrightnessForColor(background);
    final base = brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return base.copyWith(statusBarColor: background);
  }
}
