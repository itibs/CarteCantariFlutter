import 'package:ccc_flutter/projection/song_slides.dart';
import 'package:flutter_test/flutter_test.dart';

List<ProjectionSlide> lyricSlides(String lyrics) {
  return buildProjectionSlides(
    title: 'Titlu',
    lyrics: lyrics,
  ).where((slide) => !slide.isTitle).toList();
}

void main() {
  test('opens on a title slide with the credits', () {
    final slides = buildProjectionSlides(
      title: 'Măreț',
      author: 'Autor',
      composer: 'Comp',
      lyrics: '1. Una',
    );

    expect(slides.first.isTitle, isTrue);
    expect(slides.first.lines, ['Măreț']);
    expect(slides.first.credit, 'Text: Autor\nMuzică: Comp');
  });

  test('omits the credit block when the song has no author or composer', () {
    final slides = buildProjectionSlides(title: 'Titlu', lyrics: 'Una');
    expect(slides.first.credit, isNull);
    expect(lyricSlides('Una').single.lines, ['Una']);
    expect(lyricSlides('Una').single.label, isEmpty);
  });

  test('splits numbered verses and a refrain without keeping the tags', () {
    final slides = lyricSlides('''
1. Rămâi cu mine
azi

2) A doua
strofă

Refren:
Cântăm
azi

R
Doar atât

R: Și încă
''');

    expect(slides.map((slide) => slide.label), [
      'Strofa 1',
      'Strofa 2',
      'Refren',
      'Refren',
      'Refren',
    ]);
    expect(slides[0].lines, ['Rămâi cu mine', 'azi']);
    expect(slides[1].lines, ['A doua', 'strofă']);
    expect(slides[2].lines, ['Cântăm', 'azi']);
    expect(slides[3].lines, ['Doar atât']);
    expect(slides[4].lines, ['Și încă']);
  });

  test(
    'does not treat a lyric that starts with R or Refren as a refrain tag',
    () {
      final slides = lyricSlides('Rămâi cu mine\nRefrenul este mare');

      expect(slides, hasLength(1));
      expect(slides.single.label, isEmpty);
      expect(slides.single.lines, ['Rămâi cu mine', 'Refrenul este mare']);
    },
  );

  test('numbers plain stanzas separated by blank lines', () {
    final slides = lyricSlides('Una\nDouă\n\nTrei\nPatru');

    expect(slides.map((slide) => slide.label), ['Strofa 1', 'Strofa 2']);
    expect(slides[0].lines, ['Una', 'Două']);
    expect(slides[1].lines, ['Trei', 'Patru']);
  });

  test('a bridge tag becomes its own slide', () {
    final slides = lyricSlides('Bridge:\nPeste vale');

    expect(slides.single.label, 'Bridge');
    expect(slides.single.lines, ['Peste vale']);
  });

  test('keeps a 6-line stanza together and packs a longer one evenly', () {
    final six = lyricSlides('1. a\nb\nc\nd\ne\nf');
    expect(six, hasLength(1));
    expect(six.single.lines, hasLength(6));

    final seven = lyricSlides('1. a\nb\nc\nd\ne\nf\ng');
    expect(seven.map((slide) => slide.lines.length), [4, 3]);
    expect(seven[0].label, 'Strofa 1 · 1/2');
    expect(seven[1].label, 'Strofa 1 · 2/2');

    final nine = lyricSlides('1. a\nb\nc\nd\ne\nf\ng\nh\ni');
    expect(nine.map((slide) => slide.lines.length), [4, 5]);

    final ten = lyricSlides('1. a\nb\nc\nd\ne\nf\ng\nh\ni\nj');
    expect(ten.map((slide) => slide.lines.length), [4, 6]);

    final fourteen = lyricSlides('1. a\nb\nc\nd\ne\nf\ng\nh\ni\nj\nk\nl\nm\nn');
    expect(fourteen.map((slide) => slide.lines.length), [4, 4, 6]);
  });

  test('drops chord symbols and does not split the verse on a chord line', () {
    final slides = lyricSlides(
      '1. Cântă [G] Domnului [D]\n[Am] [F]\nazi (bis)',
    );

    expect(slides.single.lines, ['Cântă Domnului', 'azi (bis)']);
  });

  test(
    'a rule line starts a new section, and Windows newlines still split',
    () {
      final ruled = lyricSlides('Una\n---\nDouă');
      expect(ruled.map((slide) => slide.lines), [
        ['Una'],
        ['Două'],
      ]);

      final windows = lyricSlides('1. Una\r\nDouă\r\n\r\nRefren\r\nCor');
      expect(windows[0].lines, ['Una', 'Două']);
      expect(windows[1].label, 'Refren');
      expect(windows[1].lines, ['Cor']);
    },
  );

  test('does not invent a second refrain', () {
    final slides = lyricSlides('1. Una\n\nRefren\nCor\n\n2. Două');

    expect(slides.where((slide) => slide.label == 'Refren'), hasLength(1));
    expect(slides.map((slide) => slide.label), [
      'Strofa 1',
      'Refren',
      'Strofa 2',
    ]);
  });
}
