import 'dart:math' as math;

import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_display_stub.dart'
    if (dart.library.js_interop) 'package:ccc_flutter/projection/projection_display_web.dart';
import 'package:ccc_flutter/projection/slide_fit.dart';
import 'package:ccc_flutter/projection/song_slides.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _ink = Color(0xFFF4F4F4);
const _fade = Duration(milliseconds: 160);

final _nextKeys = <LogicalKeyboardKey>{
  LogicalKeyboardKey.arrowRight,
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.space,
  LogicalKeyboardKey.pageDown,
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.numpadEnter,
  LogicalKeyboardKey.mediaTrackNext,
};

final _previousKeys = <LogicalKeyboardKey>{
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.pageUp,
  LogicalKeyboardKey.backspace,
  LogicalKeyboardKey.mediaTrackPrevious,
};

const String kSongProjectionRouteName = 'song-projection';

Route<void> songProjectionRoute(Song song) {
  return PageRouteBuilder<void>(
    settings: const RouteSettings(name: kSongProjectionRouteName),
    opaque: true,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, __, ___) => SongProjectionScreen(song: song),
  );
}

class SongProjectionScreen extends StatefulWidget {
  final Song song;
  final VoidCallback? onClose;

  SongProjectionScreen({Key? key, required this.song, this.onClose})
      : super(key: key);

  @override
  State<SongProjectionScreen> createState() => _SongProjectionScreenState();
}

