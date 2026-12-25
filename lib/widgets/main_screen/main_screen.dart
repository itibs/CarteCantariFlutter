import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/allow_cor_music_sheets/allow_cor_music_sheets.dart';
import 'package:ccc_flutter/blocs/settings/allow_jubilate_music_sheets/allow_jubilate_music_sheets.dart';
import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/blocs/theme/app_themes.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/services/songs_history_service.dart';
import 'package:ccc_flutter/services/sync_service.dart';
import 'package:ccc_flutter/services/web_song_hash.dart';
import 'package:ccc_flutter/services/web_song_hash_link.dart';
import 'package:ccc_flutter/widgets/auth/web_sign_in_dialog.dart';
import 'package:ccc_flutter/widgets/categories_screen/categories_screen.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:ccc_flutter/widgets/common/search_box.dart';
import 'package:ccc_flutter/widgets/common/song_list.dart';
import 'package:ccc_flutter/widgets/common/song_list_share.dart';
import 'package:ccc_flutter/widgets/main_screen/horizontal_button.dart';
import 'package:ccc_flutter/widgets/music_sheet_settings_screen/music_sheet_settings_screen.dart';
import 'package:ccc_flutter/widgets/common/web_content_frame.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/side_menu.dart';
import 'package:ccc_flutter/widgets/songs_history_screen/songs_history_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/book.dart';
import '../song_screen/song_screen.dart';
import 'dart:async';
import 'dart:developer' as developer;

class MainScreen extends StatefulWidget {
  MainScreen({Key? key}) : super(key: key);

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _sectionNavigator = GlobalKey<NavigatorState>();
  final _sectionRoutes = WebRouteStack();
  WebSection _section = WebSection.songs;
  bool? _wasPinnedMenu;
  final _txtController = TextEditingController();
  var _books = <Book>[];
  var _songs = Future(() => Set<Song>());
  var _crtBookId = ALL_SONGS_BOOK_ID;
  var _searchString = "";
  List<SongSummary>? _searchLyricsResults;
  BookService _bookService;
  SongsHistoryService _songsHistoryService;
  FToast _fToast;
  bool _appliedInitialSongHash = false;
  bool _songRouteOpen = false;
  String? _openSongId;
  bool _syncingSongHash = false;

  _MainScreenState()
      : _bookService = new BookService(),
        _songsHistoryService = new SongsHistoryService(),
        _fToast = FToast();

  String _getBookTitleById(String bookId) {
    return _books.firstWhere((book) => book.id == bookId).title;
  }

  Future<bool> _loadBooks({bool forceResync = false}) async {
    var count = 0;
    await for (var bookPackage
        in _bookService.getBookPackage(forceResync: forceResync)) {
      count++;
      setState(() {
        _books = bookPackage.books;
        _songs = bookPackage.songs;
      });
    }

    if (kIsWeb) {
      await _applyInitialSongHash();
    }

    return count > 0;
  }

  Future<bool> _syncBooks() async {
    return await _loadBooks(forceResync: true);
  }

  void _searchLyrics() async {
    final songs = _books.firstWhere((b) => b.id == _crtBookId).songSummaries;
    final fullSongs = await _songs;
    final filteredSongs = songs.where((SongSummary song) {
      return _searchString == "" ||
          song.searchableTitle.contains(_searchString) ||
          fullSongs.lookup(song)!.searchableText.contains(_searchString);
    }).toList();
    setState(() {
      _searchLyricsResults = filteredSongs;
    });
  }

  void _changeBook(String? value) {
    if (value == null) {
      return;
    }
    setState(() {
      _crtBookId = value;
    });
    if (_searchLyricsResults != null) {
      _searchLyrics();
    }
  }

