import 'package:ccc_flutter/models/song.dart';

/// Percent-encoded song id stored in the URL hash, without the leading `#`.
///
/// Numbered songs use the app id (`CC119`). Choir songs without a number use
/// the book id plus title (`CorLacrimi nu-s`), which is encoded for the URL.
String encodeSongHash(String songId) => Uri.encodeComponent(songId);

/// Song id from a location hash such as `#CC119`, `#/CC119`, or an empty hash.
///
/// Returns null when the hash is missing or blank. Unknown ids are returned
/// as-is so the caller can leave the start screen unchanged.
String? decodeSongHash(String? hash) {
  if (hash == null) {
    return null;
  }
  var value = hash.trim();
  if (value.startsWith('#')) {
    value = value.substring(1);
  }
  // Flutter's default hash strategy uses `#/…`. A leading slash is not part
  // of the song id.
  if (value.startsWith('/')) {
    value = value.substring(1);
  }
  if (value.isEmpty) {
    return null;
  }
  try {
    final decoded = Uri.decodeComponent(value);
    return decoded.isEmpty ? null : decoded;
  } on ArgumentError {
    return value;
  }
}

/// The song whose [Song.id] matches [songId], or null when none does.
Song? songById(Iterable<Song> songs, String songId) {
  for (final song in songs) {
    if (song.id == songId) {
      return song;
    }
  }
  return null;
}
