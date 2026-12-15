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

/// The overflow button appears only when there are more actions than this.
const int songBarOverflowThreshold = 7;

/// When the overflow menu is shown, this many actions stay on the bar.
const int songBarVisibleBeforeOverflow = 5;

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

/// Keeps every action on the bar unless there are more than
/// [songBarOverflowThreshold]. Past that, only the first
/// [songBarVisibleBeforeOverflow] stay visible and the rest go in the menu.
SongBarSplit<T> splitSongBarActions<T>(List<T> actions) {
  if (actions.length > songBarOverflowThreshold) {
    return SongBarSplit(
      visible: actions.sublist(0, songBarVisibleBeforeOverflow),
      overflow: actions.sublist(songBarVisibleBeforeOverflow),
    );
  }
  return SongBarSplit(visible: List<T>.from(actions), overflow: <T>[]);
}