  List<SongSummary> _getFilteredSongs() {
    if (_books.length == 0) {
      return [];
    }
    final List<SongSummary> songs =
        _books.firstWhere((b) => b.id == _crtBookId).songSummaries;
    final numberSongs = songs
        .where((SongSummary song) => song.number.toString() == _searchString)
        .toList();

    final otherSongs = songs
        .where((SongSummary song) =>
            song.number.toString() != _searchString &&
            (_searchString == "" ||
                song.searchableTitle.contains(_searchString)))
        .toList();

    return numberSongs + otherSongs;
  }

  @override
  void initState() {
    super.initState();

    _fToast.init(context);

    SharedPreferences.getInstance().then((prefs) {
      BlocProvider.of<ThemeBloc>(context).add(ThemeLoaded(
          theme: AppTheme.values[prefs.getInt(PREFS_APP_THEME_KEY) ?? 0]));
      context
          .read<ShowKeySignaturesCubit>()
          .setValue(prefs.getBool(PREFS_SETTINGS_SHOW_KEY_SIGNATURES) ?? false);
      final playHistoryUnlocked =
          prefs.getBool(PREFS_PLAY_HISTORY_MENU_UNLOCKED) ?? false;
      context.read<ShowPlayHistoryCubit>().setValue(
            playHistoryUnlocked &&
                (prefs.getBool(PREFS_SETTINGS_SHOW_PLAY_HISTORY) ?? false),
          );
      context
          .read<AllowJubilateMusicSheetsCubit>()
          .setValue(prefs.getBool(PREFS_ALLOW_JUBILATE) ?? false);
      context
          .read<AllowCorMusicSheetsCubit>()
          .setValue(prefs.getBool(PREFS_ALLOW_COR) ?? false);
    });
    developer.log("${DateTime.now()} Init state");
    if (kIsWeb) {
      listenToSongHash(_onSongHashChanged);
    }
    _loadBooks();

    // Cloud sync: reflect remotely-applied favorites and custom lists in the
    // loaded books, then restore the persisted signed-in state (offline-safe)
    // and run an opportunistic background sync.
    SyncService.instance?.onSyncedDataApplied = () {
      _bookService.reloadFavorites();
      _bookService.reloadCustomLists();
      _loadBooks();
    };
    context
        .read<AuthCubit>()
        .load()
        .then((_) => SyncService.instance?.onAppStart());
  }

  Future<void> _handleLogin() async {
    final authCubit = context.read<AuthCubit>();
    GoogleSignInAccount? account;
    try {
      if (kIsWeb) {
        // The rendered Google button needs the SDK to be initialized.
        await authCubit.ensureInitialized();
        account = await showDialog<GoogleSignInAccount>(
          context: context,
          builder: (_) => WebSignInDialog(authCubit: authCubit),
        );
      } else {
        account = await authCubit.signInInteractive();
      }
    } catch (e) {
      showToast("Conectarea cu Google a eșuat. Încearcă mai târziu.", _fToast);
      return;
    }
    if (account == null) {
      // User canceled.
      return;
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      await authCubit.signOut();
      showToast("Conectarea cu Google a eșuat. Încearcă mai târziu.", _fToast);
      return;
    }
    final sessionReady = await SyncService.instance!.openSession(idToken);
    if (!sessionReady) {
      await authCubit.signOut();
      showToast(
          "A apărut o eroare la sincronizare.\nVerifică dacă ai conexiune la internet și încearcă din nou.",
          _fToast);
      return;
    }

    final ok =
        await SyncService.instance!.handleSignedIn(askImport: _askImport);
    if (!ok) {
      await authCubit.signOut();
      showToast(
          "A apărut o eroare la sincronizare.\nVerifică dacă ai conexiune la internet și încearcă din nou.",
          _fToast);
      return;
    }
    await authCubit.completeSignIn(account);
    showToast("Conectat ca ${account.email}", _fToast);
  }

