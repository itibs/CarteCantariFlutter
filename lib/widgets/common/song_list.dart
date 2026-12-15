import 'package:ccc_flutter/blocs/settings/show_play_history/show_play_history.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/widgets/common/app_scrollbar.dart';
import 'package:ccc_flutter/widgets/common/play_history_list_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Wide lists, including the web column, keep the last-played date on the
/// title's line. Narrow lists use the compact badge so the title keeps room.
const double _kSingleLineHistoryMinWidth = 600;

class SongList extends StatelessWidget {
  final List<SongSummary> songs;
  final Future<void> Function(SongSummary) onTap;

  /// When set, each row shows a trash button on the right to remove the song.
  final void Function(SongSummary)? onRemove;

  SongList({required this.songs, required this.onTap, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showPlayHistory = context.watch<ShowPlayHistoryCubit>().state;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return SafeArea(
      // Side insets are only needed in landscape, where the camera cutout
      // sits beside the rows. The home buttons cover the bottom in both
      // orientations.
      top: false,
      left: landscape,
      right: landscape,
      bottom: true,
      child: AppScrollbar(
        builder: (context, controller) => LayoutBuilder(
          builder: (context, constraints) {
            final singleLine =
                constraints.maxWidth >= _kSingleLineHistoryMinWidth;
            return ListView.builder(
              controller: controller,
              padding: EdgeInsets.zero,
              itemCount: songs.length,
              itemBuilder: (context, i) {
                return _buildRow(
                  songs[i],
                  isDark,
                  showPlayHistory,
                  singleLine: singleLine,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildRow(
    SongSummary song,
    bool isDark,
    bool showPlayHistory, {
    required bool singleLine,
  }) {
    final numFont = TextStyle(
      fontSize: 20.0,
      fontWeight: FontWeight.w900,
      color: isDark ? COLOR_LIGHT_BLUE : COLOR_DARKER_BLUE,
    );

    final songTitleFont = const TextStyle(
      fontSize: 20.0,
      fontWeight: FontWeight.w500,
    );

    Widget txtNum = Text(
      song.bookAndNum + " ",
      style: numFont,
    );

    Widget txtTitle = Expanded(
        child: Text(
      song.title,
      style: songTitleFont,
      overflow: TextOverflow.fade,
      softWrap: false,
    ));

    final history =
        showPlayHistory && song.lastSungDate != null && onRemove == null
            ? PlayHistoryListSubtitle(song: song, singleLine: singleLine)
            : null;

    final removeButton = onRemove == null
        ? null
        : IconButton(
            icon: Icon(Icons.delete_outline),
            tooltip: "Scoate din listă",
            onPressed: () => onRemove!(song),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(
              minWidth: PlayHistoryListSubtitle.badgeExtent,
              minHeight: PlayHistoryListSubtitle.badgeExtent,
            ),
          );

    return InkWell(
      onTap: () async {
        await onTap(song);
      },
      child: SizedBox(
        height: PlayHistoryListSubtitle.badgeExtent,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 10),
          child: Row(
            children: [
              txtNum,
              txtTitle,
              if (history != null) history,
              if (removeButton != null) removeButton,
            ],
          ),
        ),
      ),
    );
  }
}
