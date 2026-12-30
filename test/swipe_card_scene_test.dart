import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/common/swipe_card_scene.dart';

void main() {
  group('swipeCardSceneFor', () {
    test('ジャニーズ', () {
      expect(swipeCardSceneFor(['ジャニーズ']), 'images/card_bright.png');
    });

    test('失恋', () {
      expect(swipeCardSceneFor(['失恋ソング']), 'images/card_rainy_window.png');
    });

    test('恋愛', () {
      expect(swipeCardSceneFor(['恋愛ソング']), 'images/card_room.png');
    });

    test('優先順位: ジャニーズは恋愛より先', () {
      expect(swipeCardSceneFor(['恋愛ソング', 'ジャニーズ']), 'images/card_bright.png');
    });

    test('デフォルトは追加したフィルム写真', () {
      expect(swipeCardSceneFor(['その他']), 'images/card_rainy_window.png');
      expect(swipeCardSceneFor([]), 'images/card_rainy_window.png');
    });

    test('投稿IDごとに安定して候補を選ぶ', () {
      final first = swipeCardSceneFor(['失恋ソング'], seed: 'post-a');
      expect(swipeCardSceneFor(['失恋ソング'], seed: 'post-a'), first);
      expect(
        [
          'images/card_rainy_window.png',
          'images/card_sakura_rain.png',
          'images/card_machinami.png',
          'images/card_night_star.png',
          'images/card_river2.png',
          'images/card_anime_cyusyouga01.png',
          'images/card_anime_cyusyouga02.png',
        ],
        contains(first),
      );
    });

    test('抽象画は投稿IDの候補に入る', () {
      final scenes = {
        for (var i = 0; i < 80; i++)
          swipeCardSceneFor(['失恋ソング'], seed: 'post-$i'),
      };
      expect(scenes, contains('images/card_anime_cyusyouga01.png'));
      expect(scenes, contains('images/card_anime_cyusyouga02.png'));
    });
  });
}
