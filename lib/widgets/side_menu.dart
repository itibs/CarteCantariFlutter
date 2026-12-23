import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/play_history_menu_unlock.dart';
import 'package:ccc_flutter/services/sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SideMenu extends StatefulWidget {
  final VoidCallback syncBooks;
  final VoidCallback goToSongsHistory;
  final VoidCallback goToCategories;
  final VoidCallback goToCustomLists;
  final VoidCallback goToMusicSheetSettings;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  SideMenu(
      {Key? key,
      required this.syncBooks,
      required this.goToSongsHistory,
      required this.goToCategories,
      required this.goToCustomLists,
      required this.goToMusicSheetSettings,
      required this.onLogin,
      required this.onLogout})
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
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            GestureDetector(
              onTap: _onTitleTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                color: COLOR_DARKER_BLUE,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.paddingOf(context).top + 24,
                  16,
                  24,
                ),
                child: const Text(
                  'Carte Cântări Carol',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.history),
              title: Text(
                'Istoric cântări',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: widget.goToSongsHistory,
            ),
            ListTile(
              leading: Icon(Icons.account_tree),
              title: Text(
                'Cântări pe categorii',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: widget.goToCategories,
            ),
            ListTile(
              leading: Icon(Icons.playlist_play),
              title: Text(
                'Listele mele',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: widget.goToCustomLists,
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
