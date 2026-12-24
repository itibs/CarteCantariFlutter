import 'package:flutter/material.dart';

/// Actions on the song screen app bar, from left to right.
enum SongBarAction {
  zoomIn,
  zoomOut,
  project,
  favorite,
  addToList,
  audio,
  youtube,
  share,
  theme,
}

/// Material tap target used by each song-bar icon and the overflow button.
const double songBarActionExtent = 48;

/// Extra inset after the last app-bar action.
const double songBarTrailingPadding = 5;

/// App bar actions for a song. YouTube follows audio when both are present.
List<SongBarAction> songBarActions({
  required bool hasAudio,
  required bool hasYoutube,
  bool includeProjection = false,
}) {
  return [
    SongBarAction.zoomIn,
    SongBarAction.zoomOut,
    if (includeProjection) SongBarAction.project,
    SongBarAction.favorite,
    SongBarAction.addToList,
    if (hasAudio) SongBarAction.audio,
    if (hasYoutube) SongBarAction.youtube,
    SongBarAction.share,
    SongBarAction.theme,
  ];
}

class SongBarSplit<T> {
  const SongBarSplit({required this.visible, required this.overflow});

  final List<T> visible;
  final List<T> overflow;

  bool get showsOverflowButton => overflow.isNotEmpty;
}

/// Width left for song actions after horizontal safe-area insets, the back
/// button, and any space reserved for the title in landscape.
double songBarActionsMaxWidth({
  required double barWidth,
  required bool hasLeading,
  double horizontalPadding = 0,
  double minTitleWidth = 0,
}) {
  final leading = hasLeading ? kSongBarLeadingWidth : 0.0;
  final available = barWidth - horizontalPadding - leading - minTitleWidth;
  return available < 0 ? 0 : available;
}

/// Matches AppBar's default leading slot.
const double kSongBarLeadingWidth = kToolbarHeight;

/// Minimum width reserved for the song title and its AppBar spacing when
/// displayed in landscape.
const double kSongBarMinTitleWidth = 120 + 2 * NavigationToolbar.kMiddleSpacing;

/// Keeps every action on the bar when they fit beside the back button.
/// When they do not, the rightmost actions move into the overflow menu so
/// the remaining icons never cover the back button.
SongBarSplit<T> splitSongBarActions<T>(
  List<T> actions, {
  required double maxWidth,
}) {
  final allWidth =
      actions.length * songBarActionExtent + songBarTrailingPadding;
  if (actions.isEmpty || allWidth <= maxWidth) {
    return SongBarSplit(visible: List<T>.from(actions), overflow: <T>[]);
  }

  final widthForVisible =
      maxWidth - songBarActionExtent - songBarTrailingPadding;
  var visibleCount =
      widthForVisible <= 0 ? 0 : widthForVisible ~/ songBarActionExtent;
  if (visibleCount >= actions.length) {
    visibleCount = actions.length - 1;
  }
  if (visibleCount < 0) {
    visibleCount = 0;
  }

  return SongBarSplit(
    visible: actions.sublist(0, visibleCount),
    overflow: actions.sublist(visibleCount),
  );
}
