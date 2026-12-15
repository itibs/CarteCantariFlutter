import 'package:ccc_flutter/projection/slide_fit.dart';
import 'package:flutter_test/flutter_test.dart';

({double width, double height}) measure(String line, double size) {
  return (width: line.length * size, height: size);
}

void main() {
  test('uses the largest size that keeps the longest line on the slide', () {
    final fit = fitLyricFont(
      lines: const ['abcd'],
      maxWidth: 100,
      maxHeight: 100,
      minFont: 10,
      maxFont: 80,
      measure: measure,
    );

    expect(fit.wrap, isFalse);
    expect(fit.fontSize, closeTo(25, 0.05));
  });

  test('shrinks so a stack of lines still fits the height', () {
    final fit = fitLyricFont(
      lines: const ['a', 'a', 'a', 'a'],
      maxWidth: 100,
      maxHeight: 100,
      minFont: 10,
      maxFont: 80,
      measure: measure,
    );

    expect(fit.wrap, isFalse);
    expect(fit.fontSize, closeTo(25, 0.05));
  });

  test('wraps when the minimum size still overflows', () {
    final fit = fitLyricFont(
      lines: const ['abcdefghij'],
      maxWidth: 50,
      maxHeight: 40,
      minFont: 10,
      maxFont: 40,
      measure: measure,
    );

    expect(fit.wrap, isTrue);
    expect(fit.fontSize, 10);
  });

  test('stops at the maximum when the slide has room to spare', () {
    final fit = fitLyricFont(
      lines: const ['a'],
      maxWidth: 500,
      maxHeight: 500,
      minFont: 10,
      maxFont: 40,
      measure: measure,
    );

    expect(fit.wrap, isFalse);
    expect(fit.fontSize, 40);
  });

  test('a wrapping block stops at the height limit', () {
    final size = fitWrappedFont(
      maxHeight: 80,
      minFont: 10,
      maxFont: 100,
      heightAt: (font) => font * 2,
    );

    expect(size, closeTo(40, 0.05));
  });
}
