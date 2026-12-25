import 'dart:async';

import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/services/song_media_session.dart';
import 'package:ccc_flutter/services/sync_service.dart';
import 'package:ccc_flutter/services/web_song_hash_link.dart';
import 'package:ccc_flutter/widgets/common/app_scrollbar.dart';
import 'package:ccc_flutter/widgets/common/popup_menu_item_label.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:ccc_flutter/projection/open_projection_stub.dart'
    if (dart.library.js_interop) 'package:ccc_flutter/projection/open_projection_web.dart';

import 'music_sheet_body/music_sheet_body.dart';
import 'save_to_list_sheet.dart';
import 'song_audio_mini_player.dart';
import 'song_bar_actions.dart';
import 'text_body/song_body.dart';
import 'web_song_share_dialog.dart';

class SongScreen extends StatefulWidget {
  final Song song;
  final List<String>? musicSheet;
  final BookService bookService;
  final void Function(SongSummary, bool) setFavorite;

  SongScreen({
    Key? key,
    required this.song,
    required this.bookService,
    required this.setFavorite,
  })  : musicSheet = song.musicSheetPDFs ?? song.musicSheet,
        super(key: key);

  @override
  _SongScreenState createState() => _SongScreenState();
}

class _SongScreenState extends State<SongScreen> {
  double _textSize;
  bool _isFavorite;
  bool _isMusicSheetAvailable = false;
  bool _showMusicSheet = false;
  bool _showToolbar = true;
  bool _audioBarOpen = false;
  bool _hasStartedPlayback = false;
  String? _audioError;
  AudioPlayer? _songAudioPlayer;

  static const DEFAULT_TEXT_SIZE = 21.0;
  static const k = 1.2;

  _SongScreenState()
      : _isFavorite = false,
        _textSize = DEFAULT_TEXT_SIZE;

  @override
  void initState() {
    super.initState();
    setSongHash(widget.song.id);
    WakelockPlus.enable();
    if (widget.song.audioUrl != null) {
      _songAudioPlayer = AudioPlayer();
    }
    SharedPreferences.getInstance().then((prefs) {
      setState(() {
        _textSize = prefs.getDouble(PREFS_TEXT_SIZE_KEY) ?? DEFAULT_TEXT_SIZE;
        _isMusicSheetAvailable = isMusicSheetAvailable(
          prefs.getBool(PREFS_ALLOW_JUBILATE) ?? false,
          prefs.getBool(PREFS_ALLOW_COR) ?? false,
        );
      });
    });
    widget.bookService.checkIsFavorite(widget.song).then((result) {
      if (mounted) {
        setState(() {
          _isFavorite = result;
        });
      }
    });
  }

