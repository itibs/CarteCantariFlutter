import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/models/custom_list.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/common/app_scrollbar.dart';
import 'package:flutter/material.dart';

/// Bottom sheet that lets the user add/remove the given song
/// to/from their custom lists (and create a new list on the spot).
///
/// Pinning a list and browsing its songs happens on the lists screen,
/// opened with [onConfigureLists].
class SaveToListSheet extends StatefulWidget {
  final SongSummary song;
  final BookService bookService;
  final Future<void> Function() onConfigureLists;

  SaveToListSheet({
    Key? key,
    required this.song,
    required this.bookService,
    required this.onConfigureLists,
  }) : super(key: key);

  @override
  _SaveToListSheetState createState() => _SaveToListSheetState();
}

class _SaveToListSheetState extends State<SaveToListSheet> {
  List<CustomList>? _lists;
  Set<String> _memberListIds = {};

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    final lists = await widget.bookService.getCustomLists();
    final memberIds =
        await widget.bookService.getListIdsContaining(widget.song);
    if (mounted) {
      setState(() {
        _lists = lists;
        _memberListIds = memberIds;
      });
    }
  }

  Future<void> _toggleMembership(CustomList list, bool member) async {
    setState(() {
      if (member) {
        _memberListIds.add(list.id);
        if (!list.songIds.contains(widget.song.id)) {
          list.songIds.add(widget.song.id);
        }
      } else {
        _memberListIds.remove(list.id);
        list.songIds.remove(widget.song.id);
      }
    });
    if (member) {
      await widget.bookService.addSongToList(list.id, widget.song);
    } else {
      await widget.bookService.removeSongFromList(list.id, widget.song);
    }
  }

  Future<void> _createListAndAdd() async {
    final name = await promptForListName(context, title: "Listă nouă");
    if (name == null || name.trim().isEmpty) {
      return;
    }
    final list = await widget.bookService.createList(name.trim());
    await widget.bookService.addSongToList(list.id, widget.song);
    await _loadLists();
  }

  Future<void> _configureLists() async {
    await widget.onConfigureLists();
    await _loadLists();
  }

  String _subtitle(CustomList list) {
    final count = list.songIds.length;
    if (count == 0) {
      return "Listă goală";
    }
    return count == 1 ? "1 cântare" : "$count cântări";
  }

  @override
  Widget build(BuildContext context) {
    final lists = _lists;
    // Display a copy sorted by name. [_lists] is the live stored collection,
    // so sorting it in place would rewrite saved list order.
    final displayedLists = lists == null
        ? null
        : (List<CustomList>.of(lists)
          ..sort((a, b) => compareRomanianNames(a.name, b.name)));
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 5),
              child: Text(
                "Salvează în listă",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
              leading: Icon(Icons.add),
              title: Text(
                "Listă nouă",
                style: TextStyle(fontSize: 17),
              ),
              onTap: _createListAndAdd,
            ),
            ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
              leading: Icon(Icons.settings),
              title: Text(
                "Configurează liste",
                style: TextStyle(fontSize: 17),
              ),
              onTap: _configureLists,
            ),
            if (displayedLists == null)
              Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (displayedLists.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(20, 5, 20, 20),
                child: Text(
                  "Nu ai încă nicio listă. Creează una ca să salvezi cântarea.",
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              )
            else
              Flexible(
                child: AppScrollbar(
                  builder: (context, controller) => ListView(
                    controller: controller,
                    shrinkWrap: true,
                    children: displayedLists
                        .map((list) => CheckboxListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 12),
                              controlAffinity: ListTileControlAffinity.trailing,
                              secondary: Icon(Icons.playlist_play),
                              title: Text(
                                list.name,
                                style: TextStyle(fontSize: 17),
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(_subtitle(list)),
                              value: _memberListIds.contains(list.id),
                              onChanged: (value) =>
                                  _toggleMembership(list, value ?? false),
                            ))
                        .toList(),
                  ),
                ),
              ),
            SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Shows a dialog asking for a list name. Returns null if cancelled.
Future<String?> promptForListName(BuildContext context,
    {required String title, String initialValue = ""}) {
  final controller = TextEditingController(text: initialValue);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: "Numele listei"),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text("Anulează"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text("Salvează"),
        ),
      ],
    ),
  );
}
