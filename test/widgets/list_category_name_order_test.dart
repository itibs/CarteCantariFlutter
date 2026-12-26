import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/categories_screen/categories_screen.dart';
import 'package:ccc_flutter/widgets/categories_screen/category_list.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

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

double _top(WidgetTester tester, String text) {
  return tester.getTopLeft(find.text(text)).dy;
}

void _expectTopToBottom(WidgetTester tester, List<String> labels) {
  for (var i = 0; i < labels.length - 1; i++) {
    expect(
      _top(tester, labels[i]),
      lessThan(_top(tester, labels[i + 1])),
      reason: '${labels[i]} should appear above ${labels[i + 1]}',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(<CustomList>[]);
  });

  testWidgets('custom lists screen shows lists alphabetically by name',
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

    final service = BookService(
      bookRepository: MockBookRepository(),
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

    _expectTopToBottom(tester, ['ana', 'Ăsta', 'Îngeri', 'Zebra']);
    expect(find.byTooltip('Reordonează'), findsNothing);
    expect(find.byTooltip('Gata'), findsNothing);
    expect(find.byTooltip('Ordinea implicită'), findsNothing);

    final lists = await service.getCustomLists();
    expect(
        lists.map((l) => l.name).toList(), ['Zebra', 'ana', 'Îngeri', 'Ăsta']);
    expect(lists.first.songIds, ['CC1', 'CC2']);
    expect(lists.first.customOrder, isTrue);
    expect(lists.first.pinned, isTrue);
  });

  testWidgets('category list keeps the given category order', (tester) async {
    final categories = <String, List<Song>>{
      'Zebra': [
        song(title: 'Z', tags: ['Zebra'])
      ],
      'ana': [
        song(title: 'A', tags: ['ana'])
      ],
      'Îngeri': [
        song(title: 'I', tags: ['Îngeri'])
      ],
      'Ăsta': [
        song(title: 'Ă', tags: ['Ăsta'])
      ],
    };

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CategoryList(
          categories: categories,
          onTap: (_, __) async {},
        ),
      ),
    ));

    _expectTopToBottom(tester, ['Zebra', 'ana', 'Îngeri', 'Ăsta']);
  });

  testWidgets('categories screen keeps tag discovery order', (tester) async {
    final songs = {
      song(title: 'Unu', number: 1, tags: ['Zebra']),
      song(title: 'Doi', number: 2, tags: ['ana']),
      song(title: 'Trei', number: 3, tags: ['Îngeri']),
      song(title: 'Patru', number: 4, tags: ['Ăsta']),
    };

    final favoritesRepository = MockFavoritesRepository();
    when(() => favoritesRepository.getFavorites())
        .thenAnswer((_) async => <String>{});
    final customListsRepository = MockCustomListsRepository();
    when(() => customListsRepository.getLists())
        .thenAnswer((_) async => <CustomList>[]);

    final service = BookService(
      bookRepository: MockBookRepository(),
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
    await tester.pump();

    _expectTopToBottom(tester, ['Zebra', 'ana', 'Îngeri', 'Ăsta']);
  });
}
