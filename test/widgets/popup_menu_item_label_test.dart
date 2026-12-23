import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/app_themes.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:ccc_flutter/widgets/song_screen/song_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mocks.dart';

Song _song() {
  return Song(
    bookId: 'CC',
    title: 'Titlu',
    number: 1,
    text: '1. Una',
    searchableTitle: 'titlu',
    searchableText: 'una',
    youtubeId: 'abc',
    audioUrl: 'https://example.com/a.mp3',
  );
}

Rect _menuCardRect(WidgetTester tester) {
  final cards = find.byWidgetPredicate(
    (widget) => widget is Material && widget.type == MaterialType.card,
  );
  expect(cards, findsOneWidget);
  return tester.getRect(cards);
}

void _expectMenuLabelsInsideCard(WidgetTester tester) {
  final card = _menuCardRect(tester);
  final labels = find.descendant(
    of: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
    matching: find.byType(Text),
  );
  expect(labels, findsWidgets);
  for (final element in labels.evaluate()) {
    final rect = tester.getRect(find.byElementPredicate((e) => e == element));
    final text = (element.widget as Text).data;
    expect(
      rect.left,
      greaterThanOrEqualTo(card.left),
      reason: '"$text" starts before the menu',
    );
    expect(
      rect.right,
      lessThanOrEqualTo(card.right - 4),
      reason: '"$text" goes past the menu right margin',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpSong(WidgetTester tester, Size size) async {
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
          theme: appThemeData[AppTheme.Light],
          home: SongScreen(
            song: _song(),
            bookService: BookService(
              favoritesRepository: favorites,
              customListsRepository: lists,
              bookRepository: MockBookRepository(),
            ),
            setFavorite: (_, __) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in [320.0, 200.0, 160.0]) {
    testWidgets(
      'song overflow labels stay inside the menu at width $width',
      (tester) async {
        await pumpSong(tester, Size(width, 640));
        expect(find.byIcon(Icons.more_vert), findsOneWidget);

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        _expectMenuLabelsInsideCard(tester);
      },
    );
  }

  testWidgets(
    'custom list menu labels stay inside the menu on a narrow screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(160, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final favorites = MockFavoritesRepository();
      when(() => favorites.getFavorites()).thenAnswer((_) async => <String>{});
      final lists = MockCustomListsRepository();
      when(() => lists.getLists()).thenAnswer(
        (_) async => [
          CustomList(
            id: '1',
            name: 'Test',
            songIds: const ['CC-1'],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: appThemeData[AppTheme.Light],
          home: CustomListsScreen(
            songs: {_song()},
            bookService: BookService(
              favoritesRepository: favorites,
              customListsRepository: lists,
              bookRepository: MockBookRepository(),
            ),
            setFavorite: (_, __) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Distribuie'), findsOneWidget);
      expect(find.text('Redenumește'), findsOneWidget);
      expect(find.text('Șterge'), findsOneWidget);
      _expectMenuLabelsInsideCard(tester);
    },
  );
}
