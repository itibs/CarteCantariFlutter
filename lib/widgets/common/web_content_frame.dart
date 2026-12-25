import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_overlay_stub.dart'
    if (dart.library.js_interop) 'package:ccc_flutter/projection/projection_overlay_web.dart';
import 'package:flutter/material.dart';

/// Maximum content width on the web build so the app stays centered and
/// readable instead of stretching across the full width of large monitors.
/// This is a *logical* pixel cap, so browser zoom still enlarges the content:
/// zooming in shrinks the logical viewport, letting the column grow to fill it.
const double kMaxWebContentWidth = 720;

/// Width of the menu when it is open beside the page.
const double kWebSideMenuWidth = 304;

/// Width of the icon rail shown while the menu is collapsed.
const double kWebSideMenuRailWidth = 72;

/// Viewports this wide get the menu beside the page. Narrower windows, including
/// a phone-sized browser, keep the menu as a drawer over the page.
const double kWebPinnedMenuMinWidth = 960;

/// True when the web side menu stays beside the page instead of opening as a
/// drawer. [WebMenuScope] is installed only on web, so a wide window alone is
/// not enough.
bool webSideMenuPinned(BuildContext context) {
  return WebMenuScope.maybeOf(context) != null &&
      MediaQuery.sizeOf(context).width >= kWebPinnedMenuMinWidth;
}

/// Column width while the menu is collapsed. Opening the menu grows the column
/// to the left, so this cap stays the collapsed size.
double webFrameContentCap({
  required double viewportWidth,
  required double maxWidth,
  required bool reserveSideMenu,
}) {
  if (reserveSideMenu && viewportWidth >= kWebPinnedMenuMinWidth) {
    return maxWidth + kWebSideMenuRailWidth;
  }
  return maxWidth;
}

/// Open or collapsed state of the web side menu. The frame and the page both
/// read it so the column can grow left without moving the song list.
class WebMenuController extends ChangeNotifier {
  bool expanded = false;

  double get width => expanded ? kWebSideMenuWidth : kWebSideMenuRailWidth;

  void toggle() {
    expanded = !expanded;
    notifyListeners();
  }
}

class WebMenuScope extends InheritedNotifier<WebMenuController> {
  const WebMenuScope({
    Key? key,
    required WebMenuController controller,
    required Widget child,
  }) : super(key: key, notifier: controller, child: child);

  static WebMenuController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WebMenuScope>()?.notifier;
  }
}

/// Puts [menu] beside [page] when [pinned], and returns [page] alone otherwise.
class WebHomeLayout extends StatelessWidget {
  final bool pinned;
  final double menuWidth;
  final Widget menu;
  final Widget page;

  const WebHomeLayout({
    Key? key,
    required this.pinned,
    required this.menu,
    required this.page,
    this.menuWidth = kWebSideMenuWidth,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!pinned) return page;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: menuWidth, child: menu),
        Expanded(child: page),
      ],
    );
  }
}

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
    final menu = WebMenuScope.maybeOf(context);
    final frame = WebContentFrame(
      maxWidth: widget.maxWidth,
      reserveSideMenu: true,
      sideMenuWidth: menu?.width ?? kWebSideMenuRailWidth,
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

Widget _columnChrome({
  required Color color,
  required Color borderColor,
  required Color shadowColor,
  required bool isDark,
  required Widget child,
}) {
  return DecoratedBox(
    decoration: BoxDecoration(
      color: color,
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
  );
}

/// Centers [child] in a capped column on wide windows, with a gutter on each
/// side. Taps on that gutter call [onGutterTap], because popup routes only
/// cover the column and would otherwise stay open.
class WebContentFrame extends StatelessWidget {
  final Widget child;
  final VoidCallback onGutterTap;
  final double maxWidth;
  final bool fullBleed;

  /// When true, wide viewports keep a side menu beside the page.
  final bool reserveSideMenu;

  /// Current menu width. The column grows to the left as this increases.
  final double sideMenuWidth;

  /// Marks the side panels so tests can tell the column from a full-window route.
  static const Key gutterKey = Key('web-content-gutter');

  const WebContentFrame({
    Key? key,
    required this.child,
    required this.onGutterTap,
    this.maxWidth = kMaxWebContentWidth,
    this.fullBleed = false,
    this.reserveSideMenu = false,
    this.sideMenuWidth = kWebSideMenuRailWidth,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (fullBleed) return child;
    return LayoutBuilder(
      builder: (context, constraints) {
        final menuOpen =
            reserveSideMenu && constraints.maxWidth >= kWebPinnedMenuMinWidth;
        final menuWidth = menuOpen
            ? sideMenuWidth.clamp(kWebSideMenuRailWidth, kWebSideMenuWidth)
            : 0.0;
        final cap = menuOpen
            ? maxWidth + menuWidth
            : webFrameContentCap(
                viewportWidth: constraints.maxWidth,
                maxWidth: maxWidth,
                reserveSideMenu: reserveSideMenu,
              );
        // No gutter to show on narrow windows; return the content untouched so
        // small/mobile-sized browser windows behave normally.
        if (constraints.maxWidth <=
            (menuOpen ? maxWidth + kWebSideMenuRailWidth : cap)) {
          return child;
        }
        final collapsedSpan = maxWidth + kWebSideMenuRailWidth;
        var rightGutter =
            menuOpen ? (constraints.maxWidth - collapsedSpan) / 2 : null;
        if (rightGutter != null && rightGutter + cap > constraints.maxWidth) {
          final overflow = rightGutter + cap - constraints.maxWidth;
          rightGutter = rightGutter > overflow ? rightGutter - overflow : 0;
        }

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

        final leftGutter = rightGutter == null
            ? (constraints.maxWidth - cap) / 2
            : constraints.maxWidth - rightGutter - cap;
        final rightGutterWidth = rightGutter ?? leftGutter;

        return ColoredBox(
          key: gutterKey,
          color: gutterColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (rightGutter == null)
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: cap),
                    child: _columnChrome(
                      color: theme.scaffoldBackgroundColor,
                      borderColor: borderColor,
                      shadowColor: shadowColor,
                      isDark: isDark,
                      child: child,
                    ),
                  ),
                )
              else
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: rightGutter,
                  width: cap,
                  child: _columnChrome(
                    color: theme.scaffoldBackgroundColor,
                    borderColor: borderColor,
                    shadowColor: shadowColor,
                    isDark: isDark,
                    child: child,
                  ),
                ),
              // Sit above the column so a margin click still lands here if the
              // centered child ever wins the hit test for the full window.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: leftGutter,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) => onGutterTap(),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: rightGutterWidth,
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
