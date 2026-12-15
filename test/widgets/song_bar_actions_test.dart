import 'package:ccc_flutter/widgets/song_screen/song_bar_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('places YouTube immediately after audio', () {
    final actions = songBarActions(hasAudio: true, hasYoutube: true);

    final audioIndex = actions.indexOf(SongBarAction.audio);
    expect(actions[audioIndex + 1], SongBarAction.youtube);
  });

  test('shows every icon and no overflow menu at 7 or fewer', () {
    final withAudio = songBarActions(hasAudio: true, hasYoutube: false);
    final withYoutube = songBarActions(hasAudio: false, hasYoutube: true);
    final withNeither = songBarActions(hasAudio: false, hasYoutube: false);

    expect(withAudio, hasLength(7));
    expect(withYoutube, hasLength(7));
    expect(withNeither, hasLength(6));
    expect(withYoutube[4], SongBarAction.youtube);

    for (final actions in [withAudio, withYoutube, withNeither]) {
      final split = splitSongBarActions(actions);
      expect(split.showsOverflowButton, isFalse);
      expect(split.visible, actions);
      expect(split.overflow, isEmpty);
    }
  });

  test(
    'projection sits after zoom and stays on the bar when the rest overflow',
    () {
      final actions = songBarActions(
        hasAudio: true,
        hasYoutube: true,
        includeProjection: true,
      );

      expect(actions[2], SongBarAction.project);
      final split = splitSongBarActions(actions);
      expect(split.visible, contains(SongBarAction.project));
      expect(split.overflow, isNot(contains(SongBarAction.project)));
    },
  );

  test('more than 7 icons keeps the first 5 and overflows the rest', () {
    final actions = songBarActions(hasAudio: true, hasYoutube: true);

    expect(actions, hasLength(8));
    final split = splitSongBarActions(actions);

    expect(split.showsOverflowButton, isTrue);
    expect(split.visible, [
      SongBarAction.zoomIn,
      SongBarAction.zoomOut,
      SongBarAction.favorite,
      SongBarAction.addToList,
      SongBarAction.audio,
    ]);
    expect(split.overflow, [
      SongBarAction.youtube,
      SongBarAction.share,
      SongBarAction.theme,
    ]);
  });
}
