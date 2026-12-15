import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/projection/projection_screen.dart';
import 'package:ccc_flutter/widgets/common/web_content_frame.dart';
import 'package:flutter/widgets.dart';

const bool projectionSupported = true;

void openSongProjection(BuildContext context, Song song) {
  final controls = ProjectionControls.maybeOf(context);
  if (controls == null) {
    Navigator.of(context).push(songProjectionRoute(song));
    return;
  }
  controls.open(song);
}
