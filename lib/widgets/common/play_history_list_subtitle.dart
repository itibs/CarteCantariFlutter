import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/play_history.dart';
import 'package:ccc_flutter/widgets/common/play_frequency_sparkline.dart';
import 'package:flutter/material.dart';

class PlayHistoryListSubtitle extends StatelessWidget {
  /// Square badge: as wide as the song row is tall.
  static const double badgeExtent = 48;

  /// The chart is only a few pixels tall, so it can run past the badge
  /// and sit under the end of the title without adding a row.
  static const double sparklineOverhang = 32;

  static const double _sparklineHeight = 8;

  final SongSummary song;

  const PlayHistoryListSubtitle({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final lastSung = song.lastSungDate;
    final recencyColor = lastSungRecencyColor(lastSung, isDark: Theme.of(context).brightness == Brightness.dark);
    if (lastSung == null || recencyColor == null) {
      return const SizedBox.shrink();
    }

    final dateStyle = TextStyle(
      fontFamily: 'RobotoMono',
      fontSize: 12,
      height: 1,
      color: recencyColor,
      fontWeight: FontWeight.w700,
    );

    return SizedBox(
      width: badgeExtent,
      height: badgeExtent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: 1,
            right: 1,
            bottom: _sparklineHeight + 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatLastSungDayMonth(lastSung),
                    maxLines: 1,
                    style: dateStyle,
                  ),
                ),
                Text(
                  formatLastSungYearShort(lastSung),
                  maxLines: 1,
                  style: dateStyle.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: PlayFrequencySparkline(
              playDates: song.playDates,
              color: recencyColor,
              width: badgeExtent + sparklineOverhang,
              height: _sparklineHeight,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hot when recently sung, blue when less recent, gray when old.
/// Returns null when the song has never been sung so the list can stay unmarked.
Color? lastSungRecencyColor(DateTime? lastSung, {required bool isDark, DateTime? now}) {
  if (lastSung == null) return null;

  final today = now ?? DateTime.now();
  final days = DateTime(today.year, today.month, today.day)
      .difference(DateTime(lastSung.year, lastSung.month, lastSung.day))
      .inDays;

  if (days <= 14) {
    return isDark ? const Color(0xFFFF8A65) : const Color(0xFFD84315);
  }
  if (days <= 60) {
    return isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00);
  }
  if (days <= 180) {
    return isDark ? COLOR_BLUE : COLOR_DARK_BLUE;
  }
  return isDark ? Colors.grey[300]! : Colors.grey[800]!;
}
