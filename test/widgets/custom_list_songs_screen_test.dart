import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/book.dart';
import 'package:ccc_flutter/models/book_package.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_list_songs_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mocks.dart';

SongSummary summary(String book, int number, String title) => SongSummary(
      bookId: book,
      title: title,
      number: number,
      searchableTitle: '',
    );

Song fullSong(String book, int number, String title) => Song(
      bookId: book,
      title: title,
      number: number,
      searchableTitle: '',
      text: title,
      searchableText: title,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockCustomListsRepository customListsRepository;
  late BookService service;
  late CustomList list;

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(<CustomList>[]);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final bookRepository = MockBookRepository();
    final favoritesRepository = MockFavoritesRepository();
    customListsRepository = MockCustomListsRepository();
    list = CustomList(
      id: '1',
      name: 'Program',
      songIds: ['JJ1', 'CC1'],
    );

    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});
    when(() => favoritesRepository.storeFavorites(any()))
        .thenAnswer((_) async {});
    when(() => customListsRepository.getLists())
        .thenAnswer((_) async => [list]);
    when(() => customListsRepository.storeLists(any()))
        .thenAnswer((_) async {});
    when(() => bookRepository.getBookPackage(
            forceResync: any(named: 'forceResync')))
        .thenAnswer((_) => Stream.value(BookPackage(
              books: [
                Book(
                  title: 'Cartea CC',
                  id: 'CC',
                  songSummaries: [
                    summary('CC', 1, 'Alpha'),
                    summary('CC', 2, 'Beta'),
                  ],
                ),
                Book(
                  title: 'Cartea JJ',
                  id: 'JJ',
                  songSummaries: [summary('JJ', 1, 'Gamma')],
                ),
              ],
              songs: Future.value({
                fullSong('CC', 1, 'Alpha'),
                fullSong('CC', 2, 'Beta'),
                fullSong('JJ', 1, 'Gamma'),
              }),
            )));

    service = BookService(
      bookRepository: bookRepository,
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );
    await service.getBookPackage().first;
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeBloc()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
        ],
        child: child,
      ),
    );
  }

  List<String> visibleTitles(WidgetTester tester) {
    return tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .whereType<String>()
        .where((text) => text == 'Alpha' || text == 'Gamma')
        .toList();
  }

  testWidgets('shows songs in app order by default', (tester) async {
    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Alpha', 'Gamma']);
    expect(find.byTooltip('Reordonează'), findsOneWidget);
    expect(find.byTooltip('Ordinea implicită'), findsNothing);
    expect(find.text('Ordinea cărții'), findsNothing);
    expect(find.text('Ordine personalizată'), findsNothing);
  });

  testWidgets('reorder mode persists a custom order across reopen',
      (tester) async {
    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reordonează'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Gata'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));

    final handle = find.byIcon(Icons.drag_handle).first;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(0, 24));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 48));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
    expect(list.customOrder, isTrue);
    expect(list.songIds, ['JJ1', 'CC1']);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
  });

  testWidgets('reorder mode drags a song from the row itself', (tester) async {
    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reordonează'));
    await tester.pumpAndSettle();

    final title = find.text('Alpha');
    final gesture = await tester.startGesture(tester.getCenter(title));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(0, 24));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 48));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
    expect(list.customOrder, isTrue);
    expect(list.songIds, ['JJ1', 'CC1']);
  });

  testWidgets('custom order is shown again after leaving the list',
      (tester) async {
    await service.setListSongOrder('1', ['JJ1', 'CC1']);

    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
    expect(find.byTooltip('Ordinea implicită'), findsOneWidget);
  });

  testWidgets('reset asks for confirmation and returns to catalog order',
      (tester) async {
    await service.setListSongOrder('1', ['JJ1', 'CC1']);

    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
    expect(find.byTooltip('Ordinea implicită'), findsOneWidget);
    expect(find.byIcon(Icons.restart_alt), findsOneWidget);
    expect(find.byIcon(Icons.restore), findsNothing);
    expect(find.byIcon(Icons.history), findsNothing);

    await tester.tap(find.byTooltip('Ordinea implicită'));
    await tester.pumpAndSettle();

    expect(find.text('Ordinea implicită'), findsOneWidget);
    expect(find.text('Sigur vrei să revii la ordinea implicită a cântărilor?'),
        findsOneWidget);

    await tester.tap(find.text('Anulează'));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Gamma', 'Alpha']);
    expect(list.customOrder, isTrue);

    await tester.tap(find.byTooltip('Ordinea implicită'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resetează'));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Alpha', 'Gamma']);
    expect(list.customOrder, isFalse);
    expect(find.byTooltip('Ordinea implicită'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(wrap(CustomListSongsScreen(
      list: list,
      songs: {
        fullSong('CC', 1, 'Alpha'),
        fullSong('JJ', 1, 'Gamma'),
      },
      bookService: service,
      setFavorite: (_, __) {},
    )));
    await tester.pumpAndSettle();

    expect(visibleTitles(tester), ['Alpha', 'Gamma']);
    expect(find.byTooltip('Ordinea implicită'), findsNothing);
  });
}
