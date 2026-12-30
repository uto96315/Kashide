import 'package:flutter/foundation.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_repository.dart';
import 'package:str_gram_beta/domain/post_domain.dart';

class DailyLyricController extends ChangeNotifier {
  DailyLyricController(
    this._repository, {
    this.fixedDateId,
    this.resolveToday = false,
  });

  final DailyLyricRepository _repository;
  final String? fixedDateId;
  final bool resolveToday;

  var loading = true;
  String? dateId;
  DailyLyricEntry? entry;
  Post? post;
  String? error;

  Future<void> load() async {
    final id = resolveToday
        ? dailyLyricIdFor(DateTime.now())
        : (fixedDateId ?? dailyLyricIdFor(DateTime.now()));
    loading = true;
    error = null;
    dateId = id;
    notifyListeners();
    try {
      final found = await _repository.fetchById(id);
      entry = found;
      post = found == null ? null : await _repository.fetchPost(found.postId);
      if (found != null && post == null) {
        error = '歌詞を読み込めませんでした';
      }
    } catch (e, st) {
      debugPrint('daily lyric load failed: $e\n$st');
      entry = null;
      post = null;
      error = '今日の歌詞を読み込めませんでした';
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
