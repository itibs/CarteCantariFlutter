import 'package:ccc_flutter/widgets/song_screen/web_song_share_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? clipboardText;

  setUp(() {
    clipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map)['text'] as String?;
      }
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': clipboardText};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showWebSongShareDialog(
                context: context,
                pageUrl: 'http://127.0.0.1:8080/#CC6',
                songText: '1. Așa cum sunt',
              ),
              child: const Text('Open share'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open share'));
    await tester.pumpAndSettle();
  }

  testWidgets('copies the current song URL, including the hash', (tester) async {
    await pumpDialog(tester);

    expect(find.text('Copiază linkul'), findsOneWidget);
    expect(find.text('Copiază textul'), findsOneWidget);
    expect(find.text('http://127.0.0.1:8080/#CC6'), findsOneWidget);

    await tester.tap(find.text('Copiază linkul'));
    await tester.pumpAndSettle();

    expect(clipboardText, 'http://127.0.0.1:8080/#CC6');
    expect(find.text('Link copiat'), findsOneWidget);
    expect(find.byType(WebSongShareDialog), findsNothing);
  });

  testWidgets('copies the song text', (tester) async {
    await pumpDialog(tester);

    await tester.tap(find.text('Copiază textul'));
    await tester.pumpAndSettle();

    expect(clipboardText, '1. Așa cum sunt');
    expect(find.text('Text copiat'), findsOneWidget);
  });
}
