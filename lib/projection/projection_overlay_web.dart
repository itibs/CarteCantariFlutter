import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_screen.dart';
import 'package:flutter/widgets.dart';

/// Drawn over the framed app so the navigator column never changes size.
Widget? buildProjectionLayer({
  required Song? song,
  required VoidCallback onClose,
}) {
  if (song == null) return null;
  return SongProjectionScreen(song: song, onClose: onClose);
}
