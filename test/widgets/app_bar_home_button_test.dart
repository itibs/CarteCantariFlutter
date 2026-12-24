import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/book.dart';
import 'package:ccc_flutter/models/book_package.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/categories_screen/categories_screen.dart';
import 'package:ccc_flutter/widgets/categories_screen/category_songs_screen.dart';
import 'package:ccc_flutter/widgets/common/web_content_frame.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_list_songs_screen.dart';
import 'package:ccc_flutter/widgets/songs_history_screen/songs_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/mocks.dart';

Song song() => Song(
      bookId: 'CC',
      title: 'Alpha',
      number: 1,
      text: 'Alpha',
      searchableTitle: 'alpha',
      searchableText: 'alpha',
      tags: ['Crăciun'],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BookService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
              songs: Future.value({song()}),
            )));
    service = BookService(
      bookRepository: bookRepository,
      favoritesRepository: favoritesRepository,
      customListsRepository: customListsRepository,
    );
  });

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    required Size size,
    required bool pinnedMenu,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final menu = WebMenuController();
    addTearDown(menu.dispose);
    Widget app = MaterialApp(home: page);
    if (pinnedMenu) {
      app = WebMenuScope(controller: menu, child: app);
    }
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeBloc()),
        BlocProvider(create: (_) => ShowPlayHistoryCubit()),
      ],
      child: app,
    ));
    await tester.pumpAndSettle();
  }

  final pages = <String, Widget Function(BookService)>{
    'history': (service) => SongsHistoryScreen(
          songs: {song()},
          bookService: service,
          setFavorite: (_, __) {},
        ),
    'categories': (service) => CategoriesScreen(
          songs: {song()},
          bookService: service,
          setFavorite: (_, __) {},
        ),
    'category songs': (service) => CategorySongsScreen(
          category: 'Crăciun',
          songs: {song()},
          bookService: service,
          setFavorite: (_, __) {},
        ),
    'list songs': (service) => CustomListSongsScreen(
          list: CustomList(id: '1', name: 'Program', songIds: ['CC1']),
          songs: {song()},
          bookService: service,
          setFavorite: (_, __) {},
        ),
  };

  for (final entry in pages.entries) {
    testWidgets(
        '${entry.key} hides the home button when the side menu is pinned',
        (tester) async {
      await pumpPage(
        tester,
        entry.value(service),
        size: const Size(1200, 800),
        pinnedMenu: true,
      );
      expect(find.byIcon(Icons.home), findsNothing);
      expect(find.byIcon(Icons.tonality), findsOneWidget);
    });

    testWidgets(
        '${entry.key} keeps the home button when the side menu is a drawer',
        (tester) async {
      await pumpPage(
        tester,
        entry.value(service),
        size: const Size(800, 600),
        pinnedMenu: true,
      );
      expect(find.byIcon(Icons.home), findsOneWidget);
    });
  }
}
