import 'package:ccc_flutter/widgets/song_screen/song_bar_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const wideBar = 720.0;
  const narrowBar = 320.0;

  double actionsWidth(double barWidth) => songBarActionsMaxWidth(
        barWidth: barWidth,
        hasLeading: true,
      );

  test('places YouTube immediately after audio', () {
    final actions = songBarActions(hasAudio: true, hasYoutube: true);

    final audioIndex = actions.indexOf(SongBarAction.audio);
    expect(actions[audioIndex + 1], SongBarAction.youtube);
  });

  test('a wide bar keeps every icon and hides the overflow menu', () {
    final withAudio = songBarActions(hasAudio: true, hasYoutube: false);
    final withYoutube = songBarActions(hasAudio: false, hasYoutube: true);
    final withBoth = songBarActions(hasAudio: true, hasYoutube: true);
    final withNeither = songBarActions(hasAudio: false, hasYoutube: false);
    final maxWidth = actionsWidth(wideBar);

    expect(withYoutube[4], SongBarAction.youtube);

    for (final actions in [withAudio, withYoutube, withBoth, withNeither]) {
      final split = splitSongBarActions(actions, maxWidth: maxWidth);
      expect(split.showsOverflowButton, isFalse);
      expect(split.visible, actions);
      expect(split.overflow, isEmpty);
    }
  });

  test('a narrow bar moves the rightmost icons into the overflow menu', () {
    final youtubeOnly = songBarActions(hasAudio: false, hasYoutube: true);
    final both = songBarActions(hasAudio: true, hasYoutube: true);
    final maxWidth = actionsWidth(narrowBar);

    for (final actions in [youtubeOnly, both]) {
      final split = splitSongBarActions(actions, maxWidth: maxWidth);
      expect(split.showsOverflowButton, isTrue);
      expect(split.visible, isNotEmpty);
      expect(split.overflow, isNotEmpty);
      expect(split.visible.first, SongBarAction.zoomIn);
      expect(
        [...split.visible, ...split.overflow],
        actions,
      );
      final used = split.visible.length * songBarActionExtent +
          songBarActionExtent +
          songBarTrailingPadding;
      expect(used, lessThanOrEqualTo(maxWidth));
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
      final split = splitSongBarActions(
        actions,
        maxWidth: actionsWidth(narrowBar),
      );
      expect(split.visible, contains(SongBarAction.project));
      expect(split.overflow, isNot(contains(SongBarAction.project)));
    },
  );

  test('subtracts horizontal safe-area padding and reserved title width', () {
    final maxWidth = songBarActionsMaxWidth(
      barWidth: 852,
      hasLeading: true,
      horizontalPadding: 118,
      minTitleWidth: kSongBarMinTitleWidth,
    );

    expect(
      maxWidth,
      852 - 118 - kSongBarLeadingWidth - kSongBarMinTitleWidth,
    );
    expect(
      songBarActionsMaxWidth(
        barWidth: 100,
        hasLeading: true,
        horizontalPadding: 80,
      ),
      0,
    );
  });
}
