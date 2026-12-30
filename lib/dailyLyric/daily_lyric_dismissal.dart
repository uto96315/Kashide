import 'package:shared_preferences/shared_preferences.dart';

/// 起動時の全画面を閉じた日付。その日は自動では再表示しない。
class DailyLyricDismissal {
  static const prefKey = 'daily_lyric_dismissed_date';

  static Future<bool> isDismissed(String dateId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(prefKey) == dateId;
  }

  static Future<void> dismiss(String dateId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefKey, dateId);
  }
}
