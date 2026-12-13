import 'package:ccc_flutter/models/song_summary.dart';
import 'package:share_plus/share_plus.dart';

/// One song per line, using the same label the list shows in the app.
String songListShareText(Iterable<SongSummary> songs) {
  return songs.map((song) => song.listDisplayName).join('\n');
}

Future<void> shareSongList(Iterable<SongSummary> songs) async {
  final text = songListShareText(songs);
  if (text.isEmpty) {
    return;
  }
  await SharePlus.instance.share(ShareParams(text: text));
}
