/// スワイプカード背景画像を、投稿ジャンルに近い候補群から選ぶ。
///
/// 候補は後から追加したフィルム写真を使う。古いジャンル用 JPG は
/// 検索やジャンル一覧の見出し用として残し、カード背景には出さない。
///
/// [seed] には投稿IDを渡す。同じ投稿の再描画では背景を固定しつつ、
/// 新しい投稿ごとには候補が自然に分散する。
const _abstractScenes = [
  'images/card_anime_cyusyouga01.png',
  'images/card_anime_cyusyouga02.png',
];

String swipeCardSceneFor(Iterable<String> genres, {String? seed}) {
  final text = genres.join(' ');
  if (text.contains('ジャニーズ') || text.contains('アイドル')) {
    return _pick(const [
      'images/card_bright.png',
      'images/card_sea.png',
      'images/card_sakura_rain.png',
      'images/card_train_sunset.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('男性目線')) {
    return _pick(const [
      'images/card_countryride.png',
      'images/card_train_sunset.png',
      'images/card_sea.png',
      'images/card_forest.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('女性目線')) {
    return _pick(const [
      'images/card_sakura_rain.png',
      'images/card_room02.png',
      'images/card_rainy_window.png',
      'images/card_sea.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('LGBTQ')) {
    return _pick(const [
      'images/card_sakura_rain.png',
      'images/card_night_star.png',
      'images/card_room02.png',
      'images/card_sea.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('ペット')) {
    return _pick(const [
      'images/card_with_dog.png',
      'images/card_room.png',
      'images/card_forest.png',
      'images/card_bright.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('人生')) {
    return _pick(const [
      'images/card_sea.png',
      'images/card_train_sunset.png',
      'images/card_river.png',
      'images/card_countryride.png',
      'images/card_forest.png',
      'images/card_machinami.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('失恋') || text.contains('切ない') || text.contains('悲し')) {
    return _pick(const [
      'images/card_rainy_window.png',
      'images/card_sakura_rain.png',
      'images/card_machinami.png',
      'images/card_night_star.png',
      'images/card_river2.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('ロック')) {
    return _pick(const [
      'images/card_night_star.png',
      'images/card_machinami.png',
      'images/card_train_sunset.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('R&B') || text.contains('ソウル')) {
    return _pick(const [
      'images/card_night_star.png',
      'images/card_room.png',
      'images/card_room02.png',
      'images/card_abroad.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('懐')) {
    return _pick(const [
      'images/card_countryride.png',
      'images/card_train_sunset.png',
      'images/card_sakura_rain.png',
      'images/card_machinami.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('洋楽')) {
    return _pick(const [
      'images/card_abroad.png',
      'images/card_countryride.png',
      'images/card_train_sunset.png',
      'images/card_sea.png',
      'images/card_night_star.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('恋愛')) {
    return _pick(const [
      'images/card_room.png',
      'images/card_room02.png',
      'images/card_sakura_rain.png',
      'images/card_rainy_window.png',
      'images/card_with_dog.png',
      'images/card_bright.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('青春') || text.contains('元気') || text.contains('勇気')) {
    return _pick(const [
      'images/card_river.png',
      'images/card_sea.png',
      'images/card_sakura_rain.png',
      'images/card_bright.png',
      'images/card_train_sunset.png',
      'images/card_forest.png',
      ..._abstractScenes,
    ], seed);
  }
  if (text.contains('JPOP') || text.contains('J-POP')) {
    return _pick(const [
      'images/card_train_sunset.png',
      'images/card_sea.png',
      'images/card_sakura_rain.png',
      'images/card_bright.png',
      'images/card_river.png',
      ..._abstractScenes,
    ], seed);
  }
  return _pick(const [
    'images/card_rainy_window.png',
    'images/card_train_sunset.png',
    'images/card_sea.png',
    'images/card_machinami.png',
    'images/card_sakura_rain.png',
    'images/card_forest.png',
    'images/card_night_star.png',
    'images/card_bright.png',
    'images/card_room.png',
    'images/card_room02.png',
    'images/card_river.png',
    'images/card_river2.png',
    'images/card_countryride.png',
    'images/card_abroad.png',
    'images/card_with_dog.png',
    ..._abstractScenes,
  ], seed);
}

String _pick(List<String> scenes, String? seed) {
  if (seed == null || seed.isEmpty) return scenes.first;
  var hash = 0;
  for (final codeUnit in seed.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7fffffff;
  }
  return scenes[hash % scenes.length];
}
