import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_history_entry.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/services/songs_history_service.dart';
import 'package:ccc_flutter/widgets/common/search_box.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/songs_history_screen/songs_history_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/song_summary.dart';
import '../song_screen/song_screen.dart';

class SongsHistoryScreen extends StatefulWidget {
  final Set<Song> songs;
  final BookService bookService;
  final Function(SongSummary, bool) setFavorite;

  SongsHistoryScreen({
    Key? key,
    required this.songs,
    required this.bookService,
    required this.setFavorite,
  }) : super(key: key);

  @override
  _SongsHistoryScreenState createState() => _SongsHistoryScreenState();
}

class _SongsHistoryScreenState extends State<SongsHistoryScreen> {
  final _txtController = TextEditingController();
  var _songsHistory = <SongsHistoryEntry>[];
  var _songsById = Map<String, Song>();
  var _searchString = "";

  List<SongsHistoryEntry> _getFilteredSongHistory() {
    final filteredSongHistory = _songsHistory
        .where((SongsHistoryEntry entry) =>
            _searchString == "" ||
            (_songsById.containsKey(entry.songId) &&
                _songsById[entry.songId]!
                    .searchableTitle
                    .contains(_searchString)) ||
            getSearchable(entry.getHumanReadableDateAdded())
                .contains(_searchString))
        .toList()
      ..sort((entry1, entry2) => entry2.dateAdded.compareTo(entry1.dateAdded));

    return filteredSongHistory;
  }

  @override
  void initState() {
    super.initState();

    for (var song in widget.songs) {
      _songsById[song.id] = song;
    }

    SongsHistoryService().getSongsHistory().then((songsHistory) {
      setState(() {
        _songsHistory = songsHistory;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Istoric cântări",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
                0, 0, AppBarHomeButton.visible(context) ? 0 : 5, 0),
            child: IconButton(
              icon: Icon(Icons.tonality),
              onPressed: () {
                BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
              },
              iconSize: 30.0,
            ),
          ),
          if (AppBarHomeButton.visible(context)) const AppBarHomeButton(),
        ],
      ),
      body: SafeArea(
        // The app bar already clears the status bar. In landscape the
        // camera cutout sits on the side. The system home buttons cover
        // the bottom in both orientations, so the list stays above them
        // and the rows remain tappable.
        top: false,
        left: landscape,
        right: landscape,
        bottom: true,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
              child: Column(
                verticalDirection: VerticalDirection.up,
                children: <Widget>[
                  SearchBox(
                      txtController: _txtController,
                      onTextChanged: (text) => setState(() {
                            _searchString = getSearchable(text);
                          }),
                      onClear: () => setState(() {
                            _searchString = "";
                          })),
                ],
              ),
            ),
            Expanded(
              child: SongsHistoryList(
                songsHistory: _getFilteredSongHistory(),
                songById: _songsById,
                onTap: (Song song) async {
                  Navigator.push(
                      context,
                      WebPageRoute(
                        settings: RouteSettings(
                          name: WebRouteNames.song,
                          arguments: song.id,
                        ),
                        builder: (context) => SongScreen(
                          song: song,
                          bookService: widget.bookService,
                          setFavorite: widget.setFavorite,
                        ),
                      ));
                  return;
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}
