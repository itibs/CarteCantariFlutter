import 'dart:js_interop';

import 'package:ccc_flutter/services/web_song_hash.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart';

JSFunction? _hashListener;
void Function()? _onChanged;

/// Song id captured from the startup URL. Flutter's path strategy can drop
/// the fragment on the first load, so the boot hash is kept until it is read.
String? _bootSongId;

/// Uses path URLs so the fragment is free for the current song.
void configureWebSongHash() {
  _bootSongId = decodeSongHash(window.location.hash);
  usePathUrlStrategy();
  if (_bootSongId != null) {
    window.requestAnimationFrame(((num _) {
      if (_bootSongId != null && decodeSongHash(window.location.hash) == null) {
        setSongHash(_bootSongId!);
      }
    }).toJS);
  }
}

String? currentSongIdFromHash() {
  final live = decodeSongHash(window.location.hash);
  if (live != null) {
    _bootSongId = null;
    return live;
  }
  return _bootSongId;
}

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
  window.history.replaceState(null, '', next);
}
