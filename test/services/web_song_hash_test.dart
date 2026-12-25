import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/web_song_hash.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song({
  required String bookId,
  required String title,
  int? number,
}) {
  return Song(
    bookId: bookId,
    title: title,
    number: number,
    text: 'text',
    searchableTitle: title.toLowerCase(),
    searchableText: 'text',
  );
}

void main() {
  group('encodeSongHash', () {
    test('keeps a numbered song id unchanged', () {
      expect(encodeSongHash('CC119'), 'CC119');
    });

    test('encodes spaces and punctuation in an unnumbered id', () {
      expect(
        encodeSongHash('CorLacrimi nu-s'),
        'CorLacrimi%20nu-s',
      );
    });
  });

  group('decodeSongHash', () {
    test('reads a numbered song from the hash', () {
      expect(decodeSongHash('#CC119'), 'CC119');
      expect(decodeSongHash('CC119'), 'CC119');
    });

    test('reads an encoded unnumbered song id', () {
      expect(decodeSongHash('#CorLacrimi%20nu-s'), 'CorLacrimi nu-s');
    });

    test('treats a missing or blank hash as no song', () {
      expect(decodeSongHash(null), isNull);
      expect(decodeSongHash(''), isNull);
      expect(decodeSongHash('#'), isNull);
      expect(decodeSongHash('#/'), isNull);
      expect(decodeSongHash('   '), isNull);
    });

    test('strips a Flutter hash-route slash', () {
      expect(decodeSongHash('#/CC119'), 'CC119');
    });
  });

  group('songById', () {
    final songs = [
      _song(bookId: 'CC', title: 'De ne urăște lumea', number: 119),
      _song(bookId: 'Cor', title: 'Lacrimi nu-s'),
    ];

    test('finds numbered and unnumbered songs', () {
      expect(songById(songs, 'CC119')?.title, 'De ne urăște lumea');
      expect(songById(songs, 'CorLacrimi nu-s')?.bookId, 'Cor');
    });

    test('returns null for an unknown id', () {
      expect(songById(songs, 'CC9999'), isNull);
    });
  });
}
