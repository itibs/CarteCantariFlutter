import 'package:flutter/material.dart';

/// Page transitions for the web build.
///
/// Material's zoom transition scales both pages and paints the theme surface
/// in the gap. Inside the centered web column that gap shows up as a
/// flickering frame, so every platform uses a same-size fade instead.
const PageTransitionsTheme webPageTransitionsTheme = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: WebFadePageTransitionsBuilder(),
    TargetPlatform.fuchsia: WebFadePageTransitionsBuilder(),
    TargetPlatform.iOS: WebFadePageTransitionsBuilder(),
    TargetPlatform.linux: WebFadePageTransitionsBuilder(),
    TargetPlatform.macOS: WebFadePageTransitionsBuilder(),
    TargetPlatform.windows: WebFadePageTransitionsBuilder(),
  },
);

/// Fades the incoming page in over the page underneath, which stays still.
class WebFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const WebFadePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _WebFadeTransition(animation: animation, child: child);
  }
}

class _WebFadeTransition extends StatefulWidget {
  const _WebFadeTransition({
    required this.animation,
    required this.child,
  });

  final Animation<double> animation;
  final Widget child;

  @override
  State<_WebFadeTransition> createState() => _WebFadeTransitionState();
}

class _WebFadeTransitionState extends State<_WebFadeTransition> {
  late CurvedAnimation _opacity;

  @override
  void initState() {
    super.initState();
    _opacity = _curve(widget.animation);
  }

  @override
  void didUpdateWidget(_WebFadeTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _opacity.dispose();
      _opacity = _curve(widget.animation);
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  CurvedAnimation _curve(Animation<double> animation) {
    return CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _opacity, child: widget.child);
  }
}
