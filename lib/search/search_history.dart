import 'package:shared_preferences/shared_preferences.dart';

/// 検索タブの最近の検索語。新しい順に最大10件残す。
class SearchHistory {
  static const prefKey = 'search_history';
  static const maxItems = 10;

  static Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return _normalize(prefs.getStringList(prefKey) ?? const []);
  }

  static Future<List<String>> add(String raw) async {
    final query = raw.trim();
    if (query.isEmpty) return load();
    final current = await load();
    final next = [
      query,
      ...current.where((item) => item.toLowerCase() != query.toLowerCase()),
    ].take(maxItems).toList(growable: false);
    await _save(next);
    return next;
  }

  static Future<List<String>> remove(String raw) async {
    final query = raw.trim();
    final current = await load();
    final next = current
        .where((item) => item.toLowerCase() != query.toLowerCase())
        .toList(growable: false);
    await _save(next);
    return next;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefKey);
  }

  static List<String> matching(List<String> history, String raw) {
    final query = raw.trim().toLowerCase();
    if (query.isEmpty) return history;
    return history
        .where((item) => item.toLowerCase().contains(query))
        .toList(growable: false);
  }

  static Future<void> _save(List<String> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(prefKey, items);
  }

  static List<String> _normalize(List<String> items) {
    final seen = <String>{};
    final next = <String>[];
    for (final item in items) {
      final query = item.trim();
      if (query.isEmpty) continue;
      final key = query.toLowerCase();
      if (!seen.add(key)) continue;
      next.add(query);
      if (next.length == maxItems) break;
    }
    return next;
  }
}
