import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/app_themes.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/side_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openMenu(WidgetTester tester) async {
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
  }

  Future<void> tapTitle(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text('Carte Cântări Carol'));
      await tester.pump();
    }
  }

  testWidgets('hides play history until the title is tapped ten times',
      (tester) async {
    await openMenu(tester);

    expect(find.text('Afișează istoricul cântărilor'), findsNothing);

    await tapTitle(tester, 4);
    expect(find.text('Afișează istoricul cântărilor'), findsNothing);
    expect(find.text('Mai sunt 5 atingeri.'), findsNothing);

    await tapTitle(tester, 1);
    expect(find.text('Mai sunt 5 atingeri.'), findsOneWidget);
    expect(find.text('Afișează istoricul cântărilor'), findsNothing);

    await tapTitle(tester, 4);
    expect(find.text('Mai este o atingere.'), findsOneWidget);

    await tapTitle(tester, 1);
    await tester.pump();
    expect(find.text('Afișează istoricul cântărilor'), findsOneWidget);
    expect(find.text('Istoricul cântărilor este acum disponibil.'),
        findsOneWidget);

    await tapTitle(tester, 1);
    expect(
        find.text('Istoricul cântărilor este deja disponibil.'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PREFS_PLAY_HISTORY_MENU_UNLOCKED), isTrue);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('stays hidden when play history was already turned on',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      PREFS_SETTINGS_SHOW_PLAY_HISTORY: true,
    });

    await openMenu(tester);

    expect(find.text('Afișează istoricul cântărilor'), findsNothing);
  });

  testWidgets('an embedded menu stays in the page instead of a drawer', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
          BlocProvider(create: (_) => AuthCubit()),
        ],
        child: SideMenu(
          embedded: true,
          syncBooks: () {},
          goToSongsHistory: () {},
          goToCategories: () {},
          goToCustomLists: () {},
          goToMusicSheetSettings: () {},
          onLogin: () {},
          onLogout: () {},
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Carte Cântări Carol'), findsOneWidget);
    expect(find.text('Cântări pe categorii'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
  });

  Future<void> pumpEmbeddedMenu(
    WidgetTester tester, {
    required bool collapsed,
    bool showSongRefresh = true,
    VoidCallback? onToggle,
    VoidCallback? onLogin,
  }) {
    return tester.pumpWidget(MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
          BlocProvider(create: (_) => AuthCubit()),
        ],
        child: SideMenu(
          embedded: true,
          collapsed: collapsed,
          showSongRefresh: showSongRefresh,
          onToggle: onToggle,
          syncBooks: () {},
          goToSongsHistory: () {},
          goToCategories: () {},
          goToCustomLists: () {},
          goToMusicSheetSettings: () {},
          onLogin: onLogin ?? () {},
          onLogout: () {},
        ),
      ),
    ));
  }

  testWidgets('a collapsed menu keeps navigation icons and hides settings', (
    tester,
  ) async {
    var toggled = false;
    await pumpEmbeddedMenu(
      tester,
      collapsed: true,
      onToggle: () => toggled = true,
    );

    expect(find.byTooltip('Toate cântările'), findsOneWidget);
    expect(find.byTooltip('Istoric cântări'), findsOneWidget);
    expect(find.byTooltip('Cântări pe categorii'), findsOneWidget);
    expect(find.byTooltip('Listele mele'), findsOneWidget);
    expect(find.byTooltip('Conectare cu Google'), findsOneWidget);
    expect(find.byIcon(Icons.login), findsOneWidget);
    expect(find.byIcon(Icons.account_circle_outlined), findsNothing);
    expect(find.byIcon(Icons.logout), findsNothing);
    expect(find.text('Afișează tonalități'), findsNothing);
    expect(find.text('Opțiuni partituri'), findsNothing);
    expect(find.text('Actualizare cântări'), findsNothing);

    await tester.tap(find.byTooltip('Deschide meniul'));
    expect(toggled, isTrue);
  });

  testWidgets('the rail marks the selected section and switches on tap', (
    tester,
  ) async {
    WebSection? selected;
    await tester.pumpWidget(MaterialApp(
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
          BlocProvider(create: (_) => AuthCubit()),
        ],
        child: SideMenu(
          embedded: true,
          collapsed: true,
          selectedSection: WebSection.history,
          onSelectSection: (section) => selected = section,
          syncBooks: () {},
          goToSongsHistory: () {},
          goToCategories: () {},
          goToCustomLists: () {},
          goToMusicSheetSettings: () {},
          onLogin: () {},
          onLogout: () {},
        ),
      ),
    ));

    final history = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.history),
    );
    final home = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.home),
    );
    expect(history.isSelected, isTrue);
    expect(home.isSelected, isFalse);

    await tester.tap(find.byTooltip('Toate cântările'));
    expect(selected, WebSection.songs);
  });

  testWidgets('an open web menu hides the server song refresh', (tester) async {
    await pumpEmbeddedMenu(
      tester,
      collapsed: false,
      showSongRefresh: false,
      onToggle: () {},
    );
    await tester.pump();

    expect(find.text('Afișează tonalități'), findsOneWidget);
    expect(find.text('Opțiuni partituri'), findsOneWidget);
    expect(find.text('Actualizare cântări'), findsNothing);
  });

  testWidgets('light-theme rail icons use the app accent, not bright cyan',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: appThemeData[AppTheme.Light],
      home: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ShowKeySignaturesCubit()),
          BlocProvider(create: (_) => ShowPlayHistoryCubit()),
          BlocProvider(create: (_) => AuthCubit()),
        ],
        child: SideMenu(
          embedded: true,
          collapsed: true,
          selectedSection: WebSection.songs,
          onSelectSection: (_) {},
          syncBooks: () {},
          goToSongsHistory: () {},
          goToCategories: () {},
          goToCustomLists: () {},
          goToMusicSheetSettings: () {},
          onLogin: () {},
          onLogout: () {},
        ),
      ),
    ));
    await tester.pump();

    final selected = tester.widget<Icon>(find.byIcon(Icons.home));
    final unselected = tester.widget<Icon>(find.byIcon(Icons.history));
    expect(selected.color, COLOR_DARKER_BLUE);
    expect(unselected.color, isNot(COLOR_BLUE));
    expect(selected.color, isNot(COLOR_BLUE));
  });

  testWidgets('shows play history when it was unlocked before', (tester) async {
    SharedPreferences.setMockInitialValues({
      PREFS_PLAY_HISTORY_MENU_UNLOCKED: true,
    });

    await openMenu(tester);

    expect(find.text('Afișează istoricul cântărilor'), findsOneWidget);
  });
}
