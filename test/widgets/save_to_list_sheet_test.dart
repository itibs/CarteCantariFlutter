import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/book.dart';
import 'package:ccc_flutter/models/book_package.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:ccc_flutter/widgets/song_screen/save_to_list_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

SongSummary summary(String book, int number, String title) => SongSummary(
      bookId: book,
      title: title,
      number: number,
      searchableTitle: '',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookService service;

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(<CustomList>[]);
  });

  setUp(() async {
    final bookRepository = MockBookRepository();
    final favoritesRepository = MockFavoritesRepository();
    final customListsRepository = MockCustomListsRepository();

    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});
    when(() => favoritesRepository.storeFavorites(any()))
        .thenAnswer((_) async {});
    when(() => customListsRepository.getLists()).thenAnswer((_) async => [
          CustomList(
            id: '1',
            name: 'Program duminică',
            songIds: ['CC1', 'CC2'],
            pinned: true,
          ),
          CustomList(id: '2', name: 'Repetiție', songIds: ['JJ1']),
        ]);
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
              songs: Future.value(<Song>{}),
            )));

    service = BookService(
      bookRepository: bookRepository,
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );
    await service.getBookPackage().first;
  });

  Future<void> Function() noopConfigure() => () async {};

  testWidgets('sheet shows lists alphabetically by Romanian name',
      (tester) async {
    final stored = [
      CustomList(
        id: '1',
        name: 'Zebra',
        songIds: ['CC1', 'CC2'],
        pinned: true,
        customOrder: true,
      ),
      CustomList(id: '2', name: 'ana', songIds: ['CC3']),
      CustomList(id: '3', name: 'Îngeri', songIds: const []),
      CustomList(id: '4', name: 'Ăsta', songIds: const [], pinned: true),
    ];
    final customListsRepository = MockCustomListsRepository();
    when(() => customListsRepository.getLists())
        .thenAnswer((_) async => stored);
    when(() => customListsRepository.storeLists(any()))
        .thenAnswer((_) async {});

    final favoritesRepository = MockFavoritesRepository();
    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});

    final namedService = BookService(
      bookRepository: MockBookRepository(),
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SaveToListSheet(
          song: summary('CC', 1, 'Alpha'),
          bookService: namedService,
          onConfigureLists: noopConfigure(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('ana'), lessThan(top('Ăsta')));
    expect(top('Ăsta'), lessThan(top('Îngeri')));
    expect(top('Îngeri'), lessThan(top('Zebra')));

    final lists = await namedService.getCustomLists();
    expect(lists.map((list) => list.name).toList(),
        ['Zebra', 'ana', 'Îngeri', 'Ăsta']);
    expect(lists.first.songIds, ['CC1', 'CC2']);
    expect(lists.first.customOrder, isTrue);
    expect(lists.first.pinned, isTrue);
  });

  testWidgets('rows show the song count and not the songs themselves',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SaveToListSheet(
          song: summary('CC', 1, 'Alpha'),
          bookService: service,
          onConfigureLists: noopConfigure(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Program duminică'), findsOneWidget);
    expect(find.text('2 cântări'), findsOneWidget);
    expect(find.text('1 cântare'), findsOneWidget);
    expect(find.text('Configurează liste'), findsOneWidget);
    expect(find.text('CC 1. Alpha'), findsNothing);
    expect(find.byIcon(Icons.push_pin), findsNothing);
  });

  testWidgets('checkbox adds the song', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SaveToListSheet(
          song: summary('CC', 9, 'Delta'),
          bookService: service,
          onConfigureLists: noopConfigure(),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();

    final lists = await service.getCustomLists();
    expect(
      lists.firstWhere((list) => list.id == '2').songIds,
      ['JJ1', 'CC9'],
    );
  });

  testWidgets('configure lists calls through to the lists screen',
      (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SaveToListSheet(
          song: summary('CC', 1, 'Alpha'),
          bookService: service,
          onConfigureLists: () async {
            opened = true;
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurează liste'));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
  });

  testWidgets('lists opened from a song hide the home button', (tester) async {
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeBloc()),
        BlocProvider(create: (_) => ShowPlayHistoryCubit()),
      ],
      child: MaterialApp(
        home: CustomListsScreen(
          songs: <Song>{},
          bookService: service,
          setFavorite: (_, __) {},
          showHomeButton: false,
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Listele mele'), findsOneWidget);
    expect(find.byIcon(Icons.home), findsNothing);

    await tester.tap(find.text('Program duminică'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byIcon(Icons.home), findsNothing);
  });

  testWidgets('opens in a modal bottom sheet without layout errors',
      (tester) async {
    tester.view.physicalSize = Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (context) => SaveToListSheet(
                  song: summary('CC', 9, 'Delta'),
                  bookService: service,
                  onConfigureLists: noopConfigure(),
                ),
              );
            },
            child: Text('open'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Salvează în listă'), findsOneWidget);
    await tester.tap(find.text('Program duminică'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
