import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/song_screen/song_screen.dart';
import 'package:ccc_flutter/widgets/song_screen/text_body/song_body.dart';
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
    EdgeInsets padding = EdgeInsets.zero,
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
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(padding: padding),
              child: child!,
            );
          },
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

  testWidgets(
    'landscape with notch safe-area shows title, avoids overflow, and keeps rightmost action tappable',
    (tester) async {
      const padding = EdgeInsets.only(left: 59, right: 59, bottom: 21);
      final song = _song(youtubeId: 'abc', audioUrl: 'https://example.com/a.mp3');
      await pumpSong(
        tester,
        size: const Size(852, 393),
        song: song,
        padding: padding,
      );

      expect(tester.takeException(), isNull);
      expectActionsClearOfBack(tester);

      final appBarRect = tester.getRect(find.byType(AppBar));
      final backRectValue = backRect(tester);
      final titleRect = tester.getRect(find.text(song.fullTitle));
      final zoomInRect = tester.getRect(find.byIcon(Icons.zoom_in));
      final themeFinder = find.byIcon(Icons.tonality);
      expect(themeFinder, findsOneWidget);
      final themeRect = tester.getRect(themeFinder);

      expect(titleRect.width, greaterThan(100));
      expect(titleRect.left, greaterThanOrEqualTo(backRectValue.right));
      expect(titleRect.right, lessThanOrEqualTo(zoomInRect.left));
      expect(themeRect.right, lessThanOrEqualTo(appBarRect.right - padding.right));

      await tester.tap(themeFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow landscape collapses rightmost actions so the title stays visible',
    (tester) async {
      final song = _song(youtubeId: 'abc', audioUrl: 'https://example.com/a.mp3');
      await pumpSong(
        tester,
        size: const Size(500, 350),
        song: song,
      );

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      expectActionsClearOfBack(tester);

      final titleRect = tester.getRect(find.text(song.fullTitle));
      final backRectValue = backRect(tester);
      expect(titleRect.width, greaterThan(100));
      expect(titleRect.left, greaterThanOrEqualTo(backRectValue.right));
    },
  );

  testWidgets('tapping the lyrics hides the app bar and a second tap shows it',
      (tester) async {
    await pumpSong(
      tester,
      size: const Size(390, 844),
      song: _song(),
    );

    expect(find.byType(AppBar), findsOneWidget);
    await tester.tap(find.byType(SongBody));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);

    await tester.tap(find.byType(SongBody));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
  });
}
