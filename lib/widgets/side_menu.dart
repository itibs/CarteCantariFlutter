import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/play_history_menu_unlock.dart';
import 'package:ccc_flutter/services/sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accent used by the rest of the app: dark teal in the light theme, bright
/// cyan in the dark theme.
Color sideMenuAccentColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? COLOR_BLUE
      : COLOR_DARKER_BLUE;
}

/// Icon color for the side rail and the expanded web menu.
Color sideMenuIconColor(BuildContext context, {bool selected = false}) {
  if (selected) return sideMenuAccentColor(context);
  return Theme.of(context).colorScheme.onSurface;
}

class SideMenu extends StatefulWidget {
  final VoidCallback syncBooks;
  final VoidCallback goToSongsHistory;
  final VoidCallback goToCategories;
  final VoidCallback goToCustomLists;
  final VoidCallback goToMusicSheetSettings;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  /// Draws the menu in the page layout. The drawer form covers the page.
  final bool embedded;

  /// Icon rail. Settings stay in the expanded menu.
  final bool collapsed;

  final VoidCallback? onToggle;

  /// Wide-web tab selection. Null on the phone drawer.
  final WebSection? selectedSection;
  final ValueChanged<WebSection>? onSelectSection;

  /// Web loads songs from the server on startup, so a manual refresh is unused.
  final bool showSongRefresh;

  SideMenu(
      {Key? key,
      required this.syncBooks,
      required this.goToSongsHistory,
      required this.goToCategories,
      required this.goToCustomLists,
      required this.goToMusicSheetSettings,
      required this.onLogin,
      required this.onLogout,
      this.embedded = false,
      this.collapsed = false,
      this.onToggle,
      this.selectedSection,
      this.onSelectSection,
      this.showSongRefresh = true})
      : super(key: key);

  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  final FToast _fToast = FToast();
  final PlayHistoryTitleTaps _titleTaps = PlayHistoryTitleTaps();
  var _playHistoryMenuUnlocked = false;

  @override
  void initState() {
    super.initState();
    _loadPlayHistoryUnlock();
  }

