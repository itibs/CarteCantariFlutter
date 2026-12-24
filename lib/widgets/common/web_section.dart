import 'package:flutter/material.dart';

/// The wide-web sections shown in the side rail.
enum WebSection { songs, history, categories, lists }

/// Route names used to rebuild the stack when the window crosses 960px.
class WebRouteNames {
  static const history = 'web/history';
  static const categories = 'web/categories';
  static const lists = 'web/lists';
  static const settings = 'web/settings';
  static const song = 'web/song';
  static const categorySongs = 'web/category-songs';
  static const listSongs = 'web/list-songs';
  static const songLists = 'web/song-lists';
}

/// The rail tab that should open for [name], or null when the page stays
/// pushed on top of the song list.
WebSection? webSectionForRouteName(String? name) {
  switch (name) {
    case WebRouteNames.history:
      return WebSection.history;
    case WebRouteNames.categories:
      return WebSection.categories;
    case WebRouteNames.lists:
      return WebSection.lists;
    default:
      return null;
  }
}

/// A page route whose builder can be pushed again after a layout change.
class WebPageRoute<T> extends MaterialPageRoute<T> {
  WebPageRoute({
    required super.builder,
    super.settings,
  });
}

/// Records the routes on a navigator so a resize can move them.
class WebRouteStack extends NavigatorObserver {
  final List<Route<dynamic>> _routes = <Route<dynamic>>[];

  List<Route<dynamic>> get snapshot => List<Route<dynamic>>.of(_routes);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0 && newRoute != null) {
      _routes[index] = newRoute;
    } else {
      if (oldRoute != null) _routes.remove(oldRoute);
      if (newRoute != null) _routes.add(newRoute);
    }
  }
}

/// Root-navigator route stack for the web shell.
class WebRouteStackScope extends InheritedWidget {
  final WebRouteStack stack;

  const WebRouteStackScope({
    Key? key,
    required this.stack,
    required Widget child,
  }) : super(key: key, child: child);

  static WebRouteStack? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<WebRouteStackScope>()?.stack;
  }

  @override
  bool updateShouldNotify(WebRouteStackScope oldWidget) =>
      stack != oldWidget.stack;
}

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

/// App-bar home action. Hidden while this page is under the side rail,
/// because that rail already opens the song list.
class AppBarHomeButton extends StatelessWidget {
  const AppBarHomeButton({Key? key}) : super(key: key);

  /// Whether the app bar should show the home button on this page.
  ///
  /// A wide window alone is not enough: a page pushed while the menu was a
  /// drawer can still cover the rail until the stack is moved beside it.
  static bool visible(BuildContext context) =>
      WebSectionNavigation.maybeOf(context) == null;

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
  final List<NavigatorObserver> observers;

  const WebSectionSwitcher({
    Key? key,
    required this.navigatorKey,
    required this.section,
    required this.songsPage,
    required this.otherPage,
    this.observers = const <NavigatorObserver>[],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      observers: observers,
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