class _SongProjectionScreenState extends State<SongProjectionScreen> {
  final FocusNode _focusNode = FocusNode();
  late final List<ProjectionSlide> _slides;
  var _index = 0;
  var _blank = false;
  var _moved = false;
  var _closing = false;
  DateTime _wheelLock = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _slides = buildProjectionSlides(
      title: widget.song.title,
      author: widget.song.author,
      composer: widget.song.composer,
      lyrics: widget.song.text,
    );
    setProjectionFullscreenExitHandler(_close);
    enterProjectionDisplay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    setProjectionFullscreenExitHandler(null);
    leaveProjectionDisplay();
    _focusNode.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    final close = widget.onClose;
    if (close != null) {
      close();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _next() {
    if (_index >= _slides.length - 1 && !_blank) return;
    setState(() {
      _blank = false;
      if (_index < _slides.length - 1) _index++;
      _moved = true;
    });
  }

  void _previous() {
    if (_index <= 0 && !_blank) return;
    setState(() {
      _blank = false;
      if (_index > 0) _index--;
      _moved = true;
    });
  }

  void _goTo(int index) {
    setState(() {
      _blank = false;
      _index = index.clamp(0, _slides.length - 1);
      _moved = true;
    });
  }

  void _toggleBlank() {
    setState(() => _blank = !_blank);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (_nextKeys.contains(key)) {
      _next();
      return KeyEventResult.handled;
    }
    if (_previousKeys.contains(key)) {
      _previous();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _goTo(0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _goTo(_slides.length - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyB ||
        key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal) {
      _toggleBlank();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF) {
      toggleProjectionFullscreen();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final delta = event.scrollDelta.dy != 0
        ? event.scrollDelta.dy
        : event.scrollDelta.dx;
    if (delta.abs() < 8) return;
    final now = DateTime.now();
    if (now.difference(_wheelLock) < const Duration(milliseconds: 320)) return;
    _wheelLock = now;
    if (delta > 0) {
      _next();
    } else {
      _previous();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Listener(
        onPointerSignal: _onSignal,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: _fade,
                child: _blank
                    ? const SizedBox.expand(key: ValueKey('blank'))
                    : _SlideView(
                        key: ValueKey(_index),
                        slide: slide,
                        footer: widget.song.fullTitle,
                        index: _index,
                        count: _slides.length,
                        showHint: _index == 0 && !_moved,
                      ),
              ),
              Positioned.fill(
                child: _ClickLayer(onPrevious: _previous, onNext: _next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Left side steps back, the rest steps forward. Right-click steps back,
/// which is how a presentation clicker is used when it sends the secondary button.
class _ClickLayer extends StatelessWidget {
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _ClickLayer({required this.onPrevious, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onPrevious,
            onSecondaryTap: onPrevious,
            child: const SizedBox.expand(),
          ),
        ),
        Expanded(
          flex: 3,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onNext,
            onSecondaryTap: onPrevious,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

class _SlideView extends StatelessWidget {
  final ProjectionSlide slide;
  final String footer;
  final int index;
  final int count;
  final bool showHint;

  const _SlideView({
    Key? key,
    required this.slide,
    required this.footer,
    required this.index,
    required this.count,
    required this.showHint,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final labelH = _band(height, 0.075, 32, 64);
        final footerH = _band(height, 0.085, 40, 72);
        final hPad = math.max(24.0, width * 0.07);
        final muted = _ink.withValues(alpha: 0.5);
        final bandSize = (height * 0.028).clamp(13.0, 22.0);
        final bandStyle = TextStyle(
          color: muted,
          fontSize: bandSize,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.4,
        );

        return Column(
          children: [
            SizedBox(
              height: labelH,
              child: Center(
                child: Text(
                  slide.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bandStyle,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, inner) {
                          if (inner.maxWidth < 8 || inner.maxHeight < 8) {
                            return const SizedBox.shrink();
                          }
                          final scaler = MediaQuery.textScalerOf(context);
                          return slide.isTitle
                              ? _TitleBody(
                                  title: slide.lines.isEmpty
                                      ? ''
                                      : slide.lines.first,
                                  credit: slide.credit,
                                  maxWidth: inner.maxWidth,
                                  maxHeight: inner.maxHeight,
                                  scaler: scaler,
                                )
                              : _LyricBody(
                                  lines: slide.lines,
                                  maxWidth: inner.maxWidth,
                                  maxHeight: inner.maxHeight,
                                  scaler: scaler,
                                );
                        },
                      ),
                    ),
                    if (showHint) _Hint(width: width),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: footerH,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            footer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: bandStyle,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text('${index + 1} / $count', style: bandStyle),
                      ],
                    ),
                    if (index == count - 1)
                      Positioned(
                        right: 0,
                        bottom: math.max(2, footerH * 0.06),
                        child: _EndMark(
                          width: (width * 0.045).clamp(44.0, 84.0),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Short bar in the bottom-right of the last slide, so the end of the song
/// is visible from the back of the room when the slide count is easy to miss.
class _EndMark extends StatelessWidget {
  final double width;

  const _EndMark({required this.width});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Sfârșitul cântecului',
      child: Container(
        key: const Key('projection-end-mark'),
        width: width,
        height: 4,
        decoration: BoxDecoration(
          color: _ink,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final double width;

  const _Hint({required this.width});

  @override
  Widget build(BuildContext context) {
    final size = (width * 0.018).clamp(12.0, 18.0);
    final style = TextStyle(
      color: _ink.withValues(alpha: 0.62),
      fontSize: size,
      height: 1.45,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        '←  →    Spațiu    clic în stânga / dreapta\n'
        'B  ecran negru     F  tot ecranul     Esc  închide',
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

class _TitleBody extends StatelessWidget {
  final String title;
  final String? credit;
  final double maxWidth;
  final double maxHeight;
  final TextScaler scaler;

  const _TitleBody({
    required this.title,
    required this.credit,
    required this.maxWidth,
    required this.maxHeight,
    required this.scaler,
  });

  @override
  Widget build(BuildContext context) {
    final maxFont = math.min(128.0, maxHeight * 0.42);
    final fontSize = fitWrappedFont(
      maxHeight: maxHeight,
      minFont: 28,
      maxFont: math.max(28, maxFont),
      heightAt: (size) => _blockHeight(size),
    );
    final creditSize = (fontSize * 0.34).clamp(16.0, 40.0);
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: _titleStyle(fontSize),
              ),
              if (credit != null) ...[
                SizedBox(height: fontSize * 0.4),
                Text(
                  credit!,
                  textAlign: TextAlign.center,
                  style: _creditStyle(creditSize),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  double _blockHeight(double fontSize) {
    final titlePainter = TextPainter(
      text: TextSpan(text: title, style: _titleStyle(fontSize)),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth);
    var height = titlePainter.height;
    titlePainter.dispose();
    final creditText = credit;
    if (creditText == null) return height;
    final creditPainter = TextPainter(
      text: TextSpan(
        text: creditText,
        style: _creditStyle((fontSize * 0.34).clamp(16.0, 40.0)),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth);
    height += fontSize * 0.4 + creditPainter.height;
    creditPainter.dispose();
    return height;
  }
}

class _LyricBody extends StatelessWidget {
  final List<String> lines;
  final double maxWidth;
  final double maxHeight;
  final TextScaler scaler;

  const _LyricBody({
    required this.lines,
    required this.maxWidth,
    required this.maxHeight,
    required this.scaler,
  });

  @override
  Widget build(BuildContext context) {
    final fit = fitLyricFont(
      lines: lines,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      measure: (line, size) {
        final painter = TextPainter(
          text: TextSpan(text: line, style: _lineStyle(line, size)),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final measured = (width: painter.width, height: painter.height);
        painter.dispose();
        return measured;
      },
    );
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in lines)
          Text(
            line,
            textAlign: TextAlign.center,
            softWrap: fit.wrap,
            style: _lineStyle(line, fit.fontSize),
          ),
      ],
    );
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: fit.wrap
            ? ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: column,
              )
            : column,
      ),
    );
  }
}

double _band(double height, double fraction, double min, double max) {
  if (height < 220) return height * fraction;
  return (height * fraction).clamp(min, max);
}

TextStyle _titleStyle(double fontSize) {
  return TextStyle(
    color: _ink,
    fontSize: fontSize,
    height: 1.15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );
}

TextStyle _creditStyle(double fontSize) {
  return TextStyle(
    color: _ink.withValues(alpha: 0.78),
    fontSize: fontSize,
    height: 1.35,
  );
}

TextStyle _lineStyle(String line, double fontSize) {
  return TextStyle(
    color: _ink,
    fontSize: fontSize,
    height: 1.28,
    fontWeight: FontWeight.w500,
    fontStyle: line.contains('(bis)') ? FontStyle.italic : FontStyle.normal,
    letterSpacing: 0.15,
  );
}
