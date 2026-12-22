import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/common/song_list.dart';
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
      _listSongs =
          widget.bookService.resolveListSongs(widget.list, _catalog());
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

  Future<void> _toggleReorder() async {
    if (!_reordering &&
        widget.list.hasCustomOrder &&
        !widget.list.customOrder) {
      await widget.bookService.setListUsesCustomOrder(widget.list.id, true);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _reordering = !_reordering;
      _listSongs =
          widget.bookService.resolveListSongs(widget.list, _catalog());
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

  Future<void> _setUsesCustomOrder(bool useCustomOrder) async {
    if (_reordering || widget.list.customOrder == useCustomOrder) {
      return;
    }
    await widget.bookService
        .setListUsesCustomOrder(widget.list.id, useCustomOrder);
    if (!mounted) {
      return;
    }
    _resolveSongs();
  }

  Widget _orderToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: SegmentedButton<bool>(
        segments: <ButtonSegment<bool>>[
          const ButtonSegment<bool>(
            value: false,
            label: Text('Ordinea cărții'),
            tooltip: 'Ordinea din carte',
          ),
          ButtonSegment<bool>(
            value: true,
            label: const Text('Ordine personalizată'),
            tooltip: widget.list.hasCustomOrder
                ? 'Ordinea salvată'
                : 'Reordonează cântările pentru a salva o ordine',
            enabled: widget.list.hasCustomOrder,
          ),
        ],
        selected: <bool>{widget.list.customOrder},
        onSelectionChanged: (selection) {
          _setUsesCustomOrder(selection.first);
        },
      ),
    );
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
          IconButton(
            icon: Icon(Icons.tonality),
            onPressed: () {
              BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
            },
            iconSize: 30.0,
          ),
          if (widget.showHomeButton)
            Padding(
              padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
              child: IconButton(
                icon: Icon(Icons.home),
                onPressed: () {
                  Navigator.popUntil(context, ModalRoute.withName('/'));
                },
                iconSize: 30.0,
              ),
            ),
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
                if (_listSongs.length > 1 && !_reordering) _orderToggle(),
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
                          MaterialPageRoute(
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
