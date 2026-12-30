import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// 管理者か、未設定の日は正午の自動選曲で決まる「今日の歌詞」。
class DailyLyricEntry {
  const DailyLyricEntry({
    required this.id,
    required this.postId,
    this.backgroundKey,
  });

  /// `YYYY-MM-DD`。同日は再起動してもこの ID で同じ一節を読む。
  final String id;
  final String postId;
  final String? backgroundKey;
}

const dailyLyricDatePattern = r'^\d{4}-\d{2}-\d{2}$';

String dailyLyricIdFor(DateTime local) {
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatDailyLyricDate(String id) {
  if (!RegExp(dailyLyricDatePattern).hasMatch(id)) return id;
  final parts = id.split('-');
  final date = DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
  const weeks = ['月', '火', '水', '木', '金', '土', '日'];
  return '${date.year}年${date.month}月${date.day}日 ${weeks[date.weekday - 1]}';
}

/// 端末の文字列ハッシュは実行ごとに変わり得るため、日付から安定して選ぶ。
int stableDailyLyricHash(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash;
}

class DailyLyricBackground {
  const DailyLyricBackground(this.key, this.assetPath);

  final String key;
  final String assetPath;
}

/// 運営の `backgroundKey` と対応する背景。日付ごとに同じ1枚を選ぶ。
const dailyLyricBackgrounds = <DailyLyricBackground>[
  DailyLyricBackground('rainy_window', 'images/card_rainy_window.png'),
  DailyLyricBackground('train_window', 'images/card_train_sunset.png'),
  DailyLyricBackground('sea', 'images/card_sea.png'),
  DailyLyricBackground('town', 'images/card_machinami.png'),
  DailyLyricBackground('morning', 'images/card_bright.png'),
  DailyLyricBackground('forest', 'images/card_forest.png'),
  DailyLyricBackground('night', 'images/card_night_star.png'),
  DailyLyricBackground('anime_seisyun', 'images/card_anime_seisyun.png'),
  DailyLyricBackground('anime_hanabi', 'images/card_anime_hanabi.png'),
  DailyLyricBackground('anime_shituren', 'images/card_anime_shituren.png'),
  DailyLyricBackground('anime_cyusyouga01', 'images/card_anime_cyusyouga01.png'),
  DailyLyricBackground('anime_cyusyouga02', 'images/card_anime_cyusyouga02.png'),
];

const _legacyDailyLyricBackgrounds = <String, String>{
  'after_rain': 'images/card_sakura_rain.png',
};

String dailyLyricBackgroundKeyFor(String dateId) {
  final index = stableDailyLyricHash(dateId) % dailyLyricBackgrounds.length;
  return dailyLyricBackgrounds[index].key;
}

String dailyLyricBackgroundAsset({String? key, required String dateId}) {
  final resolved = (key != null && key.isNotEmpty) ? key : dailyLyricBackgroundKeyFor(dateId);
  for (final background in dailyLyricBackgrounds) {
    if (background.key == resolved) return background.assetPath;
  }
  final legacy = _legacyDailyLyricBackgrounds[resolved];
  if (legacy != null) return legacy;
  final index = stableDailyLyricHash(dateId) % dailyLyricBackgrounds.length;
  return dailyLyricBackgrounds[index].assetPath;
}

const dailyLyricSerif = TextStyle(
  fontFamily: 'Hiragino Mincho ProN',
  fontFamilyFallback: [
    'Hiragino Mincho Pro',
    'YuMincho',
    'Yu Mincho',
    'Noto Serif CJK JP',
    'serif',
  ],
  height: 1.95,
  fontWeight: FontWeight.w400,
);

/// 未来の公開予約と下書き（enabled != true）は表示しない。
DailyLyricEntry? parseDailyLyricDocument(
  String id,
  Map<String, dynamic>? data, {
  DateTime? now,
}) {
  if (data == null) return null;
  if (!RegExp(dailyLyricDatePattern).hasMatch(id)) return null;
  if (data['enabled'] != true) return null;
  final postId = data['postId'];
  if (postId is! String || postId.trim().isEmpty) return null;

  final clock = now ?? DateTime.now();
  if (id.compareTo(dailyLyricIdFor(clock)) > 0) return null;
  final publishAt = data['publishAt'];
  if (publishAt is Timestamp && publishAt.toDate().isAfter(clock)) {
    return null;
  }

  final background = data['backgroundKey'];
  return DailyLyricEntry(
    id: id,
    postId: postId.trim(),
    backgroundKey: background is String && background.isNotEmpty
        ? background
        : null,
  );
}
