import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';
import 'package:str_gram_beta/timeline/card_lyrics_pane.dart';
import 'package:str_gram_beta/timeline/card_scrim.dart';

void main() {
  test('combineLyricSegments joins with blank line', () {
    expect(combineLyricSegments(['A', 'B']), 'A\n\nB');
  });

  test('lyricFieldsForFirestore stores segments when multiple', () {
    final fields = lyricFieldsForFirestore(segments: ['x', 'y']);
    expect(fields['text'], 'x\n\ny');
    expect(fields['textSegments'], ['x', 'y']);
  });

  test('bright photos get a darker scrim than night photos', () {
    expect(cardScrimAlpha(0.15), 0);
    expect(cardScrimAlpha(0.85), closeTo(0.62, 0.001));
    expect(cardScrimAlpha(0.45), greaterThan(0.35));
    expect(cardScrimAlpha(0.45), lessThan(0.58));
  });

  test('sampled card photos follow their brightness', () async {
    final night = await CardImageLuminance.ofAsset('images/card_night_star.png');
    final bright = await CardImageLuminance.ofAsset('images/card_bright.png');
    expect(cardScrimAlpha(night), lessThan(cardScrimAlpha(bright)));
  });

  test('card lyrics keep spaces inside a line', () {
    expect(
      cardLyricPhraseLines('仕事も 恋も 勉強も\n一つも手抜きはできないな'),
      '仕事も 恋も 勉強も\n一つも手抜きはできないな',
    );
  });

  test('lyricSegmentsFromFirestore reads array', () {
    expect(
      lyricSegmentsFromFirestore({'textSegments': ['a', 'b']}),
      ['a', 'b'],
    );
  });
}
