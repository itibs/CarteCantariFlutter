import 'package:ccc_flutter/models/song.dart';
import 'package:flutter/widgets.dart';

/// False on mobile, so the song screen never builds the projector button and
/// the projector itself is not linked into the mobile binary.
const bool projectionSupported = false;

void openSongProjection(BuildContext context, Song song) {}
