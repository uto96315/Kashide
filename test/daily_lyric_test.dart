import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_dismissal.dart';

void main() {
  final now = DateTime(2026, 12, 4, 21, 30);

  test('日付IDはローカル日付で固定される', () {
    expect(dailyLyricIdFor(now), '2026-12-04');
    expect(dailyLyricIdFor(DateTime(2026, 1, 2)), '2026-01-02');
  });

  test('同じ日付の背景は実行をまたいでも同じ', () {
    final first = dailyLyricBackgroundAsset(dateId: '2026-12-04');
    final second = dailyLyricBackgroundAsset(dateId: '2026-12-04');
    expect(first, second);
    expect(first, startsWith('images/'));
  });

  test('運営指定の背景キーを優先する', () {
    expect(
      dailyLyricBackgroundAsset(key: 'sea', dateId: '2026-12-04'),
      'images/card_sea.png',
    );
    expect(
      dailyLyricBackgroundAsset(key: 'anime_cyusyouga02', dateId: '2026-12-04'),
      'images/card_anime_cyusyouga02.png',
    );
    expect(
      dailyLyricBackgroundAsset(key: 'unknown', dateId: '2026-12-04'),
      dailyLyricBackgroundAsset(dateId: '2026-12-04'),
    );
  });

  test('追加した背景も日付の候補に入る', () {
    final assets = {
      for (var day = 1; day <= 60; day++)
        dailyLyricBackgroundAsset(
          dateId: '2026-12-${day.toString().padLeft(2, '0')}',
        ),
    };
    expect(assets, contains('images/card_anime_seisyun.png'));
    expect(assets, contains('images/card_anime_hanabi.png'));
    expect(assets, contains('images/card_anime_shituren.png'));
    expect(assets, contains('images/card_anime_cyusyouga01.png'));
    expect(assets, contains('images/card_anime_cyusyouga02.png'));
  });

  test('有効な当日ドキュメントだけを読む', () {
    final entry = parseDailyLyricDocument('2026-12-04', {
      'postId': 'post-1',
      'enabled': true,
      'backgroundKey': 'forest',
    }, now: now);

    expect(entry?.postId, 'post-1');
    expect(entry?.backgroundKey, 'forest');
  });

  test('閉じた日付は再表示せず、別の日は表示できる', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await DailyLyricDismissal.isDismissed('2026-12-04'), isFalse);

    await DailyLyricDismissal.dismiss('2026-12-04');
    expect(await DailyLyricDismissal.isDismissed('2026-12-04'), isTrue);
    expect(await DailyLyricDismissal.isDismissed('2026-12-05'), isFalse);
  });

  test('下書き・未来日・予約公開は表示しない', () {
    expect(
      parseDailyLyricDocument('2026-12-04', {
        'postId': 'post-1',
        'enabled': false,
      }, now: now),
      isNull,
    );
    expect(
      parseDailyLyricDocument('2026-12-05', {
        'postId': 'post-1',
        'enabled': true,
      }, now: now),
      isNull,
    );
    expect(
      parseDailyLyricDocument('2026-12-04', {
        'postId': 'post-1',
        'enabled': true,
        'publishAt': Timestamp.fromDate(DateTime(2026, 12, 4, 22)),
      }, now: now),
      isNull,
    );
    expect(
      parseDailyLyricDocument('not-a-date', {
        'postId': 'post-1',
        'enabled': true,
      }, now: now),
      isNull,
    );
  });
}
