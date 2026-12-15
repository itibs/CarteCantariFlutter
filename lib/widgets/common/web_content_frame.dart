import 'package:flutter/material.dart';

/// Maximum content width on the web build so the app stays centered and
/// readable instead of stretching across the full width of large monitors.
/// This is a *logical* pixel cap, so browser zoom still enlarges the content:
/// zooming in shrinks the logical viewport, letting the column grow to fill it.
const double kMaxWebContentWidth = 720;

/// Remembers whether the navigator's top route is a popup that closes when
/// the user taps outside it.
class DismissiblePopupObserver extends NavigatorObserver {
  bool _topIsDismissiblePopup = false;

  /// Pops [navigator] when its top route is a dismissible popup.
  void dismissIfPopup(NavigatorState? navigator) {
    if (navigator == null || !_topIsDismissiblePopup) return;
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sync(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sync(previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _sync(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _sync(newRoute);
  }

  void _sync(Route<dynamic>? route) {
    _topIsDismissiblePopup = route is PopupRoute && route.barrierDismissible;
  }
}

/// Centers [child] in a capped column on wide windows, with a gutter on each
/// side. Taps on that gutter call [onGutterTap], because popup routes only
/// cover the column and would otherwise stay open.
class WebContentFrame extends StatelessWidget {
  final Widget child;
  final VoidCallback onGutterTap;
  final double maxWidth;

  const WebContentFrame({
    Key? key,
    required this.child,
    required this.onGutterTap,
    this.maxWidth = kMaxWebContentWidth,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // No gutter to show on narrow windows; return the content untouched so
        // small/mobile-sized browser windows behave normally.
        if (constraints.maxWidth <= maxWidth) return child;

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        // A gutter color that contrasts with the page so the centered column
        // stands out as a distinct surface.
        final gutterColor = isDark
            ? Color.alphaBlend(
                Colors.black.withValues(alpha: 0.35),
                theme.scaffoldBackgroundColor,
              )
            : Color.alphaBlend(
                Colors.black.withValues(alpha: 0.06),
                theme.scaffoldBackgroundColor,
              );

        final borderColor =
            theme.dividerColor.withValues(alpha: isDark ? 0.6 : 0.4);

        // A dark drop shadow is invisible against a dark gutter, so in dark
        // mode we use a subtle light glow that separates the (lighter) page
        // from the (darker) gutter; in light mode a normal soft drop shadow.
        final shadowColor = isDark
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.black.withValues(alpha: 0.15);

        return ColoredBox(
          color: gutterColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => onGutterTap(),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      border: Border.symmetric(
                        vertical: BorderSide(color: borderColor),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 24,
                          spreadRadius: isDark ? 1 : 0,
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
