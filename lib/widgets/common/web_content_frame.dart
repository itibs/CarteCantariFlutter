import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_overlay_stub.dart'
    if (dart.library.js_interop) 'package:ccc_flutter/projection/projection_overlay_web.dart';
import 'package:flutter/material.dart';

/// Maximum content width on the web build so the app stays centered and
/// readable instead of stretching across the full width of large monitors.
/// This is a *logical* pixel cap, so browser zoom still enlarges the content:
/// zooming in shrinks the logical viewport, letting the column grow to fill it.
const double kMaxWebContentWidth = 720;

/// Hosts web projection and closes a dismissible popup when the user taps
/// outside the centered column.
class DismissiblePopupObserver extends NavigatorObserver {
  Song? _projectedSong;
  final List<VoidCallback> _projectionListeners = <VoidCallback>[];

  Song? get projectedSong => _projectedSong;

  void addProjectionListener(VoidCallback listener) {
    _projectionListeners.add(listener);
  }

  void removeProjectionListener(VoidCallback listener) {
    _projectionListeners.remove(listener);
  }

  /// Shows [song] over the app. The navigator stays in the centered column so
  /// its tooltips are not resized, which trips a Flutter overlay assert.
  void openProjection(Song song) {
    _projectedSong = song;
    _notifyProjectionListeners();
  }

  void closeProjection() {
    if (_projectedSong == null) return;
    _projectedSong = null;
    _notifyProjectionListeners();
  }

  void _notifyProjectionListeners() {
    for (final listener in List<VoidCallback>.of(_projectionListeners)) {
      listener();
    }
  }

  /// Pops [navigator] when its top route is a dismissible popup.
  ///
  /// The current route is read from [navigator] at tap time, so a gutter click
  /// still closes the menu if observer callbacks missed the popup.
  void dismissIfPopup(NavigatorState? navigator) {
    if (navigator == null || !navigator.canPop()) return;
    final route = _topRoute(navigator);
    if (route is PopupRoute && route.barrierDismissible) {
      navigator.pop();
    }
  }

  Route<dynamic>? _topRoute(NavigatorState navigator) {
    Route<dynamic>? current;
    navigator.popUntil((route) {
      current = route;
      return true;
    });
    return current;
  }
}

/// Opens the song projector from a page under [WebAppFrame].
class ProjectionControls extends InheritedWidget {
  final ValueChanged<Song> open;

  const ProjectionControls({
    Key? key,
    required this.open,
    required Widget child,
  }) : super(key: key, child: child);

  static ProjectionControls? maybeOf(BuildContext context) {
    return context.findAncestorWidgetOfExactType<ProjectionControls>();
  }

  @override
  bool updateShouldNotify(ProjectionControls oldWidget) => false;
}

/// Web shell around the navigator. Projection is painted over the column so
/// the navigator itself is never resized.
class WebAppFrame extends StatefulWidget {
  final DismissiblePopupObserver observer;
  final VoidCallback onGutterTap;
  final Widget child;
  final double maxWidth;

  const WebAppFrame({
    Key? key,
    required this.observer,
    required this.onGutterTap,
    required this.child,
    this.maxWidth = kMaxWebContentWidth,
  }) : super(key: key);

  @override
  State<WebAppFrame> createState() => _WebAppFrameState();
}

class _WebAppFrameState extends State<WebAppFrame> {
  @override
  void initState() {
    super.initState();
    widget.observer.addProjectionListener(_onProjectionChanged);
  }

  @override
  void didUpdateWidget(WebAppFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.observer != widget.observer) {
      oldWidget.observer.removeProjectionListener(_onProjectionChanged);
      widget.observer.addProjectionListener(_onProjectionChanged);
    }
  }

  @override
  void dispose() {
    widget.observer.removeProjectionListener(_onProjectionChanged);
    super.dispose();
  }

  void _onProjectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final frame = WebContentFrame(
      maxWidth: widget.maxWidth,
      onGutterTap: widget.onGutterTap,
      child: widget.child,
    );
    final projection = buildProjectionLayer(
      song: widget.observer.projectedSong,
      onClose: widget.observer.closeProjection,
    );
    return ProjectionControls(
      open: widget.observer.openProjection,
      child: Stack(
        fit: StackFit.expand,
        children: [
          frame,
          if (projection != null) Positioned.fill(child: projection),
        ],
      ),
    );
  }
}

/// Centers [child] in a capped column on wide windows, with a gutter on each
/// side. Taps on that gutter call [onGutterTap], because popup routes only
/// cover the column and would otherwise stay open.
class WebContentFrame extends StatelessWidget {
  final Widget child;
  final VoidCallback onGutterTap;
  final double maxWidth;
  final bool fullBleed;

  /// Marks the side panels so tests can tell the column from a full-window route.
  static const Key gutterKey = Key('web-content-gutter');

  const WebContentFrame({
    Key? key,
    required this.child,
    required this.onGutterTap,
    this.maxWidth = kMaxWebContentWidth,
    this.fullBleed = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (fullBleed) return child;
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

        final borderColor = theme.dividerColor.withValues(
          alpha: isDark ? 0.6 : 0.4,
        );

        // A dark drop shadow is invisible against a dark gutter, so in dark
        // mode we use a subtle light glow that separates the (lighter) page
        // from the (darker) gutter; in light mode a normal soft drop shadow.
        final shadowColor = isDark
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.black.withValues(alpha: 0.15);

        final gutterWidth = (constraints.maxWidth - maxWidth) / 2;
        return ColoredBox(
          key: gutterKey,
          color: gutterColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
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
              // Sit above the column so a margin click still lands here if the
              // centered child ever wins the hit test for the full window.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: gutterWidth,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) => onGutterTap(),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: gutterWidth,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) => onGutterTap(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
