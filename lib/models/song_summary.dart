import 'package:ccc_flutter/helpers.dart';
import 'package:ccc_flutter/play_history.dart';

class SongSummary implements Comparable<SongSummary> {
  String bookId;
  String title;
  int? number;
  String? author;
  String? composer;
  String? originalTitle;
  String? references;
  List<String>? tags;
  String searchableTitle;
  String? pitch;
  List<String>? playDates;
  String? lastSung;

  SongSummary({
    required this.bookId,
    required this.title,
    this.number,
    this.author,
    this.composer,
    this.originalTitle,
    this.references,
    this.pitch,
    this.tags,
    required this.searchableTitle,
    this.playDates,
    this.lastSung,
  });

  factory SongSummary.fromJson(Map<String, dynamic> json, {String? bookId}) {
    bookId = json['book_id'] ?? bookId;
    var title = json['title'];
    var number = json['number'] != null ? int.parse(json['number']) : null;
    var author = json['author'];
    var composer = json['composer'];
    var originalTitle = json['original_title'];
    var references = json['references'];
    var pitch = json['pitch'];
    var tags = json['tags'];
    final playDates = parsePlayDateList(json['play_dates']);
    final lastSung = json['last_sung']?.toString().trim();

    var strNumber = number != null ? number.toString() : "";
    var strBookAndNum = bookId! + " " + strNumber;
    var strippedBookAndNum = strBookAndNum.replaceAll(" ", "");
    var searchableTitle = json['searchable_title'] ??
        getSearchable(strippedBookAndNum + " " + strBookAndNum + " " + title);

    return SongSummary(
      bookId: bookId,
      title: title,
      number: number,
      author: author,
      composer: composer,
      originalTitle: originalTitle,
      references: references,
      pitch: pitch,
      tags: tags?.cast<String>(),
      searchableTitle: searchableTitle,
      playDates: playDates.isEmpty ? null : playDates,
      lastSung: (lastSung == null || lastSung.isEmpty) ? null : lastSung,
    );
  }

  Map<String, dynamic> toJson() {
    final songJson = {
      'book_id': bookId,
      'title': title,
      'number': number?.toString(),
      'author': author,
      'composer': composer,
      'original_title': originalTitle,
      'references': references,
      'tags': tags,
      'searchable_title': searchableTitle,
      'play_dates': playDates,
      'last_sung': lastSung,
    };
    return songJson;
  }

  DateTime? get lastSungDate =>
      lastSungFrom(lastSung: lastSung, playDates: playDates);

  String get idV1 {
    return number.toString() + " " + title;
  }

  String get id {
    return bookId + (number?.toString() ?? title);
  }

  String get fullTitle {
    return bookId +
        " " +
        (number != null ? number.toString() + ". " : "") +
        title;
  }

  String get bookAndNum {
    if (number != null) {
      return bookId + " " + number.toString();
    }
    return bookId;
  }

  /// Full list-row label: [bookAndNum], a space, then [title].
  /// Share uses this string; list rows use the same [bookAndNum] prefix
  /// in a separate Text so it can keep its own style.
  String get listDisplayName => bookAndNum + " " + title;

  @override
  int compareTo(SongSummary other) {
    if (this.number != null && other.number != null && this.number != other.number) {
      return this.number!.compareTo(other.number!);
    }
    return this.title.compareTo(other.title);
  }

  @override
  bool operator ==(other) => other is SongSummary && id == other.id;

  @override
  int get hashCode => this.id.hashCode;
}
