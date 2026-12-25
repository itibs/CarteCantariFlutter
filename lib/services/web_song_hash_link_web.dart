import 'dart:js_interop';

import 'package:ccc_flutter/services/web_song_hash.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart';

JSFunction? _hashListener;
void Function()? _onChanged;

/// Song id captured from the startup URL. Kept until the first read in case
/// the fragment is rewritten during startup.
String? _bootSongId;

/// Leaves the URL hash free for the current song.
///
/// Flutter's default hash strategy would treat `#CC6` as a route, and path
/// strategy rejects this app's route names such as `web/song`. Browser history
/// stays under this hash helper instead.
void configureWebSongHash() {
  _bootSongId = decodeSongHash(window.location.hash);
  setUrlStrategy(null);
}

String? currentSongIdFromHash() {
  final live = decodeSongHash(window.location.hash);
  if (live != null) {
    _bootSongId = null;
    return live;
  }
  return _bootSongId;
}

/// Full page URL, including the song hash when a song is open.
String currentPageUrl() => window.location.href;

void setSongHash(String songId) {
  _bootSongId = null;
  _replaceHash(encodeSongHash(songId));
}

void clearSongHash([String? songId]) {
  if (songId != null && currentSongIdFromHash() != songId) {
    return;
  }
  _bootSongId = null;
  _replaceHash('');
}

void listenToSongHash(void Function() onChanged) {
  stopListeningToSongHash();
  _onChanged = onChanged;
  _hashListener = ((Event _) {
    _onChanged?.call();
  }).toJS;
  window.addEventListener('hashchange', _hashListener);
}

void stopListeningToSongHash() {
  if (_hashListener != null) {
    window.removeEventListener('hashchange', _hashListener);
    _hashListener = null;
  }
  _onChanged = null;
}

void _replaceHash(String fragment) {
  final current = decodeSongHash(window.location.hash) ?? '';
  final nextId = fragment.isEmpty ? '' : (decodeSongHash('#$fragment') ?? '');
  if (current == nextId) {
    return;
  }

  final uri = Uri.parse(window.location.href);
  final next = fragment.isEmpty
      ? uri.replace(fragment: '').toString().replaceFirst(RegExp(r'#$'), '')
      : uri.replace(fragment: fragment).toString();
  window.history.replaceState(window.history.state, '', next);
}
