import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const wj = '⁠';

  test('joins Hangul inside words, keeps spaces as break points', () {
    expect(keepAll('조커 돌리기'), ['조', '커 돌', '리', '기'].join(wj));
  });

  test('glues trailing punctuation and digits to Hangul words', () {
    expect(keepAll('2명!'), '2$wj명$wj!');
  });

  test('leaves non-Hangul text and empty strings alone', () {
    expect(keepAll(''), '');
    expect(keepAll('Tiếng Việt'), 'Tiếng Việt');
  });

  test('removing joiners gives back the original text', () {
    const s = '같은 Wi-Fi에 연결돼 있는지 확인해 주세요.\n두 줄';
    expect(keepAll(s).replaceAll(wj, ''), s);
  });

  test('the line breaker keeps a joined word on one line', () {
    final text = keepAll('가가가가가가 나다라마바사아');
    final tp = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 120);
    final second = text.indexOf('나');
    final last = text.indexOf('아');
    expect(tp.getLineBoundary(TextPosition(offset: second)).start, second);
    expect(tp.getLineBoundary(TextPosition(offset: last)).start, second);
    tp.dispose();
  });
}
