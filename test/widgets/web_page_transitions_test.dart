import 'package:ccc_flutter/widgets/common/web_page_transitions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a page change fades in at full size', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(pageTransitionsTheme: webPageTransitionsTheme),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('Second page')),
                  ),
                );
              },
              child: const Text('Open page'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open page'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    FadeTransition fadeOf(String label) {
      return tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(label),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
    }

    expect(fadeOf('Second page').opacity.value, inInclusiveRange(0.05, 0.95));
    expect(find.byType(SnapshotWidget), findsNothing);
    expect(find.text('Open page'), findsOneWidget);
    expect(find.text('Second page'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Second page'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(fadeOf('Second page').opacity.value, inInclusiveRange(0.05, 0.95));

    await tester.pumpAndSettle();
    expect(find.text('Open page'), findsOneWidget);
    expect(find.text('Second page'), findsNothing);
  });
}
