import 'dart:async';

import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/services/sync_service.dart';
import 'package:ccc_flutter/widgets/common/app_scrollbar.dart';
import 'package:ccc_flutter/widgets/custom_lists_screen/custom_lists_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'music_sheet_body/music_sheet_body.dart';
import 'save_to_list_sheet.dart';
import 'song_audio_mini_player.dart';
import 'text_body/song_body.dart';

enum _SongOverflowAction { share, youtube, theme }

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
    WakelockPlus.enable();
    if (widget.song.audioUrl != null) {
      _songAudioPlayer = AudioPlayer();
    }
    SharedPreferences.getInstance().then((prefs) {
      setState(() {
        _textSize = prefs.getDouble(PREFS_TEXT_SIZE_KEY) ?? DEFAULT_TEXT_SIZE;
        _isMusicSheetAvailable = isMusicSheetAvailable(
            prefs.getBool(PREFS_ALLOW_JUBILATE) ?? false,
            prefs.getBool(PREFS_ALLOW_COR) ?? false);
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
    _songAudioPlayer?.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleToolbar() {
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
    final hasAudio = widget.song.audioUrl != null;
    final youtubeUri = widget.song.youtubeLaunchUri;

    return PopScope(
      canPop: !_audioBarOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _closeAudioBar();
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          return Scaffold(
            appBar: _showToolbar
                ? AppBar(
                    title: orientation == Orientation.landscape
                        ? _titleWidget
                        : Container(),
                    actions: <Widget>[
                      IconButton(
                        icon: Icon(Icons.zoom_in),
                        onPressed: () {
                          setState(() {
                            _textSize += 1;
                            SharedPreferences.getInstance().then((prefs) {
                              prefs.setDouble(PREFS_TEXT_SIZE_KEY, _textSize);
                            });
                            SyncService.instance?.notifyLocalChange();
                          });
                        },
                        iconSize: 30.0,
                      ),
                      IconButton(
                        icon: Icon(Icons.zoom_out),
                        onPressed: () {
                          setState(() {
                            _textSize -= 1;
                            SharedPreferences.getInstance().then((prefs) {
                              prefs.setDouble(PREFS_TEXT_SIZE_KEY, _textSize);
                            });
                            SyncService.instance?.notifyLocalChange();
                          });
                        },
                        iconSize: 30.0,
                      ),
                      IconButton(
                        icon: _isFavorite
                            ? Icon(
                                Icons.star,
                                color: isDark
                                    ? COLOR_DARK_FAVORITE
                                    : COLOR_FAVORITE,
                              )
                            : Icon(Icons.star_border),
                        onPressed: () {
                          setState(() {
                            _isFavorite = !_isFavorite;
                            widget.bookService
                                .setFavorite(widget.song, _isFavorite);
                            widget.setFavorite(widget.song, _isFavorite);
                          });
                        },
                        iconSize: 30.0,
                      ),
                      IconButton(
                        icon: Icon(Icons.playlist_add),
                        onPressed: () {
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
                                  MaterialPageRoute(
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
                        },
                        iconSize: 30.0,
                      ),
                      if (hasAudio)
                        IconButton(
                          tooltip: 'Ascultă în aplicație',
                          icon: Icon(
                            _audioBarOpen
                                ? Icons.headphones
                                : Icons.headphones_outlined,
                          ),
                          onPressed: _toggleAudioBar,
                          iconSize: 30.0,
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
                        child: PopupMenuButton<_SongOverflowAction>(
                          tooltip: 'Mai multe',
                          icon: Icon(Icons.more_vert),
                          iconSize: 30.0,
                          onSelected: _onOverflowSelected,
                          itemBuilder: (context) {
                            final theme = Theme.of(context);
                            final isDarkTheme =
                                theme.brightness == Brightness.dark;
                            // AppBar IconTheme is white; menu icons must use the
                            // surface foreground or they vanish on a light menu.
                            final menuIconColor = theme.colorScheme.onSurface;
                            return [
                              PopupMenuItem(
                                value: _SongOverflowAction.share,
                                child: Row(
                                  children: <Widget>[
                                    Icon(Icons.share,
                                        size: 20, color: menuIconColor),
                                    SizedBox(width: 10),
                                    Text('Distribuie'),
                                  ],
                                ),
                              ),
                              if (youtubeUri != null)
                                PopupMenuItem(
                                  value: _SongOverflowAction.youtube,
                                  child: Row(
                                    children: <Widget>[
                                      Icon(Icons.smart_display_outlined,
                                          size: 20, color: menuIconColor),
                                      SizedBox(width: 10),
                                      Text('Deschide în YouTube'),
                                    ],
                                  ),
                                ),
                              PopupMenuItem(
                                value: _SongOverflowAction.theme,
                                child: Row(
                                  children: <Widget>[
                                    Icon(Icons.tonality,
                                        size: 20, color: menuIconColor),
                                    SizedBox(width: 10),
                                    Text(isDarkTheme
                                        ? 'Temă luminoasă'
                                        : 'Temă întunecată'),
                                  ],
                                ),
                              ),
                            ];
                          },
                        ),
                      ),
                    ],
                  )
                : null,
            body: _showMusicSheet
                ? _SheetChromeTap(
                    onTap: _toggleToolbar,
                    child: MusicSheetBody.createMusicSheetBody(
                      widget.musicSheet!,
                    ),
                  )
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
                                    onTap: _toggleToolbar,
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
                                                        .dividerColor))),
                                      ),
                                    ),
                                  )
                                : Container(),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleToolbar,
                                child: AppScrollbar(
                                  builder: (context, controller) => SongBody(
                                    song: widget.song,
                                    textSize: _textSize * k - (k - 1) * 20.0,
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
                        : const Icon(Icons.queue_music, color: Colors.white),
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
    if (player.audioSource != null && _audioError == null) {
      return;
    }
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
    }
  }

  Future<void> _closeAudioBar() async {
    try {
      await _songAudioPlayer?.pause();
      await _songAudioPlayer?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _audioBarOpen = false;
      });
    }
  }

  Future<void> _onOverflowSelected(_SongOverflowAction action) async {
    switch (action) {
      case _SongOverflowAction.share:
        await SharePlus.instance.share(ShareParams(text: widget.song.text));
        break;
      case _SongOverflowAction.youtube:
        final uri = widget.song.youtubeLaunchUri;
        if (uri != null) {
          await _openYoutube(uri);
        }
        break;
      case _SongOverflowAction.theme:
        BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
        break;
    }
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
