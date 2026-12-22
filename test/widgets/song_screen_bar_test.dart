import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/song_screen/song_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mocks.dart';
import 'package:mocktail/mocktail.dart';

Song _song({String? youtubeId, String? audioUrl}) {
  return Song(
    bookId: 'CC',
    title: 'Titlu',
    number: 1,
    text: '1. Una',
    searchableTitle: 'titlu',
    searchableText: 'una',
    youtubeId: youtubeId,
    audioUrl: audioUrl,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpSong(
    WidgetTester tester, {
    required Size size,
    required Song song,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final favorites = MockFavoritesRepository();
    when(() => favorites.getFavorites()).thenAnswer((_) async => <String>{});
    when(() => favorites.storeFavorites(any())).thenAnswer((_) async {});
    final lists = MockCustomListsRepository();
    when(() => lists.getLists()).thenAnswer((_) async => []);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeBloc()),
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => SongScreen(
                        song: song,
                        bookService: BookService(
                          favoritesRepository: favorites,
                          customListsRepository: lists,
                          bookRepository: MockBookRepository(),
                        ),
                        setFavorite: (_, __) {},
                      ),
                    ),
                  );
                },
                child: const Text('Open song'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open song'));
    await tester.pumpAndSettle();
  }

  Rect backRect(WidgetTester tester) => tester.getRect(find.byType(BackButton));

  void expectActionsClearOfBack(WidgetTester tester) {
    final back = backRect(tester);
    for (final icon in [
      Icons.zoom_in,
      Icons.zoom_out,
      Icons.star_border,
      Icons.playlist_add,
      Icons.headphones_outlined,
      Icons.smart_display_outlined,
      Icons.share,
      Icons.tonality,
      Icons.more_vert,
    ]) {
      final finder = find.byIcon(icon);
      if (finder.evaluate().isEmpty) continue;
      final rect = tester.getRect(finder);
      expect(
        rect.left,
        greaterThanOrEqualTo(back.right - 0.5),
        reason: '$icon overlaps the back button',
      );
    }
  }

  testWidgets(
      'narrow YouTube-only song collapses icons and keeps the back button clear',
      (
    tester,
  ) async {
    await pumpSong(
      tester,
      size: const Size(320, 640),
      song: _song(youtubeId: 'abc'),
    );

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expectActionsClearOfBack(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow song with YouTube and audio keeps the back button clear',
      (
    tester,
  ) async {
    await pumpSong(
      tester,
      size: const Size(320, 640),
      song: _song(youtubeId: 'abc', audioUrl: 'https://example.com/a.mp3'),
    );

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expectActionsClearOfBack(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide YouTube-only song shows icons without the overflow menu', (
    tester,
  ) async {
    await pumpSong(
      tester,
      size: const Size(720, 640),
      song: _song(youtubeId: 'abc'),
    );

    expect(find.byIcon(Icons.smart_display_outlined), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expectActionsClearOfBack(tester);
  });

  testWidgets('wide song with YouTube and audio shows every action', (
    tester,
  ) async {
    await pumpSong(
      tester,
      size: const Size(720, 640),
      song: _song(youtubeId: 'abc', audioUrl: 'https://example.com/a.mp3'),
    );

    expect(find.byIcon(Icons.headphones_outlined), findsOneWidget);
    expect(find.byIcon(Icons.smart_display_outlined), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expectActionsClearOfBack(tester);
  });
}
