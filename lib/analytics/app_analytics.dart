import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Analytics のイベント名・パラメータを一元管理する。
class AppAnalytics {
  AppAnalytics({FirebaseAnalytics? analytics})
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  static const postComposeOpen = 'post_compose_open';
  static const postSubmitAttempt = 'post_submit_attempt';
  static const postSubmitSuccess = 'post_submit_success';
  static const postSubmitFailure = 'post_submit_failure';
  static const postSubmitValidationFailed = 'post_submit_validation_failed';
  static const dailyLyricViewed = 'daily_lyric_viewed';
  static const dailyLyricNotificationOpened = 'daily_lyric_notification_opened';
  static const feedOpened = 'feed_opened';
  static const feedLoaded = 'feed_loaded';
  static const lyricViewed = 'lyric_viewed';
  static const feedSwiped = 'feed_swiped';
  static const previewPlayed = 'preview_played';
  static const lyricLiked = 'lyric_liked';
  static const searchSubmitted = 'search_submitted';
  static const playlistSaved = 'playlist_saved';

  /// GA4 の標準イベント（first_open / session_start / user_engagement）も
  /// 収集する。歌詞本文・検索語・投稿IDなどの個人性が高い値は送らない。
  Future<void> enableCollection() =>
      _analytics.setAnalyticsCollectionEnabled(true);

  Future<void> logFeedOpened({required String view}) =>
      _log(feedOpened, {'view': _clip(view)});

  Future<void> logFeedLoaded({required String view, required int postCount}) =>
      _log(feedLoaded, {
        'view': _clip(view),
        'post_count_bucket': _countBucket(postCount),
      });

  Future<void> logLyricViewed({required String view}) =>
      _log(lyricViewed, {'view': _clip(view)});

  Future<void> logFeedSwiped() => _log(feedSwiped, const {});

  Future<void> logPreviewPlayed({required String source}) =>
      _log(previewPlayed, {'source': _clip(source)});

  Future<void> logLyricLiked({required bool added}) =>
      _log(lyricLiked, {'action': added ? 'add' : 'remove'});

  Future<void> logSearchSubmitted({required int queryLength}) =>
      _log(searchSubmitted, {'query_length_bucket': _countBucket(queryLength)});

  Future<void> logPlaylistSaved() => _log(playlistSaved, const {});

  Future<void> logPostComposeOpen({required String source}) async {
    await _log(postComposeOpen, {'source': _clip(source)});
  }

  Future<void> logPostSubmitAttempt({required String source}) async {
    await _log(postSubmitAttempt, {'source': _clip(source)});
  }

  Future<void> logPostSubmitSuccess({required String source}) async {
    await _log(postSubmitSuccess, {'source': _clip(source)});
  }

  Future<void> logPostSubmitFailure({
    required String source,
    String? reason,
  }) async {
    await _log(postSubmitFailure, {
      'source': _clip(source),
      if (reason != null && reason.isNotEmpty)
        'reason': _clip(reason, max: 100),
    });
  }

  Future<void> logPostSubmitValidationFailed({required String source}) async {
    await _log(postSubmitValidationFailed, {'source': _clip(source)});
  }

  /// 今日の歌詞の全画面を表示した。シェア完了や通知開封とは分ける。
  Future<void> logDailyLyricViewed({
    required String dailyLyricId,
    required String source,
  }) async {
    await _log(dailyLyricViewed, {
      'daily_lyric_id': _clip(dailyLyricId),
      'source': _clip(source),
    });
  }

  /// 通知をタップして今日の歌詞を開いた。外部アプリでのシェア完了とは別。
  Future<void> logDailyLyricNotificationOpened({
    required String dailyLyricId,
  }) async {
    await _log(dailyLyricNotificationOpened, {
      'daily_lyric_id': _clip(dailyLyricId),
    });
  }

  Future<void> _log(String name, Map<String, Object> params) async {
    try {
      await _analytics.logEvent(name: name, parameters: params);
    } catch (e, st) {
      debugPrint('Analytics logEvent failed ($name): $e\n$st');
    }
  }

  String _clip(String value, {int max = 40}) {
    if (value.length <= max) return value;
    return value.substring(0, max);
  }

  int _countBucket(int value) {
    if (value <= 0) return 0;
    if (value == 1) return 1;
    if (value <= 5) return 5;
    if (value <= 10) return 10;
    if (value <= 30) return 30;
    return 31;
  }
}
