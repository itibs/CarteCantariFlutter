import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/book.dart';
import 'package:ccc_flutter/models/book_package.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_history_entry.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/categories_screen/categories_screen.dart';
import 'package:ccc_flutter/widgets/categories_screen/category_list.dart';
import 'package:ccc_flutter/widgets/common/song_list.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:ccc_flutter/widgets/side_menu.dart';
import 'package:ccc_flutter/widgets/songs_history_screen/songs_history_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mocks.dart';

const _phoneSize = Size(390, 844);
const _homeInset = 48.0;

Song song({
  required String title,
  int number = 1,
  List<String>? tags,
}) {
  return Song(
    bookId: 'CC',
    title: title,
    number: number,
    text: title,
    searchableTitle: title.toLowerCase(),
    searchableText: title.toLowerCase(),
    tags: tags,
  );
}

SongSummary summary(String title, {int number = 1}) {
  return SongSummary(
    bookId: 'CC',
    title: title,
    number: number,
    searchableTitle: title.toLowerCase(),
  );
}

void applyHomeInset(WidgetTester tester, {Size size = _phoneSize}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(bottom: _homeInset);
  tester.view.viewPadding = const FakeViewPadding(bottom: _homeInset);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

void expectAboveHomeBar(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  expect(
    rect.bottom,
    lessThanOrEqualTo(_phoneSize.height - _homeInset),
    reason: 'The last row should sit above the system home bar.',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('song list keeps the last row above the home bar',
      (tester) async {
    applyHomeInset(tester);
    final songs = [
      for (var i = 1; i <= 40; i++) summary('Cântare $i', number: i),
    ];
    var tapped = '';

    await tester.pumpWidget(MaterialApp(
      home: BlocProvider(
        create: (_) => ShowPlayHistoryCubit(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Cântări')),
          body: SongList(
            songs: songs,
            onTap: (song) async {
              tapped = song.title;
            },
          ),
        ),
      ),
    ));

    await tester.scrollUntilVisible(find.text('Cântare 40'), 300);
    await tester.pumpAndSettle();

    expectAboveHomeBar(tester, find.text('Cântare 40'));
    await tester.tap(find.text('Cântare 40'));
    await tester.pump();
    expect(tapped, 'Cântare 40');
  });

  testWidgets('category list keeps the last row above the home bar',
      (tester) async {
    applyHomeInset(tester);
    final categories = <String, List<Song>>{
      for (var i = 1; i <= 40; i++)
        'Categorie $i': [
          song(title: 'Cântare $i', number: i, tags: ['Categorie $i'])
        ],
    };
    var tapped = '';

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Categorii')),
        body: CategoryList(
          categories: categories,
          onTap: (category, _) async {
            tapped = category;
          },
        ),
      ),
    ));

    await tester.scrollUntilVisible(find.text('Categorie 40'), 300);
    await tester.pumpAndSettle();

    expectAboveHomeBar(tester, find.text('Categorie 40'));
    await tester.tap(find.text('Categorie 40'));
    await tester.pump();
    expect(tapped, 'Categorie 40');
  });

  testWidgets('categories screen keeps the last row above the home bar',
      (tester) async {
    applyHomeInset(tester);
    final songs = {
      for (var i = 1; i <= 40; i++)
        song(title: 'Cântare $i', number: i, tags: ['Categorie $i']),
    };

    final bookRepository = MockBookRepository();
    final favoritesRepository = MockFavoritesRepository();
    final customListsRepository = MockCustomListsRepository();
    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});
    when(() => customListsRepository.getLists())
        .thenAnswer((_) async => <CustomList>[]);
    when(() => bookRepository.getBookPackage(
            forceResync: any(named: 'forceResync')))
        .thenAnswer((_) => Stream.value(BookPackage(
              books: [
                Book(title: 'Cartea CC', id: 'CC', songSummaries: const []),
              ],
              songs: Future.value(songs),
            )));

    final service = BookService(
      bookRepository: bookRepository,
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );

    await tester.pumpWidget(BlocProvider(
      create: (_) => ThemeBloc(),
      child: MaterialApp(
        home: CategoriesScreen(
          songs: songs,
          bookService: service,
          setFavorite: (_, __) {},
        ),
      ),
    ));

    await tester.scrollUntilVisible(
      find.text('Categorie 40'),
      300,
      scrollable: find.descendant(
        of: find.byType(CategoryList),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();

    expectAboveHomeBar(tester, find.text('Categorie 40'));
  });

  testWidgets('history list keeps the last row above the home bar',
      (tester) async {
    applyHomeInset(tester);
    final songs = <String, Song>{
      for (var i = 1; i <= 40; i++)
        'CC$i': song(title: 'Cântare $i', number: i),
    };
    final history = [
      for (var i = 1; i <= 40; i++)
        SongsHistoryEntry(
          songId: 'CC$i',
          dateAdded: DateTime(2026, 1, 1, 12, i),
        ),
    ];
    var tapped = '';

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Istoric')),
        body: SongsHistoryList(
          songsHistory: history,
          songById: songs,
          onTap: (song) async {
            tapped = song.title;
          },
        ),
      ),
    ));

    await tester.scrollUntilVisible(find.text('Cântare 40'), 300);
    await tester.pumpAndSettle();

    expectAboveHomeBar(tester, find.text('Cântare 40'));
    await tester.tap(find.text('Cântare 40'));
    await tester.pump();
    expect(tapped, 'Cântare 40');
  });

  testWidgets('custom lists keep the last row above the home bar',
      (tester) async {
    applyHomeInset(tester);
    registerFallbackValue(<String>{});
    registerFallbackValue(<CustomList>[]);

    final bookRepository = MockBookRepository();
    final favoritesRepository = MockFavoritesRepository();
    final customListsRepository = MockCustomListsRepository();
    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});
    when(() => customListsRepository.getLists()).thenAnswer((_) async => [
          for (var i = 1; i <= 20; i++)
            CustomList(id: '$i', name: 'Listă $i', songIds: const []),
        ]);
    when(() => customListsRepository.storeLists(any()))
        .thenAnswer((_) async {});
    final service = BookService(
      bookRepository: bookRepository,
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );

    await tester.pumpWidget(BlocProvider(
      create: (_) => ThemeBloc(),
      child: MaterialApp(
        home: CustomListsScreen(
          songs: <Song>{},
          bookService: service,
          setFavorite: (_, __) {},
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Listă 20'), 300);
    await tester.pump();

    expectAboveHomeBar(tester, find.text('Listă 20'));
    await tester.tap(find.text('Listă 20'));
    await tester.pump();
  });

  testWidgets('side menu keeps the last row above the home bar',
      (tester) async {
    applyHomeInset(tester, size: const Size(390, 520));

    await tester.pumpWidget(MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
          BlocProvider(create: (_) => AuthCubit()),
        ],
        child: Scaffold(
          drawer: SideMenu(
            syncBooks: () {},
            goToSongsHistory: () {},
            goToCategories: () {},
            goToCustomLists: () {},
            goToMusicSheetSettings: () {},
            onLogin: () {},
            onLogout: () {},
          ),
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Conectare cu Google'), 200);
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.text('Conectare cu Google'));
    expect(
      rect.bottom,
      lessThanOrEqualTo(520 - _homeInset),
      reason: 'The last menu row should sit above the system home bar.',
    );
    await tester.tap(find.text('Conectare cu Google'));
    await tester.pump();
  });
}
