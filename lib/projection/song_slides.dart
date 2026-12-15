/// Turns raw song text into projector slides.
///
/// The split follows what OpenLP, OpenSong, and Quelea do with plain lyrics:
/// a blank line or a verse / refrain / bridge tag starts a new section.
/// A stanza of up to [_maxLinesPerSlide] lines stays on one slide (4-line and
/// 6-line hymn stanzas, the usual meters). Longer sections start with slides
/// of [_splitTarget] lines, and the tail stays together when it still fits
/// in one slide. The refrain is shown where the text places it; nothing is
/// repeated unless the song already repeats it.
const int _maxLinesPerSlide = 6;
const int _splitTarget = 4;

final _verseWithText = RegExp(r'^(\d+)\s*[\.\)]\s*(.*)$');
final _verseNumberOnly = RegExp(r'^\d+$');
final _chorus = RegExp(
  r'^(?:Refren|Refrain|Chorus|Coro|Ref)(?!\p{L})\s*[:.\-]?\s*(.*)$',
  caseSensitive: false,
  unicode: true,
);
final _chorusROnly = RegExp(r'^R\s*$');
final _chorusRPunct = RegExp(r'^R\s*[:.\-]\s*(.*)$');
final _bridge = RegExp(
  r'^(Bridge|Intro|Ending|Coda|Outro|Interludiu|Pre-Chorus|Prechorus|Pre-Refren)(?!\p{L})\s*[:.\-]?\s*(.*)$',
  caseSensitive: false,
  unicode: true,
);
final _chord = RegExp(
  r'\[(?:[A-G])(?:#|b)?(?:maj|min|m|dim|aug|sus|add)?\d*(?:/[A-G](?:#|b)?)?\]',
  caseSensitive: false,
);
final _rule = RegExp(r'^[-–—=_*]{3,}$');
final _multiSpace = RegExp(r'[ \t]{2,}');

enum ProjectionSlideKind { title, lyrics }

class ProjectionSlide {
  final ProjectionSlideKind kind;
  final String label;
  final List<String> lines;
  final String? credit;

  const ProjectionSlide({
    required this.kind,
    required this.label,
    required this.lines,
    this.credit,
  });

  bool get isTitle => kind == ProjectionSlideKind.title;
}

enum _Kind { verse, chorus, bridge, other }

class _Marker {
  final _Kind kind;
  final String? number;
  final String? tag;
  final String remainder;

  const _Marker(this.kind, this.remainder, {this.number, this.tag});
}

class _Section {
  final _Kind kind;
  final String? number;
  final String? tag;
  final List<String> lines;

  _Section(this.kind, {this.number, this.tag}) : lines = <String>[];
}

/// Title slide first, then one or more lyric slides.
List<ProjectionSlide> buildProjectionSlides({
  required String title,
  String? author,
  String? composer,
  required String lyrics,
}) {
  final slides = <ProjectionSlide>[
    ProjectionSlide(
      kind: ProjectionSlideKind.title,
      label: '',
      lines: <String>[title.trim()],
      credit: _credits(author, composer),
    ),
  ];

  final sections = _segment(lyrics);
  final numberImplicit =
      !sections.any((section) => section.kind == _Kind.verse) &&
      sections.where((section) => section.kind == _Kind.other).length > 1;
  var implicit = 0;
  for (final section in sections) {
    if (section.kind == _Kind.other) implicit++;
    final label = _label(section, implicit, numberImplicit);
    final parts = _packLines(section.lines);
    for (var i = 0; i < parts.length; i++) {
      slides.add(
        ProjectionSlide(
          kind: ProjectionSlideKind.lyrics,
          label: _partLabel(label, i, parts.length),
          lines: parts[i],
        ),
      );
    }
  }
  return slides;
}

String? _credits(String? author, String? composer) {
  final lines = <String>[];
  final text = author?.trim();
  final music = composer?.trim();
  if (text != null && text.isNotEmpty) lines.add('Text: $text');
  if (music != null && music.isNotEmpty) lines.add('Muzică: $music');
  if (lines.isEmpty) return null;
  return lines.join('\n');
}

String _label(_Section section, int implicit, bool numberImplicit) {
  switch (section.kind) {
    case _Kind.verse:
      return 'Strofa ${section.number}';
    case _Kind.chorus:
      return 'Refren';
    case _Kind.bridge:
      return section.tag ?? '';
    case _Kind.other:
      return numberImplicit ? 'Strofa $implicit' : '';
  }
}

String _partLabel(String label, int index, int count) {
  if (count == 1) return label;
  final part = '${index + 1}/$count';
  if (label.isEmpty) return part;
  return '$label · $part';
}

List<_Section> _segment(String lyrics) {
  final sections = <_Section>[];
  _Section? current;

  void start(_Marker marker) {
    current = _Section(marker.kind, number: marker.number, tag: marker.tag);
    sections.add(current!);
    if (marker.remainder.isNotEmpty) {
      current!.lines.add(marker.remainder);
    }
  }

  for (final raw in lyrics.split(RegExp(r'\r?\n'))) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || _rule.hasMatch(trimmed)) {
      current = null;
      continue;
    }
    final cleaned = _stripChords(trimmed);
    if (cleaned.isEmpty) continue;

    final marker = _matchMarker(cleaned);
    if (marker != null) {
      start(marker);
      continue;
    }
    if (current == null) {
      current = _Section(_Kind.other);
      sections.add(current!);
    }
    current!.lines.add(cleaned);
  }

  sections.removeWhere((section) => section.lines.isEmpty);
  return sections;
}

String _stripChords(String line) {
  if (!_chord.hasMatch(line)) return line;
  return line.replaceAll(_chord, ' ').replaceAll(_multiSpace, ' ').trim();
}

_Marker? _matchMarker(String line) {
  final verse = _verseWithText.firstMatch(line);
  if (verse != null) {
    return _Marker(
      _Kind.verse,
      (verse.group(2) ?? '').trim(),
      number: verse.group(1),
    );
  }
  if (_verseNumberOnly.hasMatch(line)) {
    return _Marker(_Kind.verse, '', number: line);
  }

  final chorus = _chorus.firstMatch(line);
  if (chorus != null) {
    return _Marker(_Kind.chorus, (chorus.group(1) ?? '').trim());
  }
  if (_chorusROnly.hasMatch(line)) {
    return const _Marker(_Kind.chorus, '');
  }
  final rPunct = _chorusRPunct.firstMatch(line);
  if (rPunct != null) {
    return _Marker(_Kind.chorus, (rPunct.group(1) ?? '').trim());
  }

  final bridge = _bridge.firstMatch(line);
  if (bridge != null) {
    return _Marker(
      _Kind.bridge,
      (bridge.group(2) ?? '').trim(),
      tag: bridge.group(1),
    );
  }
  return null;
}

/// Slides of [_splitTarget] lines, then one last slide with whatever remains
/// as long as that remainder still fits ([_maxLinesPerSlide]). A 10-line
/// chorus becomes 4 + 6, not 4 + 3 + 3.
List<List<String>> _packLines(List<String> lines) {
  if (lines.length <= _maxLinesPerSlide) {
    return <List<String>>[List<String>.from(lines)];
  }
  final parts = <List<String>>[];
  var cursor = 0;
  while (lines.length - cursor > _maxLinesPerSlide) {
    parts.add(lines.sublist(cursor, cursor + _splitTarget));
    cursor += _splitTarget;
  }
  parts.add(lines.sublist(cursor));
  return parts;
}
