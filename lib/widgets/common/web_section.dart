import 'package:ccc_flutter/widgets/common/web_content_frame.dart';
import 'package:flutter/material.dart';

/// The wide-web sections shown in the side rail.
enum WebSection { songs, history, categories, lists }

/// Lets a page under the side rail jump back to the song list.
class WebSectionNavigation extends InheritedWidget {
  final WebSection selected;
  final ValueChanged<WebSection> select;

  const WebSectionNavigation({
    Key? key,
    required this.selected,
    required this.select,
    required Widget child,
  }) : super(key: key, child: child);

  static WebSectionNavigation? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WebSectionNavigation>();
  }

  /// Opens the song list. Screens pushed from the phone menu still pop home.
  static void goHome(BuildContext context) {
    final navigation = maybeOf(context);
    if (navigation != null) {
      navigation.select(WebSection.songs);
      return;
    }
    Navigator.popUntil(context, ModalRoute.withName('/'));
  }

  @override
  bool updateShouldNotify(WebSectionNavigation oldWidget) {
    return selected != oldWidget.selected;
  }
}

/// App-bar home action. Hidden while the side menu is pinned, because that
/// menu already opens the song list.
class AppBarHomeButton extends StatelessWidget {
  const AppBarHomeButton({Key? key}) : super(key: key);

  /// Whether the app bar should show the home button on this page.
  static bool visible(BuildContext context) => !webSideMenuPinned(context);

  @override
  Widget build(BuildContext context) {
    if (!visible(context)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 5, 0),
      child: IconButton(
        icon: const Icon(Icons.home),
        iconSize: 30.0,
        onPressed: () => WebSectionNavigation.goHome(context),
      ),
    );
  }
}

/// Shows one section at a time under the side rail, with room for a pushed
/// song or category on top.
///
/// The root page key stays put. Swapping that key runs a route transition, so
/// a fast return to the song list mounts a second list while the first is
/// still fading. Both lists share the scaffold key, the build fails, and the
/// list never comes back.
class WebSectionSwitcher extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final WebSection section;
  final Widget songsPage;
  final Widget otherPage;

  const WebSectionSwitcher({
    Key? key,
    required this.navigatorKey,
    required this.section,
    required this.songsPage,
    required this.otherPage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      pages: [
        MaterialPage(
          key: const ValueKey<String>('web-section-root'),
          child: section == WebSection.songs ? songsPage : otherPage,
        ),
      ],
      onDidRemovePage: (_) {},
    );
  }
}
