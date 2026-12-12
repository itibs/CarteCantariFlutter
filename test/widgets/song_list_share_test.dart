import 'package:ccc_flutter/models/song_summary.dart';
import 'package:ccc_flutter/widgets/common/song_list_share.dart';
import 'package:flutter_test/flutter_test.dart';

SongSummary song({
  required String book,
  required int? number,
  required String title,
}) {
  return SongSummary(
    bookId: book,
    title: title,
    number: number,
    searchableTitle: 'x',
  );
}

void main() {
  test('puts each song on its own line, as shown in the list', () {
    final text = songListShareText([
      song(book: 'CC', number: 5, title: 'Domnul e bun'),
      song(book: 'Cor', number: 12, title: 'Aleluia'),
      song(book: 'J', number: null, title: 'Jubilate'),
    ]);

    expect(
      text,
      'CC 5 Domnul e bun\n'
      'Cor 12 Aleluia\n'
      'J  Jubilate',
    );
  });

  test('empty list shares as empty text', () {
    expect(songListShareText([]), '');
  });
}
