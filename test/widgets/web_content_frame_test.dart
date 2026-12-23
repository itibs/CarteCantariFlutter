import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/widgets/common/web_content_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const wide = Size(800, 600);
  const maxWidth = 400.0;

  Future<void> pumpFramedApp(
    WidgetTester tester, {
    required GlobalKey<NavigatorState> navigatorKey,
    required DismissiblePopupObserver observer,
    required Widget home,
  }) async {
    await tester.binding.setSurfaceSize(wide);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [observer],
        builder: (context, child) => WebContentFrame(
          maxWidth: maxWidth,
          onGutterTap: () => observer.dismissIfPopup(navigatorKey.currentState),
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    );
  }

  testWidgets('a gutter click closes the overflow menu', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = DismissiblePopupObserver();

    await pumpFramedApp(
      tester,
      navigatorKey: navigatorKey,
      observer: observer,
      home: Scaffold(
        appBar: AppBar(
          actions: [
            PopupMenuButton<String>(
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'item', child: Text('Menu item')),
              ],
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsOneWidget);

    await tester.tapAt(const Offset(8, 300));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsNothing);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsOneWidget);

    await tester.tapAt(const Offset(792, 300));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsNothing);
  });

  testWidgets('a gutter click closes the menu even if the observer missed it', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = DismissiblePopupObserver();

    await tester.binding.setSurfaceSize(wide);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) => WebAppFrame(
          observer: observer,
          maxWidth: maxWidth,
          onGutterTap: () => observer.dismissIfPopup(navigatorKey.currentState),
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          appBar: AppBar(
            actions: [
              PopupMenuButton<String>(
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'item', child: Text('Menu item')),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsOneWidget);

    await tester.tapAt(const Offset(8, 300));
    await tester.pumpAndSettle();
    expect(find.text('Menu item'), findsNothing);
  });

  testWidgets('a gutter click does not leave the current page', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = DismissiblePopupObserver();

    await pumpFramedApp(
      tester,
      navigatorKey: navigatorKey,
      observer: observer,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const Scaffold(body: Text('Second page')),
                ),
              );
            },
            child: const Text('Open page'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open page'));
    await tester.pumpAndSettle();
    expect(find.text('Second page'), findsOneWidget);

    await tester.tapAt(const Offset(8, 300));
    await tester.pumpAndSettle();
    expect(find.text('Second page'), findsOneWidget);
  });

  testWidgets('a gutter click keeps a non-dismissible dialog open', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = DismissiblePopupObserver();

    await pumpFramedApp(
      tester,
      navigatorKey: navigatorKey,
      observer: observer,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (context) => const AlertDialog(title: Text('Stay')),
              );
            },
            child: const Text('Open dialog'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Stay'), findsOneWidget);

    await tester.tapAt(const Offset(8, 300));
    await tester.pumpAndSettle();
    expect(find.text('Stay'), findsOneWidget);
  });

  testWidgets('projection does not resize the centered column', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final observer = DismissiblePopupObserver();

    await tester.binding.setSurfaceSize(wide);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [observer],
        builder: (context, child) => WebAppFrame(
          observer: observer,
          maxWidth: maxWidth,
          onGutterTap: () => observer.dismissIfPopup(navigatorKey.currentState),
          child: child ?? const SizedBox.shrink(),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const Scaffold(body: Text('Other page')),
                  ),
                );
              },
              child: const Text('Other'),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(WebContentFrame.gutterKey), findsOneWidget);

    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(find.text('Other page'), findsOneWidget);
    expect(find.byKey(WebContentFrame.gutterKey), findsOneWidget);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();

    observer.openProjection(
      Song(
        bookId: 'CC',
        title: 'Titlu',
        text: '1. Una',
        searchableTitle: 'titlu',
        searchableText: 'una',
      ),
    );
    await tester.pump();
    expect(find.byKey(WebContentFrame.gutterKey), findsOneWidget);

    observer.closeProjection();
    await tester.pump();
    expect(find.byKey(WebContentFrame.gutterKey), findsOneWidget);
  });
}