  Future<bool> _askImport() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text("Prima conectare"),
        content: Text(
            "Vrei să muți în acest cont lista de favorite, listele personalizate, setările și accesul la partituri de pe acest dispozitiv?\n\n"
            "Dacă le muți, ele vor fi disponibile doar cât timp ești conectat: după deconectare, aplicația revine la setările inițiale.\n\n"
            "Dacă nu, contul pornește gol, iar datele rămân pe dispozitiv pentru folosirea fără cont."),
        actions: [
          TextButton(
            child: Text("Nu, cont gol"),
            onPressed: () => Navigator.pop(context, false),
          ),
          TextButton(
            child: Text("Mută în cont"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text("Deconectare"),
            content: Text(
                "Te deconectezi de la contul Google?\nDatele contului vor rămâne salvate în cloud."),
            actions: [
              TextButton(
                child: Text("Anulează"),
                onPressed: () => Navigator.pop(context, false),
              ),
              TextButton(
                child: Text("Deconectare"),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) {
      return;
    }

    final ok = await SyncService.instance!.handleSignOut();
    if (!ok) {
      final expired = context.read<AuthCubit>().state.needsReauth;
      showToast(
          expired
              ? "Sesiunea a expirat. Conectează-te din nou ca să salvăm modificările, apoi te poți deconecta."
              : "Deconectarea necesită internet pentru a salva modificările nesincronizate.",
          _fToast);
      return;
    }
    await context.read<AuthCubit>().signOut();
    showToast("Te-ai deconectat", _fToast);
  }

  /// Rebuilds the pinned custom-list virtual books from the service state.
  /// Called when returning from screens that may have changed the lists.
  Future<void> _refreshCustomListBooks() async {
    if (_books.isEmpty) {
      return;
    }
    final allSongs =
        _books.firstWhere((b) => b.id == ALL_SONGS_BOOK_ID).songSummaries;
    final listBooks = await _bookService.buildPinnedListBooks(allSongs);
    if (!mounted) {
      return;
    }
    setState(() {
      _books = _books
          .where((b) => !b.id.startsWith(CUSTOM_LIST_ID_PREFIX))
          .toList()
        ..addAll(listBooks);
      if (!_books.any((b) => b.id == _crtBookId)) {
        _crtBookId = ALL_SONGS_BOOK_ID;
      }
    });
  }

  void _setFavorite(SongSummary favSong, bool value) {
    var favoritesBooks =
        _books.where((book) => book.id == FAVORITES_ID).toList();
    if (favoritesBooks.isNotEmpty) {
      setState(() {
        if (value) {
          favoritesBooks.first.songSummaries.add(favSong);
        } else {
          favoritesBooks.first.songSummaries.remove(favSong);
        }
      });
    }
  }

  bool get _isCustomListSelected =>
      _crtBookId.startsWith(CUSTOM_LIST_ID_PREFIX);

  List<SongSummary> get _currentBookSongs =>
      _books.firstWhere((b) => b.id == _crtBookId).songSummaries;

  Future<void> _shareCurrentCustomList() async {
    await shareSongList(_currentBookSongs);
  }

  @override
  void dispose() {
    if (kIsWeb) {
      stopListeningToSongHash();
    }
    super.dispose();
  }

  /// Opens the song named by the URL hash once the catalog is ready.
  Future<void> _applyInitialSongHash() async {
    if (_appliedInitialSongHash) {
      return;
    }
    final songs = await _songs;
    if (songs.isEmpty) {
      return;
    }
    _appliedInitialSongHash = true;
    await _syncRouteToSongHash();
  }

  Route<dynamic>? _topRoute(NavigatorState? nav) {
    if (nav == null) {
      return null;
    }
    Route<dynamic>? top;
    nav.popUntil((route) {
      top = route;
      return true;
    });
    return top;
  }

  bool _songRouteVisible() {
    if (_songRouteOpen) {
      return true;
    }
    if (_topRoute(_sectionNavigator.currentState)?.settings.name ==
        WebRouteNames.song) {
      return true;
    }
    return _topRoute(Navigator.maybeOf(context))?.settings.name ==
        WebRouteNames.song;
  }

  String? _visibleSongId() {
    if (_openSongId != null) {
      return _openSongId;
    }
    final sectionTop = _topRoute(_sectionNavigator.currentState);
    if (sectionTop?.settings.name == WebRouteNames.song) {
      return sectionTop!.settings.arguments as String?;
    }
    final rootTop = _topRoute(Navigator.maybeOf(context));
    if (rootTop?.settings.name == WebRouteNames.song) {
      return rootTop!.settings.arguments as String?;
    }
    return null;
  }

  void _onSongHashChanged() {
    if (!_appliedInitialSongHash) {
      return;
    }
    _syncRouteToSongHash();
  }

  /// Matches the visible song to the current hash. Unknown or missing hashes
  /// leave the start screen in place.
  Future<void> _syncRouteToSongHash() async {
    if (!kIsWeb || !mounted || _syncingSongHash) {
      return;
    }
    _syncingSongHash = true;
    try {
      final songId = currentSongIdFromHash();
      if (songId == null) {
        _popSongRouteIfOpen();
        return;
      }
      if (_songRouteVisible() && _visibleSongId() == songId) {
        return;
      }
      final songs = await _songs;
      if (!mounted) {
        return;
      }
      final song = songById(songs, songId);
      if (song == null) {
        _popSongRouteIfOpen();
        return;
      }
      if (_songRouteVisible()) {
        _popSongRouteIfOpen();
      }
      // Do not wait for the song to close: book loading must finish, and a
      // later hash change still needs to run.
      unawaited(_openSong(song));
    } finally {
      _syncingSongHash = false;
    }
  }

  void _popSongRouteIfOpen() {
    if (!mounted || !_songRouteVisible()) {
      return;
    }
    final sectionNav = _sectionNavigator.currentState;
    if (_topRoute(sectionNav)?.settings.name == WebRouteNames.song &&
        sectionNav!.canPop()) {
      sectionNav.pop();
      return;
    }
    final nav = Navigator.of(context);
    if (_topRoute(nav)?.settings.name == WebRouteNames.song && nav.canPop()) {
      nav.pop();
    }
  }

  Future<void> _openSong(Song song) async {
    _songsHistoryService.addSong(song.id);
    _songRouteOpen = true;
    _openSongId = song.id;
    await _pushBesideMenu(WebPageRoute<void>(
      settings: RouteSettings(name: WebRouteNames.song, arguments: song.id),
      builder: (context) => SongScreen(
        song: song,
        bookService: _bookService,
        setFavorite: _setFavorite,
      ),
    ));
    // A hash change can open another song before this route finishes closing.
    if (_openSongId == song.id) {
      _songRouteOpen = false;
      _openSongId = null;
    }
    await _refreshCustomListBooks();
  }

  void _closeDrawerIfOpen() {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  /// Pushes onto the section navigator so the side rail stays on screen.
  /// Phone and narrow web have no section navigator, so the root is used.
  Future<T?> _pushBesideMenu<T>(Route<T> route) {
    final sectionNav = _sectionNavigator.currentState;
    if (sectionNav != null) return sectionNav.push(route);
    return Navigator.of(context).push(route);
  }

  WebPageRoute<void> _pageRoute(String name, WidgetBuilder builder) {
    return WebPageRoute<void>(
      settings: RouteSettings(name: name),
      builder: builder,
    );
  }

  WebPageRoute<void> _sectionRootRoute(WebSection section) {
    final name = switch (section) {
      WebSection.history => WebRouteNames.history,
      WebSection.categories => WebRouteNames.categories,
      WebSection.lists => WebRouteNames.lists,
      WebSection.songs => WebRouteNames.history,
    };
    return _pageRoute(name, (context) => _sectionScreen(section));
  }

  /// Moves pages that were pushed over the drawer layout onto the side rail.
  void _adoptRootPagesIntoRail() {
    if (!mounted || !webSideMenuPinned(context)) return;
    final stack = WebRouteStackScope.maybeOf(context);
    if (stack == null) return;
    final routes = stack.snapshot;
    if (routes.length <= 1) return;
    final above = routes.skip(1).toList();
    if (above.any((route) => route is! WebPageRoute && route is! PopupRoute)) {
      return;
    }
    final pages = above.whereType<WebPageRoute>().toList();
    if (pages.isEmpty) return;

    final moved = [
      for (final page in pages)
        (builder: page.builder, settings: page.settings),
    ];
    Navigator.of(context).popUntil((route) => route.isFirst);

    final section =
        webSectionForRouteName(moved.first.settings.name) ?? WebSection.songs;
    final rest = section == WebSection.songs ? moved : moved.skip(1).toList();
    setState(() => _section = section);
    if (rest.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = _sectionNavigator.currentState;
      if (nav == null) return;
      for (final page in rest) {
        nav.push(WebPageRoute<dynamic>(
          builder: page.builder,
          settings: page.settings,
        ));
      }
    });
  }

  /// Puts rail pages back on the root navigator when the window becomes narrow.
  void _releaseRailPagesToRoot() {
    final section = _section;
    final pushed = _sectionRoutes.snapshot.whereType<WebPageRoute>().toList();
    final moved = [
      for (final page in pushed)
        (builder: page.builder, settings: page.settings),
    ];
    _section = WebSection.songs;
    if (section == WebSection.songs && moved.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = Navigator.of(context);
      if (section != WebSection.songs) {
        nav.push(_sectionRootRoute(section));
      }
      for (final page in moved) {
        nav.push(WebPageRoute<dynamic>(
          builder: page.builder,
          settings: page.settings,
        ));
      }
    });
  }

  void _selectSection(WebSection section) {
    _sectionNavigator.currentState?.popUntil((route) => route.isFirst);
    if (section == _section) return;
    setState(() => _section = section);
  }

  Widget _sectionScreen(WebSection section) {
    return FutureBuilder<Set<Song>>(
      future: _songs,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final songs = snapshot.data!;
        switch (section) {
          case WebSection.history:
            return SongsHistoryScreen(
              songs: songs,
              bookService: _bookService,
              setFavorite: _setFavorite,
            );
          case WebSection.categories:
            return CategoriesScreen(
              songs: songs,
              bookService: _bookService,
              setFavorite: _setFavorite,
            );
          case WebSection.lists:
            return CustomListsScreen(
              songs: songs,
              bookService: _bookService,
              setFavorite: _setFavorite,
            );
          case WebSection.songs:
            return const SizedBox.shrink();
        }
      },
    );
  }

  Widget _hostSection({required bool active, required Widget songsPage}) {
    if (!active) return songsPage;
    return WebSectionNavigation(
      selected: _section,
      select: _selectSection,
      child: WebSectionSwitcher(
        navigatorKey: _sectionNavigator,
        section: _section,
        songsPage: songsPage,
        otherPage: _sectionScreen(_section),
        observers: [_sectionRoutes],
      ),
    );
  }

  Widget _buildSideMenu({
    required bool embedded,
    bool collapsed = false,
    VoidCallback? onToggle,
    WebSection? selectedSection,
    ValueChanged<WebSection>? onSelectSection,
  }) {
    return SideMenu(
      embedded: embedded,
      collapsed: collapsed,
      showSongRefresh: !kIsWeb,
      onToggle: onToggle,
      selectedSection: selectedSection,
      onSelectSection: onSelectSection,
      syncBooks: () => _syncBooks().then((success) => showToast(
          success
              ? "Cântările au fost actualizate"
              : "A apărut o eroare la actualizare.\nVerifică dacă ai conexiune la internet.",
          _fToast)),
      goToSongsHistory: () async {
        final fullSongs = await _songs;
        _pushBesideMenu(_pageRoute(
          WebRouteNames.history,
          (context) => SongsHistoryScreen(
            songs: fullSongs,
            bookService: _bookService,
            setFavorite: _setFavorite,
          ),
        )).then((_) => _refreshCustomListBooks());
        return;
      },
      goToCategories: () async {
        final fullSongs = await _songs;
        _pushBesideMenu(_pageRoute(
          WebRouteNames.categories,
          (context) => CategoriesScreen(
            songs: fullSongs,
            bookService: _bookService,
            setFavorite: _setFavorite,
          ),
        )).then((_) => _refreshCustomListBooks());
        return;
      },
      goToCustomLists: () async {
        final fullSongs = await _songs;
        _pushBesideMenu(_pageRoute(
          WebRouteNames.lists,
          (context) => CustomListsScreen(
            songs: fullSongs,
            bookService: _bookService,
            setFavorite: _setFavorite,
          ),
        )).then((_) => _refreshCustomListBooks());
        return;
      },
      goToMusicSheetSettings: () async {
        _pushBesideMenu(_pageRoute(
          WebRouteNames.settings,
          (context) => MusicSheetSettingsScreen(
            songs: _songs,
          ),
        ));
        return;
      },
      onLogin: () {
        _closeDrawerIfOpen();
        _handleLogin();
      },
      onLogout: () {
        _closeDrawerIfOpen();
        _handleLogout();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!kIsWeb) return;
    final pinned =
        WebMenuScope.maybeOf(context) != null && webSideMenuPinned(context);
    final wasPinned = _wasPinnedMenu;
    _wasPinnedMenu = pinned;
    if (wasPinned == null || wasPinned == pinned) return;
    if (pinned) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _adoptRootPagesIntoRail();
      });
    } else {
      _releaseRailPagesToRoot();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final webMenu = WebMenuScope.maybeOf(context);
    final pinnedMenu = kIsWeb && webMenu != null && webSideMenuPinned(context);

    return WebHomeLayout(
      pinned: pinnedMenu,
      menuWidth: webMenu?.width ?? kWebSideMenuRailWidth,
      menu: pinnedMenu
          ? _buildSideMenu(
              embedded: true,
              collapsed: !webMenu.expanded,
              onToggle: webMenu.toggle,
              selectedSection: _section,
              onSelectSection: _selectSection,
            )
          : const SizedBox.shrink(),
      page: _hostSection(
        active: pinnedMenu,
        songsPage: Scaffold(
          // The wide layout has no drawer. A global key here collides when a
          // fast section change still has the previous list in the fade.
          key: pinnedMenu ? null : _scaffoldKey,
          drawer: pinnedMenu ? null : _buildSideMenu(embedded: false),
          appBar: AppBar(
            title: DropdownButton<String>(
              value: _crtBookId,
              isExpanded: true,
              dropdownColor: Theme.of(context).appBarTheme.backgroundColor,
              iconEnabledColor:
                  Theme.of(context).primaryTextTheme.titleLarge!.color,
              onChanged: _changeBook,
              items: _books.map((Book book) {
                return DropdownMenuItem<String>(
                    value: book.id,
                    child: Row(
                      children: <Widget>[
                        book.id == FAVORITES_ID
                            ? Padding(
                                padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
                                child: Icon(Icons.star,
                                    color: isDark
                                        ? COLOR_DARK_FAVORITE
                                        : COLOR_FAVORITE))
                            : book.id.startsWith(CUSTOM_LIST_ID_PREFIX)
                                ? Padding(
                                    padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
                                    child: Icon(Icons.playlist_play,
                                        color: Colors.white))
                                : Container(),
                        Flexible(
                          child: Text(
                            _getBookTitleById(book.id),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22.0,
                              color: Colors.white,
                              fontWeight: book.id == _crtBookId
                                  ? FontWeight.bold
                                  : FontWeight.w300,
                            ),
                          ),
                        ),
                      ],
                    ));
              }).toList(),
              underline: Container(),
            ),
            actions: <Widget>[
              if (_isCustomListSelected && _currentBookSongs.isNotEmpty)
                IconButton(
                  tooltip: 'Distribuie',
                  icon: Icon(Icons.share),
                  onPressed: _shareCurrentCustomList,
                  iconSize: 30.0,
                ),
              Padding(
                child: IconButton(
                  icon: Icon(Icons.tonality),
                  onPressed: () {
                    BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
                  },
                  iconSize: 30.0,
                ),
                padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
              )
            ],
          ),
          body: SafeArea(
            // The app bar already clears the status bar. In landscape the
            // camera cutout sits on the side. The system home buttons cover
            // the bottom in both orientations, so the list stays above them
            // and the rows remain tappable.
            top: false,
            left: landscape,
            right: landscape,
            bottom: true,
            child: Column(
              children: <Widget>[
                Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
                    child: LayoutBuilder(builder: (context, constraints) {
                      if (constraints.maxWidth < 450) {
                        return Column(
                          verticalDirection: VerticalDirection.up,
                          children: <Widget>[
                            HorizontalButton(
                              callback: _searchLyrics,
                              visible: _searchLyricsResults == null &&
                                  _searchString.trim().length > 0,
                              text: "Caută în versuri",
                              color: COLOR_DARKER_BLUE,
                              darkColor:
                                  COLOR_LIGHT_BLUE.withValues(alpha: 0.4),
                            ),
                            HorizontalButton(
                              callback: () => _changeBook(ALL_SONGS_BOOK_ID),
                              visible: _crtBookId != ALL_SONGS_BOOK_ID &&
                                  _searchString.trim().length > 0,
                              text: "Caută în toate cărțile",
                              color: COLOR_DARKER_BLUE,
                              darkColor:
                                  COLOR_LIGHT_BLUE.withValues(alpha: 0.4),
                            ),
                            SearchBox(
                                txtController: _txtController,
                                onTextChanged: (text) => setState(() {
                                      _searchString = getSearchable(text);
                                      _searchLyricsResults = null;
                                    }),
                                onClear: () => setState(() {
                                      _searchString = "";
                                      _searchLyricsResults = null;
                                    })),
                          ],
                        );
                      }
                      return Row(
                        children: <Widget>[
                          Expanded(
                            child: SearchBox(
                                txtController: _txtController,
                                onTextChanged: (text) => setState(() {
                                      _searchString = getSearchable(text);
                                      _searchLyricsResults = null;
                                    }),
                                onClear: () => setState(() {
                                      _searchString = "";
                                      _searchLyricsResults = null;
                                    })),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(5, 0, 5, 0),
                            child: HorizontalButton(
                              callback: _searchLyrics,
                              visible: _searchLyricsResults == null &&
                                  _searchString.trim().length > 0,
                              text: "Versuri",
                              color: COLOR_DARKER_BLUE,
                              darkColor:
                                  COLOR_LIGHT_BLUE.withValues(alpha: 0.4),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(5, 0, 5, 0),
                            child: HorizontalButton(
                              callback: () => _changeBook(ALL_SONGS_BOOK_ID),
                              visible: _crtBookId != ALL_SONGS_BOOK_ID &&
                                  _searchString.trim().length > 0,
                              text: "Toate cărțile",
                              color: COLOR_DARKER_BLUE,
                              darkColor:
                                  COLOR_LIGHT_BLUE.withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      );
                    })),
                Expanded(
                  child: SongList(
                    songs: _searchLyricsResults ?? _getFilteredSongs(),
                    onTap: (SongSummary song) async {
                      final fullSongs = await _songs;
                      await _openSong(fullSongs.lookup(song)!);
                    },
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
