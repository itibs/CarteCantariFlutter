import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/widgets/song_screen/text_body/play_history_details.dart';
import 'package:ccc_flutter/widgets/song_screen/text_body/song_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song shortSong() {
  return Song(
    bookId: 'CC',
    title: 'Scurtă',
    text: 'Amin.',
    searchableTitle: 'scurta',
    searchableText: 'amin',
    author: 'Ion',
    composer: 'Vasile',
    originalTitle: 'Amen',
    lastSung: '2026-09-05',
    playDates: ['2026-09-05'],
  );
}

Widget wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()..setValue(true)),
        ],
        child: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('pins play history to the bottom of a short song', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(wrap(SongBody(
      song: shortSong(),
      textSize: 20,
      scrollController: controller,
    )));

    final lyrics = tester.getRect(find.byWidgetPredicate(
      (widget) => widget is RichText && widget.text.toPlainText().contains('Amin.'),
    ));
    final history = tester.getRect(find.byType(PlayHistoryDetails));

    expect(lyrics.top, lessThan(40));
    expect(history.top, greaterThan(lyrics.bottom + 8));
    expect(history.bottom, closeTo(900 - 24, 2));
    expect(controller.position.maxScrollExtent, 0);
  });

  testWidgets('keeps play history under the credits when the screen is short',
      (tester) async {
    tester.view.physicalSize = const Size(400, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(wrap(SongBody(
      song: shortSong(),
      textSize: 20,
      scrollController: controller,
    )));

    final lyrics = tester.getRect(find.byWidgetPredicate(
      (widget) => widget is RichText && widget.text.toPlainText().contains('Text:'),
    ));
    final history = tester.getRect(find.byType(PlayHistoryDetails));

    expect(history.top, greaterThanOrEqualTo(lyrics.bottom - 1));
  });

}

