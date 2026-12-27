import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

MaterialColor createMaterialColor(Color color) {
  List strengths = <double>[.05];
  Map<int, Color> swatch = <int, Color>{};
  final int r = (color.r * 255.0).round() & 0xff;
  final int g = (color.g * 255.0).round() & 0xff;
  final int b = (color.b * 255.0).round() & 0xff;

  for (int i = 1; i < 10; i++) {
    strengths.add(0.1 * i);
  }
  strengths.forEach((strength) {
    final double ds = 0.5 - strength;
    swatch[(strength * 1000).round()] = Color.fromRGBO(
      r + ((ds < 0 ? r : (255 - r)) * ds).round(),
      g + ((ds < 0 ? g : (255 - g)) * ds).round(),
      b + ((ds < 0 ? b : (255 - b)) * ds).round(),
      1,
    );
  });
  return MaterialColor(color.toARGB32(), swatch);
}

String getSearchable(String s) {
  s = s.toLowerCase();
  s = s
      .replaceAll(new RegExp(r"[ăâ]"), "a")
      .replaceAll(new RegExp(r"[îÎ]"), "i")
      .replaceAll(new RegExp(r"[țţ]"), "t")
      .replaceAll(new RegExp(r"[șş]"), "s")
      .replaceAll(new RegExp(r"[^a-z0-9 ]"), " ")
      .split(new RegExp(r" +"))
      .join(" ")
      .trim();

  return s;
}

/// Romanian alphabet ranks used by [compareRomanianNames].
/// A, Ă, Â, B … I, Î, J … S, Ș, T, Ț, U … Z.
const Map<int, int> _romanianLetterRanks = {
  0x61: 0, // a
  0x103: 1, // ă
  0xE2: 2, // â
  0x62: 3, // b
  0x63: 4, // c
  0x64: 5, // d
  0x65: 6, // e
  0x66: 7, // f
  0x67: 8, // g
  0x68: 9, // h
  0x69: 10, // i
  0xEE: 11, // î
  0x6A: 12, // j
  0x6B: 13, // k
  0x6C: 14, // l
  0x6D: 15, // m
  0x6E: 16, // n
  0x6F: 17, // o
  0x70: 18, // p
  0x71: 19, // q
  0x72: 20, // r
  0x73: 21, // s
  0x219: 22, // ș
  0x15F: 22, // ş (cedilla)
  0x74: 23, // t
  0x21B: 24, // ț
  0x163: 24, // ţ (cedilla)
  0x75: 25, // u
  0x76: 26, // v
  0x77: 27, // w
  0x78: 28, // x
  0x79: 29, // y
  0x7A: 30, // z
};

int _compareRomanianRune(int a, int b) {
  final rankA = _romanianLetterRanks[a];
  final rankB = _romanianLetterRanks[b];
  if (rankA != null && rankB != null) {
    return rankA.compareTo(rankB);
  }
  if (rankA != null) {
    return 1;
  }
  if (rankB != null) {
    return -1;
  }
  return a.compareTo(b);
}

/// Case-insensitive comparison of names in Romanian alphabetical order.
///
/// Diacritics are distinct letters (A < Ă < Â, I < Î, S < Ș, T < Ț), matching
/// Romanian dictionary order. Cedilla and comma-below forms of ș/ț compare
/// equal. Non-letters such as spaces and punctuation sort before letters.
int compareRomanianNames(String a, String b) {
  final left = a.toLowerCase().runes.toList();
  final right = b.toLowerCase().runes.toList();
  final length = left.length < right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final cmp = _compareRomanianRune(left[i], right[i]);
    if (cmp != 0) {
      return cmp;
    }
  }
  return left.length.compareTo(right.length);
}

void showToast(String toastMessage, FToast fToast,
    {bool ignorePointer = false}) {
  Widget toast = Container(
    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(25.0),
      color: Colors.grey[850],
    ),
    child: Text(
      toastMessage,
      style: TextStyle(color: Colors.white, fontSize: 16),
      textAlign: TextAlign.center,
    ),
  );

  fToast.showToast(
    child: toast,
    gravity: ToastGravity.BOTTOM,
    toastDuration: Duration(seconds: 2),
    ignorePointer: ignorePointer,
  );
}

RichText createRichText(
  String text,
  TextStyle style,
  Map<String, TextStyle> stylesMap,
) {
  final stylesList = stylesMap.entries
      .map((entry) => MapEntry(new RegExp(entry.key), entry.value))
      .toList();

  stylesList.asMap().forEach((index, entry) {
    text = text.splitMapJoin(entry.key,
        onMatch: (m) => "%%%%|$index|${m.group(0)}%%%%",
        onNonMatch: (n) => "$n");
  });

  RegExp tokenIdRegEx = new RegExp(r"^\|([0-9]*)\|(.*)");
  final textSpans = text.split("%%%%").map((token) {
    if (token.length > 0 && token[0] == "|") {
      final match = tokenIdRegEx.firstMatch(token);
      return TextSpan(
        text: match!.group(2),
        style: stylesList[int.parse(match.group(1)!)].value,
      );
    } else {
      return TextSpan(
        text: token,
      );
    }
  }).toList();

  return RichText(
    text: TextSpan(
      style: style,
      children: textSpans,
    ),
  );
}
