import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/common/popup_menu_item_label.dart';
import 'package:ccc_flutter/widgets/common/song_list_share.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:ccc_flutter/widgets/song_screen/save_to_list_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'custom_list_songs_screen.dart';

class CustomListsScreen extends StatefulWidget {
  final Set<Song> songs;
  final BookService bookService;
  final Function(SongSummary, bool) setFavorite;

  /// When false, opening a list hides the home button, so back returns
  /// to the screen that opened the lists (for example a song).
  final bool showHomeButton;

  CustomListsScreen({
    Key? key,
    required this.songs,
    required this.bookService,
    required this.setFavorite,
    this.showHomeButton = true,
  }) : super(key: key);

  @override
  _CustomListsScreenState createState() => _CustomListsScreenState();
}

class _CustomListsScreenState extends State<CustomListsScreen> {
  List<CustomList>? _lists;
  bool _customOrder = false;
  bool _reordering = false;

  /// Working copy used while the user is dragging lists.
  List<CustomList>? _reorderLists;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    final lists = await widget.bookService.getCustomLists();
    final customOrder = await widget.bookService.listsUseCustomOrder();
    if (mounted) {
      setState(() {
        _lists = lists;
        _customOrder = customOrder;
        if (_reordering) {
          _reorderLists =
              List<CustomList>.of(_displayedFrom(lists, customOrder));
        }
      });
    }
  }

  List<CustomList> _displayedFrom(List<CustomList> lists, bool customOrder) {
    if (customOrder) {
      return List<CustomList>.of(lists);
    }
    // Display a copy sorted by name. [lists] is the live stored collection,
    // so sorting it in place would rewrite saved list order.
    return List<CustomList>.of(lists)
      ..sort((a, b) => compareRomanianNames(a.name, b.name));
  }

  List<CustomList>? get _displayedLists {
    final lists = _lists;
    if (lists == null) {
      return null;
    }
    if (_reordering) {
      return _reorderLists ?? _displayedFrom(lists, _customOrder);
    }
    return _displayedFrom(lists, _customOrder);
  }

  Future<void> _createList() async {
    final name = await promptForListName(context, title: "Listă nouă");
    if (name == null || name.trim().isEmpty) {
      return;
    }
    await widget.bookService.createList(name.trim());
    await _loadLists();
  }

  Future<void> _renameList(CustomList list) async {
    final name = await promptForListName(context,
        title: "Redenumește lista", initialValue: list.name);
    if (name == null || name.trim().isEmpty) {
      return;
    }
    await widget.bookService.renameList(list.id, name.trim());
    await _loadLists();
  }

  Future<void> _deleteList(CustomList list) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Șterge lista"),
        content: Text('Sigur vrei să ștergi lista "${list.name}"?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Anulează"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Șterge"),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await widget.bookService.deleteList(list.id);
    await _loadLists();
  }

  Future<void> _togglePinned(CustomList list) async {
    await widget.bookService.setListPinned(list.id, !list.pinned);
    await _loadLists();
  }

  Future<void> _shareList(CustomList list) async {
    final songs = widget.bookService.resolveListSongs(
        list, widget.bookService.catalogForLists(widget.songs));
    await shareSongList(songs);
  }

  void _toggleReorder() {
    final displayed = _displayedLists;
    setState(() {
      _reordering = !_reordering;
      _reorderLists = _reordering && displayed != null
          ? List<CustomList>.of(displayed)
          : null;
    });
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    final lists = _reorderLists;
    if (lists == null) {
      return;
    }
    setState(() {
      final list = lists.removeAt(oldIndex);
      lists.insert(newIndex, list);
    });
    await widget.bookService
        .setCustomListsOrder(lists.map((list) => list.id).toList());
    await _loadLists();
  }

  Future<void> _resetListOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Ordinea implicită"),
        content: Text("Sigur vrei să revii la ordinea alfabetică a listelor?"),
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
    await widget.bookService.resetCustomListsOrder();
    await _loadLists();
  }

  String _songCountLabel(CustomList list) {
    final count = list.songIds.length;
    return count == 1 ? "1 cântare" : "$count cântări";
  }

  Widget _buildTrailing(CustomList list) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          icon: Icon(
            list.pinned ? Icons.push_pin : Icons.push_pin_outlined,
            color: list.pinned ? Theme.of(context).colorScheme.primary : null,
          ),
          tooltip: list.pinned
              ? "Nu mai afișa pe ecranul principal"
              : "Afișează pe ecranul principal",
          onPressed: () => _togglePinned(list),
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case "share":
                _shareList(list);
              case "rename":
                _renameList(list);
              case "delete":
                _deleteList(list);
            }
          },
          itemBuilder: (context) => <PopupMenuEntry<String>>[
            if (list.songIds.isNotEmpty)
              const PopupMenuItem(
                value: "share",
                child: PopupMenuItemLabel(
                  icon: Icons.share,
                  label: "Distribuie",
                ),
              ),
            const PopupMenuItem(
              value: "rename",
              child: PopupMenuItemLabel(
                icon: Icons.edit,
                label: "Redenumește",
              ),
            ),
            const PopupMenuItem(
              value: "delete",
              child: PopupMenuItemLabel(
                icon: Icons.delete,
                label: "Șterge",
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildListTile(CustomList list, {int? reorderIndex}) {
    final tile = ListTile(
      leading: Icon(Icons.playlist_play, size: 32),
      title: Text(
        list.name,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(_songCountLabel(list)),
      trailing: reorderIndex == null ? _buildTrailing(list) : null,
      onTap: reorderIndex == null
          ? () {
              Navigator.push(
                  context,
                  WebPageRoute(
                    settings:
                        const RouteSettings(name: WebRouteNames.listSongs),
                    builder: (context) => CustomListSongsScreen(
                      list: list,
                      songs: widget.songs,
                      bookService: widget.bookService,
                      setFavorite: widget.setFavorite,
                      showHomeButton: widget.showHomeButton,
                    ),
                  )).then((_) => _loadLists());
            }
          : null,
    );

    if (reorderIndex == null) {
      return tile;
    }

    // In custom-order mode the left and middle of the row start a drag.
    // Pin and the overflow menu stay outside that area so they remain usable.
    return Material(
      key: ValueKey(list.id),
      color: Colors.transparent,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ReorderableDragStartListener(
              index: reorderIndex,
              child: tile,
            ),
          ),
          _buildTrailing(list),
        ],
      ),
    );
  }

  Widget _buildHint(String text) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedLists = _displayedLists;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final canReorder = displayedLists != null && displayedLists.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Text("Listele mele"),
        actions: <Widget>[
          if (_customOrder && !_reordering)
            IconButton(
              tooltip: 'Ordinea implicită',
              icon: Icon(Icons.restart_alt),
              onPressed: _resetListOrder,
              iconSize: 30.0,
            ),
          if (canReorder)
            IconButton(
              tooltip: _reordering ? 'Gata' : 'Reordonează',
              icon: Icon(_reordering ? Icons.check : Icons.reorder),
              onPressed: _toggleReorder,
              iconSize: 30.0,
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(0, 0, 5, 0),
            child: IconButton(
              icon: Icon(Icons.tonality),
              onPressed: () {
                BlocProvider.of<ThemeBloc>(context).add(ThemeChanged());
              },
              iconSize: 30.0,
            ),
          ),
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
        child: displayedLists == null
            ? Center(child: CircularProgressIndicator())
            : displayedLists.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.queue_music,
                              size: 60, color: Theme.of(context).hintColor),
                          SizedBox(height: 15),
                          Text(
                            "Nu ai încă nicio listă.\nApasă + ca să creezi una.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      _buildHint(_reordering
                          ? "Trage listele pentru a le pune în ordinea dorită."
                          : "Dacă faci pin la o listă, aceasta va apărea în dropdown-ul de pe ecranul principal de unde selectezi cartea"),
                      Expanded(
                        child: _reordering
                            ? ReorderableListView.builder(
                                buildDefaultDragHandles: false,
                                itemCount: displayedLists.length,
                                onReorderItem: _onReorder,
                                itemBuilder: (context, index) {
                                  return _buildListTile(
                                    displayedLists[index],
                                    reorderIndex: index,
                                  );
                                },
                              )
                            : ListView(
                                children: <Widget>[
                                  ...displayedLists.map(_buildListTile),
                                ],
                              ),
                      ),
                    ],
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createList,
        shape: CircleBorder(),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        tooltip: "Listă nouă",
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
