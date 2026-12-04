import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/common/swipe_card_scene.dart';

void main() {
  group('swipeCardSceneFor', () {
    test('ジャニーズ', () {
      expect(swipeCardSceneFor(['ジャニーズ']), 'images/card_johnnys.jpg');
    });

    test('失恋', () {
      expect(swipeCardSceneFor(['失恋ソング']), 'images/card_sad.jpg');
    });

    test('恋愛', () {
      expect(swipeCardSceneFor(['恋愛ソング']), 'images/card_love.jpg');
    });

    test('優先順位: ジャニーズは恋愛より先', () {
      expect(swipeCardSceneFor(['恋愛ソング', 'ジャニーズ']), 'images/card_johnnys.jpg');
    });

    test('デフォルト', () {
      expect(swipeCardSceneFor(['その他']), 'images/card_other.jpg');
      expect(swipeCardSceneFor([]), 'images/card_other.jpg');
    });

    test('投稿IDごとに安定して候補を選ぶ', () {
      final first = swipeCardSceneFor(['失恋ソング'], seed: 'post-a');
      expect(swipeCardSceneFor(['失恋ソング'], seed: 'post-a'), first);
      expect(
        [
          'images/card_sad.jpg',
          'images/card_rainy_window.png',
          'images/card_sakura_rain.png',
          'images/card_machinami.png',
          'images/card_river2.png',
        ],
        contains(first),
      );
    });
  });
}
