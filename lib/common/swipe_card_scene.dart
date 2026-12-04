/// スワイプカード背景画像を、投稿ジャンルに近い候補群から選ぶ。
///
/// [seed] には投稿IDを渡す。同じ投稿の再描画では背景を固定しつつ、
/// 新しい投稿ごとには候補が自然に分散する。
String swipeCardSceneFor(Iterable<String> genres, {String? seed}) {
  final text = genres.join(' ');
  if (text.contains('ジャニーズ') || text.contains('アイドル')) {
    return _pick(const ['images/card_johnnys.jpg', 'images/card_youth.jpg'], seed);
  }
  if (text.contains('男性目線')) {
    return _pick(const ['images/card_male.jpg', 'images/card_countryride.png'], seed);
  }
  if (text.contains('女性目線')) {
    return _pick(const ['images/card_female.jpg', 'images/card_love.jpg'], seed);
  }
  if (text.contains('LGBTQ')) {
    return _pick(const ['images/card_lgbtq.jpg', 'images/card_love.jpg'], seed);
  }
  if (text.contains('ペット')) {
    return _pick(const ['images/card_pet.jpg', 'images/card_room.png'], seed);
  }
  if (text.contains('人生')) {
    return _pick(
      const [
        'images/card_life.jpg',
        'images/card_river.png',
        'images/card_train_sunset.png',
        'images/card_sea.png',
      ],
      seed,
    );
  }
  if (text.contains('失恋') || text.contains('切ない') || text.contains('悲し')) {
    return _pick(
      const [
        'images/card_sad.jpg',
        'images/card_rainy_window.png',
        'images/card_sakura_rain.png',
        'images/card_machinami.png',
        'images/card_river2.png',
      ],
      seed,
    );
  }
  if (text.contains('ロック')) {
    return _pick(const ['images/card_rock.jpg', 'images/card_retro.jpg'], seed);
  }
  if (text.contains('R&B') || text.contains('ソウル')) {
    return _pick(const ['images/card_rnb.jpg', 'images/card_room.png'], seed);
  }
  if (text.contains('懐')) {
    return _pick(
      const [
        'images/card_retro.jpg',
        'images/card_countryride.png',
        'images/card_train_sunset.png',
        'images/card_sakura_rain.png',
      ],
      seed,
    );
  }
  if (text.contains('洋楽')) {
    return _pick(
      const [
        'images/card_western.jpg',
        'images/card_countryride.png',
        'images/card_train_sunset.png',
        'images/card_sea.png',
      ],
      seed,
    );
  }
  if (text.contains('恋愛')) {
    return _pick(
      const [
        'images/card_love.jpg',
        'images/card_female.jpg',
        'images/card_rainy_window.png',
        'images/card_sakura_rain.png',
        'images/card_room02.png',
      ],
      seed,
    );
  }
  if (text.contains('青春') || text.contains('元気') || text.contains('勇気')) {
    return _pick(
      const [
        'images/card_youth.jpg',
        'images/card_river.png',
        'images/card_sakura_rain.png',
        'images/card_sea.png',
      ],
      seed,
    );
  }
  if (text.contains('JPOP') || text.contains('J-POP')) {
    return _pick(
      const [
        'images/card_jpop.jpg',
        'images/card_youth.jpg',
        'images/card_train_sunset.png',
      ],
      seed,
    );
  }
  return _pick(
    const [
      'images/card_other.jpg',
      'images/card_rainy_window.png',
      'images/card_train_sunset.png',
      'images/card_sakura_rain.png',
      'images/card_machinami.png',
      'images/card_room02.png',
      'images/card_sea.png',
      'images/card_river.png',
      'images/card_room.png',
    ],
    seed,
  );
}

String _pick(List<String> scenes, String? seed) {
  if (seed == null || seed.isEmpty) return scenes.first;
  var hash = 0;
  for (final codeUnit in seed.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7fffffff;
  }
  return scenes[hash % scenes.length];
}
