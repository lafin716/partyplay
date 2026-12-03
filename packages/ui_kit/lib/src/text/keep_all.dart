/// Korean line breaking like CSS `word-break: keep-all`.
///
/// Flutter's line breaker may split Hangul between any two syllables
/// ("조커 돌리\n기"). Joining the characters of each word with U+2060
/// WORD JOINER (zero width, no glyph) keeps words whole; lines still break at
/// spaces. Words longer than the line still overflow-wrap as one unit, so use
/// this only on prose, not on unbounded tokens such as URLs.
String keepAll(String text) {
  if (text.isEmpty) return text;
  final out = StringBuffer();
  final runes = text.runes.toList();
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    out.writeCharCode(r);
    if (i + 1 < runes.length &&
        (_isHangul(r) || _isHangul(runes[i + 1])) &&
        !_isBreakable(r) &&
        !_isBreakable(runes[i + 1])) {
      out.writeCharCode(_wordJoiner);
    }
  }
  return out.toString();
}

const _wordJoiner = 0x2060;

bool _isHangul(int r) =>
    (r >= 0xAC00 && r <= 0xD7A3) || // syllables
    (r >= 0x1100 && r <= 0x11FF) || // jamo
    (r >= 0x3130 && r <= 0x318F); // compatibility jamo

bool _isBreakable(int r) =>
    r == 0x20 || r == 0x0A || r == 0x09 || r == 0x2F /* / */ || r == 0x2014;