  Future<void> _loadPlayHistoryUnlock() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = prefs.getBool(PREFS_PLAY_HISTORY_MENU_UNLOCKED) ?? false;
    if (!mounted || !unlocked) return;
    setState(() => _playHistoryMenuUnlocked = true);
  }

  Future<void> _onTitleTap() async {
    if (_playHistoryMenuUnlocked) return;

    final remaining = _titleTaps.register(DateTime.now());
    if (remaining == null) return;

    if (remaining == 0) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PREFS_PLAY_HISTORY_MENU_UNLOCKED, true);
      await prefs.setBool(PREFS_SETTINGS_SHOW_PLAY_HISTORY, false);
      if (!mounted) return;
      context.read<ShowPlayHistoryCubit>().setValue(false);
      setState(() => _playHistoryMenuUnlocked = true);
      _toast('Istoricul cântărilor este acum disponibil.');
      return;
    }

    _toast(remaining == 1
        ? 'Mai este o atingere.'
        : 'Mai sunt $remaining atingeri.');
  }

  void _toast(String message) {
    _fToast.init(context);
    _fToast.removeQueuedCustomToasts();
    showToast(message, _fToast, ignorePointer: true);
  }

  @override
  Widget build(BuildContext context) {
    final showKeySignatures = context.watch<ShowKeySignaturesCubit>();
    final showPlayHistory = context.watch<ShowPlayHistoryCubit>();
    final authState = context.watch<AuthCubit>().state;
    final embedded = widget.embedded;
    final topInset = MediaQuery.paddingOf(context).top;
    if (embedded && widget.collapsed) {
      return _embed(_buildRail(authState, topInset));
    }
    final menu = ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        _buildHeader(embedded, topInset),
        if (widget.onSelectSection != null)
          _sectionTile(
            section: WebSection.songs,
            icon: Icons.home,
            label: 'Toate cântările',
          ),
        _sectionTile(
          section: WebSection.history,
          icon: Icons.history,
          label: 'Istoric cântări',
          onFallback: widget.goToSongsHistory,
        ),
        _sectionTile(
          section: WebSection.categories,
          icon: Icons.account_tree,
          label: 'Cântări pe categorii',
          onFallback: widget.goToCategories,
        ),
        _sectionTile(
          section: WebSection.lists,
          icon: Icons.playlist_play,
          label: 'Listele mele',
          onFallback: widget.goToCustomLists,
        ),
        CheckboxListTile(
            title: Text(
              'Afișează tonalități',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            value: showKeySignatures.state,
            onChanged: (value) {
              showKeySignatures.setValue(value);
              SyncService.instance?.notifyLocalChange();
            }),
        if (_playHistoryMenuUnlocked)
          CheckboxListTile(
              title: Text(
                'Afișează istoricul cântărilor',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Când a fost cântată ultima dată și cât de des',
                style: TextStyle(fontSize: 12),
              ),
              value: showPlayHistory.state,
              onChanged: showPlayHistory.setValue),
        ListTile(
          //leading: Icon(Icons.sync),
          title: Text(
            'Opțiuni partituri',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          onTap: widget.goToMusicSheetSettings,
        ),
        if (widget.showSongRefresh)
          ListTile(
            leading: Icon(Icons.sync),
            title: Text(
              'Actualizare cântări',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: widget.syncBooks,
          ),
        Divider(),
        if (!authState.signedIn)
          ListTile(
            leading: Icon(Icons.login),
            title: Text(
              'Conectare cu Google',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'Sincronizează favoritele, listele, setările și accesul la partituri între dispozitive.',
              style: TextStyle(fontSize: 12),
            ),
            onTap: widget.onLogin,
          )
        else ...[
          ListTile(
            leading: _buildAvatar(authState),
            title: Text(
              authState.displayName ?? authState.email ?? '',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: authState.displayName != null
                ? Text(
                    authState.email ?? '',
                    style: TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
          ),
          if (authState.needsReauth)
            ListTile(
              leading: Icon(Icons.login),
              title: Text(
                'Conectează-te din nou',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Sesiunea a expirat. Datele de pe telefon rămân aici.',
                style: TextStyle(fontSize: 12),
              ),
              onTap: widget.onLogin,
            ),
          ListTile(
            leading: Icon(Icons.logout),
            title: Text(
              'Deconectare',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: widget.onLogout,
          ),
        ],
      ],
    );

    if (!embedded) {
      final landscape =
          MediaQuery.orientationOf(context) == Orientation.landscape;
      return Drawer(
        child: SafeArea(
          // The header already pads for the status bar. In landscape the
          // camera cutout sits on the side. The home buttons cover the
          // bottom in both orientations, so the last menu rows stay tappable.
          top: false,
          left: landscape,
          right: landscape,
          bottom: true,
          child: menu,
        ),
      );
    }

    return _embed(menu);
  }

  Widget _buildHeader(bool embedded, double topInset) {
    final showToggle = embedded && widget.onToggle != null;
    final titleColor =
        embedded ? Theme.of(context).colorScheme.onSurface : Colors.white;
    final title = Text(
      'Carte Cântări Carol',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: titleColor,
        fontSize: embedded ? 20 : 25,
        fontWeight: FontWeight.w800,
        height: 1.2,
      ),
    );
    final header = Container(
      width: double.infinity,
      height: embedded ? topInset + kToolbarHeight : null,
      alignment: embedded ? Alignment.centerLeft : null,
      margin: EdgeInsets.only(bottom: embedded ? 0 : 8),
      color: embedded ? Colors.transparent : COLOR_DARKER_BLUE,
      padding: EdgeInsets.fromLTRB(
        16,
        embedded ? topInset : topInset + 24,
        showToggle ? 4 : 16,
        embedded ? 0 : 24,
      ),
      child: showToggle
          ? Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _onTitleTap,
                    behavior: HitTestBehavior.opaque,
                    child: title,
                  ),
                ),
                IconButton(
                  tooltip: 'Închide meniul',
                  color: titleColor,
                  icon: const Icon(Icons.menu_open),
                  onPressed: widget.onToggle,
                ),
              ],
            )
          : title,
    );
    if (showToggle) return header;
    return GestureDetector(
      onTap: _onTitleTap,
      behavior: HitTestBehavior.opaque,
      child: header,
    );
  }

  Widget _embed(Widget child) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: child,
    );
  }

  Widget _buildRail(AuthState authState, double topInset) {
    final iconColor = sideMenuIconColor(context);
    return Column(
      children: [
        SizedBox(
          height: topInset + kToolbarHeight,
          child: Padding(
            padding: EdgeInsets.only(top: topInset),
            child: IconButton(
              tooltip: 'Deschide meniul',
              color: iconColor,
              icon: const Icon(Icons.menu),
              onPressed: widget.onToggle,
            ),
          ),
        ),
        _railDestination(WebSection.songs, Icons.home, 'Toate cântările'),
        _railDestination(WebSection.history, Icons.history, 'Istoric cântări'),
        _railDestination(
            WebSection.categories, Icons.account_tree, 'Cântări pe categorii'),
        _railDestination(WebSection.lists, Icons.playlist_play, 'Listele mele'),
        const Spacer(),
        _railAccount(authState),
      ],
    );
  }

  Widget _sectionTile({
    required WebSection section,
    required IconData icon,
    required String label,
    VoidCallback? onFallback,
  }) {
    final selected = widget.selectedSection == section;
    final accent = sideMenuAccentColor(context);
    final iconColor = sideMenuIconColor(context, selected: selected);
    return ListTile(
      selected: selected,
      selectedColor: accent,
      selectedTileColor: accent.withValues(alpha: 0.16),
      leading: Icon(icon, color: iconColor),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      onTap: () {
        final select = widget.onSelectSection;
        if (select != null) {
          select(section);
        } else {
          onFallback?.call();
        }
      },
    );
  }

  Widget _railDestination(WebSection section, IconData icon, String tooltip) {
    final selected = widget.selectedSection == section;
    final accent = sideMenuAccentColor(context);
    final color = sideMenuIconColor(context, selected: selected);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: IconButton(
        tooltip: tooltip,
        isSelected: selected,
        style: IconButton.styleFrom(
          // The highlight otherwise fades out over 200ms, so the previous
          // tab stays highlighted while the new one is already selected.
          animationDuration: Duration.zero,
          backgroundColor: selected ? accent.withValues(alpha: 0.18) : null,
          foregroundColor: color,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon, color: color),
        iconSize: 26,
        onPressed: () => widget.onSelectSection?.call(section),
      ),
    );
  }

  Widget _railButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      color: sideMenuIconColor(context),
      icon: Icon(icon),
      iconSize: 26,
      onPressed: onPressed,
    );
  }

  Widget _railAccount(AuthState authState) {
    if (!authState.signedIn) {
      return _railButton(Icons.login, 'Conectare cu Google', widget.onLogin);
    }
    if (authState.needsReauth) {
      return _railButton(
          Icons.login, 'Conectează-te din nou', widget.onLogin);
    }
    final label = authState.displayName ?? authState.email ?? 'Cont';
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: widget.onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: _buildAvatar(authState),
        ),
      ),
    );
  }

  Widget _buildAvatar(AuthState authState) {
    final photoUrl = authState.photoUrl;
    if (photoUrl != null) {
      return CircleAvatar(
        backgroundImage: NetworkImage(photoUrl),
        // Ignore load failures (e.g. offline); the circle just stays empty.
        onBackgroundImageError: (_, __) {},
      );
    }
    final initialSource = authState.displayName ?? authState.email ?? "?";
    return CircleAvatar(
        child: Text(initialSource.substring(0, 1).toUpperCase()));
  }
}
