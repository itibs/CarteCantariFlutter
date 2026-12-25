import 'package:ccc_flutter/blocs/theme/theme_bloc.dart';
import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/services/book_service.dart';
import 'package:ccc_flutter/widgets/categories_screen/category_songs_screen.dart';
import 'package:ccc_flutter/widgets/categories_screen/category_list.dart';
import 'package:ccc_flutter/widgets/common/search_box.dart';
import 'package:ccc_flutter/widgets/common/web_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CategoriesScreen extends StatefulWidget {
  final Set<Song> songs;
  final BookService bookService;
  final Function(SongSummary, bool) setFavorite;
  final Map<String, List<Song>> categories;

  CategoriesScreen({
    Key? key,
    required this.songs,
    required this.bookService,
    required this.setFavorite,
  })  : categories = getCategories(songs.toList()),
        super(key: key);

  @override
  _CategoriesScreenState createState() => _CategoriesScreenState();

  static Map<String, List<Song>> getCategories(List<Song> songs) {
    var categories = new Map<String, List<Song>>();
    for (var song in songs) {
      if (song.tags == null) {
        continue;
      }
      for (var tag in song.tags!) {
        if (!categories.containsKey(tag)) {
          categories[tag] = [];
        }
        categories[tag]!.add(song);
      }
    }
    return categories;
  }
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _txtController = TextEditingController();
  var _searchString = "";

  Map<String, List<Song>> _getFilteredCategories() {
    final filteredCategories = widget.categories.keys
        .where((String category) =>
            _searchString == "" ||
            getSearchable(category).contains(_searchString))
        .toList();

    return Map.fromIterable(filteredCategories,
        key: (e) => e, value: (e) => widget.categories[e]!);
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Categorii (doar CC)",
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
              child: CategoryList(
                categories: _getFilteredCategories(),
                onTap: (String category, List<Song> songs) async {
                  Navigator.push(
                      context,
                      WebPageRoute(
                        settings: const RouteSettings(
                            name: WebRouteNames.categorySongs),
                        builder: (context) => CategorySongsScreen(
                          category: category,
                          songs: songs.toSet(),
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
