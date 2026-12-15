/// Largest font size that still fits a slide.
///
/// OpenLP's web display and ProPresenter's auto-fit do the same search:
/// try a size, measure, and keep the biggest one that does not overflow.
double largestFittingFont({
  required bool Function(double fontSize) fits,
  required double minFont,
  required double maxFont,
}) {
  var low = minFont;
  var high = maxFont < minFont ? minFont : maxFont;
  if (fits(high)) return high;
  if (!fits(low)) return low;

  var best = low;
  for (var i = 0; i < 18; i++) {
    final mid = (low + high) / 2;
    if (fits(mid)) {
      best = mid;
      low = mid;
    } else {
      high = mid;
    }
  }
  return best;
}

class LyricFit {
  final double fontSize;

  /// A line still overflows at [minFont]. The slide should wrap instead of
  /// staying one line per lyric row.
  final bool wrap;

  const LyricFit({required this.fontSize, required this.wrap});
}

typedef LineMeasure = ({double width, double height}) Function(
  String line,
  double fontSize,
);

/// Picks a font for lyric lines. Each row stays on one visual line until
/// [minFont] can no longer do that, which is when projection software wraps.
LyricFit fitLyricFont({
  required List<String> lines,
  required double maxWidth,
  required double maxHeight,
  required LineMeasure measure,
  double minFont = 28,
  double maxFont = 150,
}) {
  if (lines.isEmpty || maxWidth <= 0 || maxHeight <= 0) {
    return LyricFit(fontSize: minFont, wrap: false);
  }

  bool fits(double size) {
    var height = 0.0;
    for (final line in lines) {
      final sample = line.trim().isEmpty ? ' ' : line;
      final measured = measure(sample, size);
      if (measured.width > maxWidth) return false;
      height += measured.height;
    }
    return height <= maxHeight;
  }

  if (!fits(minFont)) {
    return LyricFit(fontSize: minFont, wrap: true);
  }
  return LyricFit(
    fontSize: largestFittingFont(
      fits: fits,
      minFont: minFont,
      maxFont: maxFont,
    ),
    wrap: false,
  );
}

/// Font size for a block that is allowed to wrap (the title slide).
double fitWrappedFont({
  required double maxHeight,
  required double Function(double fontSize) heightAt,
  required double minFont,
  required double maxFont,
}) {
  if (maxHeight <= 0) return minFont;
  return largestFittingFont(
    fits: (size) => heightAt(size) <= maxHeight,
    minFont: minFont,
    maxFont: maxFont,
  );
}
