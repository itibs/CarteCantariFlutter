import 'package:ccc_flutter/models/song.dart';
import 'package:flutter/widgets.dart';

/// Mobile builds have no projector layer.
Widget? buildProjectionLayer({
  required Song? song,
  required VoidCallback onClose,
}) {
  return null;
}
