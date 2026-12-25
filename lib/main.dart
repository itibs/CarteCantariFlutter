import 'package:ccc_flutter/blocs/auth/auth_cubit.dart';
import 'package:ccc_flutter/blocs/settings/allow_cor_music_sheets/allow_cor_music_sheets.dart';
import 'package:ccc_flutter/blocs/settings/allow_jubilate_music_sheets/allow_jubilate_music_sheets.dart';

import 'blocs/settings/show_key_signatures/show_key_signatures.dart';
import 'blocs/settings/show_play_history/show_play_history.dart';
import 'services/pitch_sound_service.dart';
import 'services/song_media_session.dart';
import 'services/sync_service.dart';
import 'services/web_song_hash_link.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import 'blocs/theme/theme_bloc.dart';
import 'widgets/common/web_content_frame.dart';
import 'widgets/common/web_page_transitions.dart';
import 'widgets/common/web_section.dart';
import 'widgets/main_screen/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureWebSongHash();
  await SongMediaSession.instance.init();

  // The blocs are created up front (instead of inside the provider tree) so
  // the SyncService can refresh them when remote account data is applied.
  final themeBloc = ThemeBloc();
  final showKeySignaturesCubit = ShowKeySignaturesCubit();
  final showPlayHistoryCubit = ShowPlayHistoryCubit();
  final allowJubilateCubit = AllowJubilateMusicSheetsCubit();
  final allowCorCubit = AllowCorMusicSheetsCubit();
  final authCubit = AuthCubit();

  SyncService.instance = SyncService(
    authCubit: authCubit,
    themeBloc: themeBloc,
    showKeySignaturesCubit: showKeySignaturesCubit,
    allowJubilateCubit: allowJubilateCubit,
    allowCorCubit: allowCorCubit,
  );

  runApp(
    MyApp(
      themeBloc: themeBloc,
      showKeySignaturesCubit: showKeySignaturesCubit,
      showPlayHistoryCubit: showPlayHistoryCubit,
      allowJubilateCubit: allowJubilateCubit,
      allowCorCubit: allowCorCubit,
      authCubit: authCubit,
    ),
  );
}

class MyApp extends StatefulWidget {
  final ThemeBloc themeBloc;
  final ShowKeySignaturesCubit showKeySignaturesCubit;
  final ShowPlayHistoryCubit showPlayHistoryCubit;
  final AllowJubilateMusicSheetsCubit allowJubilateCubit;
  final AllowCorMusicSheetsCubit allowCorCubit;
  final AuthCubit authCubit;

  MyApp({
    Key? key,
    required this.themeBloc,
    required this.showKeySignaturesCubit,
    required this.showPlayHistoryCubit,
    required this.allowJubilateCubit,
    required this.allowCorCubit,
    required this.authCubit,
  }) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final DismissiblePopupObserver _popupObserver = DismissiblePopupObserver();
  final WebRouteStack _webRoutes = WebRouteStack();
  final WebMenuController _webMenu = WebMenuController();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: widget.themeBloc),
        BlocProvider.value(value: widget.showKeySignaturesCubit),
        BlocProvider.value(value: widget.showPlayHistoryCubit),
        BlocProvider.value(value: widget.allowJubilateCubit),
        BlocProvider.value(value: widget.allowCorCubit),
        BlocProvider.value(value: widget.authCubit),
      ],
      child: Provider(
        create: (context) => PitchSoundService(),
        child: BlocBuilder<ThemeBloc, ThemeState>(
          bloc: widget.themeBloc,
          builder: (context, state) {
            return MaterialApp(
              navigatorKey: _navigatorKey,
              navigatorObservers: [
                _popupObserver,
                if (kIsWeb) _webRoutes,
              ],
              title: 'Carte Cantari',
              theme: kIsWeb
                  ? state.themeData
                      .copyWith(pageTransitionsTheme: webPageTransitionsTheme)
                  : state.themeData,
              debugShowCheckedModeBanner: false,
              builder: (context, child) {
                final content = child ?? const SizedBox.shrink();
                if (!kIsWeb) return content;
                return WebMenuScope(
                  controller: _webMenu,
                  child: WebRouteStackScope(
                    stack: _webRoutes,
                    child: WebAppFrame(
                      observer: _popupObserver,
                      onGutterTap: () => _popupObserver
                          .dismissIfPopup(_navigatorKey.currentState),
                      child: content,
                    ),
                  ),
                );
              },
              home: MainScreen(),
            );
          },
        ),
      ),
    );
  }
}
