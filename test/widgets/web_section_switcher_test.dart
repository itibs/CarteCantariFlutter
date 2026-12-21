import 'package:ccc_flutter/widgets/common/web_page_transitions.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a fast return to the song list still shows it', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    final scaffoldKey = GlobalKey<ScaffoldState>();
    var section = WebSection.songs;

    Future<void> show() {
      return tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(pageTransitionsTheme: webPageTransitionsTheme),
          home: WebSectionSwitcher(
            navigatorKey: navigatorKey,
            section: section,
            songsPage: Scaffold(
              key: scaffoldKey,
              body: const Text('song-list'),
            ),
            otherPage: const Scaffold(body: Text('history')),
          ),
        ),
      );
    }

    await show();
    expect(find.text('song-list'), findsOneWidget);

    section = WebSection.history;
    await show();
    await tester.pump(const Duration(milliseconds: 50));

    section = WebSection.songs;
    await show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('song-list'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
