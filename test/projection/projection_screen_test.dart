import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Song sampleSong() {
  return Song(
    bookId: 'CC',
    title: 'Măreț',
    number: 12,
    author: 'Autor',
    composer: 'Comp',
    text: '1. Prima linie\nA doua\n\nRefren:\nCântăm',
    searchableTitle: 'maret',
    searchableText: 'maret',
  );
}

Future<void> openProjection(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            Navigator.of(context).push(songProjectionRoute(sampleSong()));
          },
          child: const Text('Deschide'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Deschide'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('steps with keys and clicks, blanks, then closes', (
    tester,
  ) async {
    await openProjection(tester);

    expect(find.text('Măreț'), findsOneWidget);
    expect(find.textContaining('Text: Autor'), findsOneWidget);
    expect(find.textContaining('Muzică: Comp'), findsOneWidget);
    expect(find.textContaining('ecran negru'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.byKey(const Key('projection-end-mark')), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Prima linie'), findsOneWidget);
    expect(find.text('A doua'), findsOneWidget);
    expect(find.text('Strofa 1'), findsOneWidget);
    expect(find.textContaining('ecran negru'), findsNothing);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Cântăm'), findsOneWidget);
    expect(find.text('Refren'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.byKey(const Key('projection-end-mark')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.textContaining('ecran negru'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(find.text('Cântăm'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.period);
    await tester.pumpAndSettle();
    expect(find.text('Cântăm'), findsNothing);
    expect(find.text('3 / 3'), findsNothing);
    expect(find.byKey(const Key('projection-end-mark')), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pumpAndSettle();
    expect(find.text('Cântăm'), findsOneWidget);

    await tester.tapAt(const Offset(30, 300));
    await tester.pumpAndSettle();
    expect(find.text('Prima linie'), findsOneWidget);

    await tester.tapAt(const Offset(700, 300));
    await tester.pumpAndSettle();
    expect(find.text('Cântăm'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SongProjectionScreen), findsNothing);
    expect(find.text('Deschide'), findsOneWidget);
  });
}
