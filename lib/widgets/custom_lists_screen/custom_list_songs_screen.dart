import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/common/song_list.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/common/song_list_share.dart';
import 'package:ccc_flutter/widgets/song_screen/song_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomListSongsScreen extends StatefulWidget {
  final CustomList list;
  final Set<Song> songs;
  final BookService bookService;
  final Function(SongSummary, bool) setFavorite;
  final bool showHomeButton;

  CustomListSongsScreen({
    Key? key,
    required this.list,
    required this.songs,
    required this.bookService,
    required this.setFavorite,
    this.showHomeButton = true,
  }) : super(key: key);

  @override
  _CustomListSongsScreenState createState() => _CustomListSongsScreenState();
}

class _CustomListSongsScreenState extends State<CustomListSongsScreen> {
  List<SongSummary> _listSongs = [];
  bool _reordering = false;

  @override
  void initState() {
    super.initState();
    _resolveSongs();
  }

  List<SongSummary> _catalog() {
    return widget.bookService.catalogForLists(widget.songs);
  }

  void _resolveSongs() {
    setState(() {
      _listSongs = widget.bookService.resolveListSongs(widget.list, _catalog());
    });
  }

  Future<void> _removeSong(SongSummary song) async {
    setState(() {
      _listSongs.remove(song);
    });
    await widget.bookService.removeSongFromList(widget.list.id, song);
  }

  Future<void> _shareList() async {
    await shareSongList(_listSongs);
  }

  void _toggleReorder() {
    setState(() {
      _reordering = !_reordering;
    });
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    setState(() {
      final song = _listSongs.removeAt(oldIndex);
      _listSongs.insert(newIndex, song);
    });
    await widget.bookService.setListSongOrder(
      widget.list.id,
      _listSongs.map((s) => s.id).toList(),
    );
  }

  Future<void> _resetSongOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Ordinea implicită"),
        content: Text("Sigur vrei să revii la ordinea implicită a cântărilor?"),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Anulează"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Resetează"),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await widget.bookService.resetListSongOrder(widget.list.id);
    if (!mounted) {
      return;
    }
    _resolveSongs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.list.name,
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          if (widget.list.customOrder && !_reordering)
            IconButton(
              tooltip: 'Ordinea implicită',
              icon: Icon(Icons.restart_alt),
              onPressed: _resetSongOrder,
              iconSize: 30.0,
            ),
          if (_listSongs.length > 1)
            IconButton(
              tooltip: _reordering ? 'Gata' : 'Reordonează',
              icon: Icon(_reordering ? Icons.check : Icons.reorder),
              onPressed: _toggleReorder,
              iconSize: 30.0,
            ),
          if (_listSongs.isNotEmpty && !_reordering)
            IconButton(
              tooltip: 'Distribuie',
              icon: Icon(Icons.share),
              onPressed: _shareList,
              iconSize: 30.0,
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                0,
                0,
                widget.showHomeButton && !AppBarHomeButton.visible(context)
                    ? 5
                    : 0,
                0),
            child: IconButton(
              icon: Icon(Icons.tonality),
              onPressed: () {
                BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
              },
              iconSize: 30.0,
            ),
          ),
          if (widget.showHomeButton && AppBarHomeButton.visible(context))
            const AppBarHomeButton(),
        ],
      ),
      body: _listSongs.isEmpty
          ? Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text(
                  "Lista este goală.\nAdaugă cântări din ecranul unei cântări, cu butonul de adăugare în listă.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            )
          : Column(
              children: <Widget>[
                if (_reordering)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      "Trage cântările pentru a le pune în ordinea dorită.",
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ),
                Expanded(
                  child: SongList(
                    songs: _listSongs,
                    onRemove: _reordering ? null : _removeSong,
                    onReorder: _reordering ? _onReorder : null,
                    onTap: (SongSummary song) async {
                      Navigator.push(
                          context,
                          WebPageRoute(
                            settings: RouteSettings(
                              name: WebRouteNames.song,
                              arguments: widget.songs.lookup(song)!.id,
                            ),
                            builder: (context) => SongScreen(
                              song: widget.songs.lookup(song)!,
                              bookService: widget.bookService,
                              setFavorite: widget.setFavorite,
                            ),
                          )).then((_) => _resolveSongs());
                      return;
                    },
                  ),
                )
              ],
            ),
    );
  }
}