  @override
  void dispose() {
    clearSongHash(widget.song.id);
    SongMediaSession.instance.detachSync();
    _songAudioPlayer?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleToolbar() {
    // Hiding the bar is a phone gesture. On web the bar stays put.
    if (kIsWeb) return;
    setState(() {
      _showToolbar = !_showToolbar;
    });
  }

  @override
  Widget build(BuildContext context) {
    final _titleFont = TextStyle(
      fontSize: _textSize,
      fontWeight: FontWeight.bold,
    );

    final _titleWidget = Text(
      widget.song.fullTitle,
      overflow: TextOverflow.ellipsis,
      style: _titleFont,
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !_audioBarOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _closeAudioBar();
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return Scaffold(
                appBar: _showToolbar
                    ? AppBar(
                        centerTitle:
                            orientation == Orientation.landscape ? false : null,
                        title: orientation == Orientation.landscape
                            ? _titleWidget
                            : Container(),
                        actions: _appBarActions(
                          isDark,
                          barWidth: constraints.maxWidth,
                          horizontalPadding:
                              MediaQuery.paddingOf(context).horizontal,
                          reserveTitleWidth:
                              orientation == Orientation.landscape,
                        ),
                      )
                    : null,
                body: _showMusicSheet
                    ? (kIsWeb
                        ? MusicSheetBody.createMusicSheetBody(
                            widget.musicSheet!,
                          )
                        : _SheetChromeTap(
                            onTap: _toggleToolbar,
                            child: MusicSheetBody.createMusicSheetBody(
                              widget.musicSheet!,
                            ),
                          ))
                    : SafeArea(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 800),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                orientation == Orientation.portrait
                                    ? GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: kIsWeb ? null : _toggleToolbar,
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: Container(
                                            child: _titleWidget,
                                            padding: EdgeInsets.all(15),
                                            alignment: Alignment(0.0, 0.0),
                                            decoration: BoxDecoration(
                                              border: Border(
                                                bottom: BorderSide(
                                                  color: Theme.of(context)
                                                      .dividerColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                    : Container(),
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: kIsWeb ? null : _toggleToolbar,
                                    child: AppScrollbar(
                                      builder: (context, controller) =>
                                          SongBody(
                                        song: widget.song,
                                        textSize:
                                            _textSize * k - (k - 1) * 20.0,
                                        scrollController: controller,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                floatingActionButton: _isMusicSheetAvailable && _showToolbar
                    ? FloatingActionButton(
                        onPressed: () {
                          setState(() {
                            _showMusicSheet = !_showMusicSheet;
                            if (_showMusicSheet) {
                              _showToolbar = true;
                            }
                          });
                        },
                        shape: CircleBorder(),
                        backgroundColor:
                            Theme.of(context).appBarTheme.backgroundColor,
                        child: _showMusicSheet
                            ? const Icon(Icons.notes, color: Colors.white)
                            : const Icon(Icons.queue_music,
                                color: Colors.white),
                      )
                    : null,
                bottomNavigationBar: _audioBarOpen && _songAudioPlayer != null
                    ? SongAudioMiniPlayer(
                        player: _songAudioPlayer!,
                        showPlayHint: !_hasStartedPlayback,
                        errorMessage: _audioError,
                        onPlayed: () {
                          if (!_hasStartedPlayback) {
                            setState(() {
                              _hasStartedPlayback = true;
                            });
                          }
                        },
                        onClose: _closeAudioBar,
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }

  void _toggleAudioBar() {
    if (_audioBarOpen) {
      _closeAudioBar();
    } else {
      _openAudioBar();
    }
  }

  Future<void> _openAudioBar() async {
    _songAudioPlayer ??= AudioPlayer();
    setState(() {
      _audioBarOpen = true;
    });
    await _prepareAudio();
  }

  Future<void> _prepareAudio() async {
    final player = _songAudioPlayer;
    final url = widget.song.audioUrl;
    if (player == null || url == null) {
      return;
    }
    if (player.audioSource == null || _audioError != null) {
      try {
        await player.setUrl(url);
        if (mounted) {
          setState(() {
            _audioError = null;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _audioError = 'Nu s-a putut încărca muzica';
          });
        }
        return;
      }
    }
    await SongMediaSession.instance.attach(
      player: player,
      song: widget.song,
    );
  }

  Future<void> _closeAudioBar() async {
    try {
      await _songAudioPlayer?.pause();
      await _songAudioPlayer?.stop();
      await SongMediaSession.instance.detach();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _audioBarOpen = false;
      });
    }
  }

  List<Widget> _appBarActions(
    bool isDark, {
    required double barWidth,
    required double horizontalPadding,
    required bool reserveTitleWidth,
  }) {
    final actions = songBarActions(
      hasAudio: widget.song.audioUrl != null,
      hasYoutube: widget.song.youtubeLaunchUri != null,
      includeProjection: projectionSupported,
    );
    final maxWidth = songBarActionsMaxWidth(
      barWidth: barWidth,
      hasLeading: ModalRoute.of(context)?.canPop ?? true,
      horizontalPadding: horizontalPadding,
      minTitleWidth: reserveTitleWidth ? kSongBarMinTitleWidth : 0,
    );
    final split = splitSongBarActions(actions, maxWidth: maxWidth);
    final specs = <SongBarAction, _SongBarSpec>{
      for (final action in actions) action: _specFor(action, isDark: isDark),
    };

    final buttons = <Widget>[
      for (final action in split.visible) _actionButton(specs[action]!),
    ];
    if (split.showsOverflowButton) {
      buttons.add(_overflowMenu(split.overflow, specs));
    }
    if (buttons.isEmpty) {
      return const <Widget>[];
    }

    final last = buttons.removeLast();
    buttons.add(
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, songBarTrailingPadding, 0),
        child: last,
      ),
    );
    return buttons;
  }

  Widget _actionButton(_SongBarSpec spec) {
    return IconButton(
      tooltip: spec.tooltip,
      icon: Icon(spec.icon, color: spec.iconColor),
      onPressed: spec.onPressed,
      iconSize: 30.0,
    );
  }

  Widget _overflowMenu(
    List<SongBarAction> overflow,
    Map<SongBarAction, _SongBarSpec> specs,
  ) {
    return PopupMenuButton<SongBarAction>(
      tooltip: 'Mai multe',
      icon: const Icon(Icons.more_vert),
      iconSize: 30.0,
      onSelected: (action) => specs[action]!.onPressed(),
      itemBuilder: (menuContext) {
        // AppBar IconTheme is white; menu icons must use the
        // surface foreground or they vanish on a light menu.
        final menuIconColor = Theme.of(menuContext).colorScheme.onSurface;
        return [
          for (final action in overflow)
            PopupMenuItem<SongBarAction>(
              value: action,
              child: PopupMenuItemLabel(
                icon: specs[action]!.icon,
                label: specs[action]!.label,
                iconColor: specs[action]!.iconColor ?? menuIconColor,
              ),
            ),
        ];
      },
    );
  }

  _SongBarSpec _specFor(SongBarAction action, {required bool isDark}) {
    switch (action) {
      case SongBarAction.zoomIn:
        return _SongBarSpec(
          icon: Icons.zoom_in,
          label: 'Mărește textul',
          onPressed: () => _changeTextSize(1),
        );
      case SongBarAction.zoomOut:
        return _SongBarSpec(
          icon: Icons.zoom_out,
          label: 'Micșorează textul',
          onPressed: () => _changeTextSize(-1),
        );
      case SongBarAction.favorite:
        return _SongBarSpec(
          icon: _isFavorite ? Icons.star : Icons.star_border,
          label: 'Favorit',
          iconColor: _isFavorite
              ? (isDark ? COLOR_DARK_FAVORITE : COLOR_FAVORITE)
              : null,
          onPressed: _toggleFavorite,
        );
      case SongBarAction.addToList:
        return _SongBarSpec(
          icon: Icons.playlist_add,
          label: 'Adaugă în listă',
          onPressed: _showSaveToList,
        );
      case SongBarAction.audio:
        return _SongBarSpec(
          icon: _audioBarOpen ? Icons.headphones : Icons.headphones_outlined,
          label: 'Ascultă în aplicație',
          tooltip: 'Ascultă în aplicație',
          onPressed: _toggleAudioBar,
        );
      case SongBarAction.youtube:
        return _SongBarSpec(
          icon: Icons.smart_display_outlined,
          label: 'Deschide în YouTube',
          tooltip: 'Deschide în YouTube',
          onPressed: () {
            final uri = widget.song.youtubeLaunchUri;
            if (uri != null) {
              _openYoutube(uri);
            }
          },
        );
      case SongBarAction.share:
        return _SongBarSpec(
          icon: Icons.share,
          label: 'Distribuie',
          tooltip: 'Distribuie',
          onPressed: () {
            if (kIsWeb) {
              showWebSongShareDialog(
                context: context,
                pageUrl: currentPageUrl(),
                songText: widget.song.text,
              );
              return;
            }
            SharePlus.instance.share(ShareParams(text: widget.song.text));
          },
        );
      case SongBarAction.theme:
        final label = isDark ? 'Temă luminoasă' : 'Temă întunecată';
        return _SongBarSpec(
          icon: Icons.tonality,
          label: label,
          tooltip: label,
          onPressed: () {
            BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
          },
        );
      case SongBarAction.project:
        return _SongBarSpec(
          icon: Icons.present_to_all,
          label: 'Proiectează',
          tooltip: 'Proiectează pe tot ecranul',
          onPressed: () => openSongProjection(context, widget.song),
        );
    }
  }

  void _changeTextSize(int delta) {
    setState(() {
      _textSize += delta;
      SharedPreferences.getInstance().then((prefs) {
        prefs.setDouble(PREFS_TEXT_SIZE_KEY, _textSize);
      });
      SyncService.instance?.notifyLocalChange();
    });
  }

  void _toggleFavorite() {
    setState(() {
      _isFavorite = !_isFavorite;
      widget.bookService.setFavorite(widget.song, _isFavorite);
      widget.setFavorite(widget.song, _isFavorite);
    });
  }

  void _showSaveToList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SaveToListSheet(
        song: widget.song,
        bookService: widget.bookService,
        onConfigureLists: () async {
          final songs = await widget.bookService.allSongs;
          if (!context.mounted) {
            return;
          }
          await Navigator.push(
            context,
            WebPageRoute(
              settings: const RouteSettings(name: WebRouteNames.songLists),
              builder: (context) => CustomListsScreen(
                songs: songs,
                bookService: widget.bookService,
                setFavorite: widget.setFavorite,
                showHomeButton: false,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openYoutube(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  bool isMusicSheetAvailable(bool allowJubilate, bool allowCor) {
    if (widget.song.bookId == "J" && !allowJubilate) {
      return false;
    }
    if (widget.song.bookId == "Cor" && !allowCor) {
      return false;
    }
    if (widget.musicSheet == null) {
      return false;
    }
    return widget.musicSheet!.length > 0;
  }
}

class _SongBarSpec {
  const _SongBarSpec({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final String? tooltip;
  final Color? iconColor;
}

/// A tap on the sheet toggles the toolbar. Pans and pinch-zooms still scroll
/// the sheet, and a double tap is left for the PDF viewer's zoom.
class _SheetChromeTap extends StatefulWidget {
  const _SheetChromeTap({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_SheetChromeTap> createState() => _SheetChromeTapState();
}

class _SheetChromeTapState extends State<_SheetChromeTap> {
  int? _pointer;
  Offset? _origin;
  var _dragged = false;
  var _pointers = 0;
  var _taps = 0;
  Timer? _tapTimer;

  @override
  void dispose() {
    _tapTimer?.cancel();
    super.dispose();
  }

  void _onDown(PointerDownEvent event) {
    _pointers++;
    if (_pointers > 1) {
      _dragged = true;
      _cancelTap();
      return;
    }
    _pointer = event.pointer;
    _origin = event.position;
    _dragged = false;
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _origin == null) {
      return;
    }
    if ((event.position - _origin!).distance > kTouchSlop) {
      _dragged = true;
    }
  }

  void _onUp(PointerUpEvent event) {
    if (_pointers > 0) {
      _pointers--;
    }
    if (event.pointer != _pointer) {
      return;
    }
    final tapped = !_dragged && _pointers == 0;
    _pointer = null;
    _origin = null;
    if (!tapped) {
      _cancelTap();
      return;
    }
    _taps++;
    _tapTimer?.cancel();
    if (_taps >= 2) {
      _taps = 0;
      return;
    }
    _tapTimer = Timer(kDoubleTapTimeout, () {
      _taps = 0;
      widget.onTap();
    });
  }

  void _onCancel(PointerCancelEvent event) {
    if (_pointers > 0) {
      _pointers--;
    }
    if (event.pointer == _pointer) {
      _pointer = null;
      _origin = null;
      _dragged = true;
    }
  }

  void _cancelTap() {
    _tapTimer?.cancel();
    _taps = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onCancel,
      child: widget.child,
    );
  }
}
