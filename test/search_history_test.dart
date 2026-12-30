import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/search/search_history.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('keeps newest unique queries and caps the list', () async {
    for (var i = 0; i < 12; i++) {
      await SearchHistory.add('query-$i');
    }
    await SearchHistory.add('query-3');

    final history = await SearchHistory.load();
    expect(history.first, 'query-3');
    expect(history, hasLength(10));
    expect(history.where((item) => item == 'query-3'), hasLength(1));
    expect(history.contains('query-0'), isFalse);
  });

  test('matching filters by the current field text', () {
    expect(
      SearchHistory.matching(['優里', 'レオ', 'YOASOBI'], 'yoa'),
      ['YOASOBI'],
    );
    expect(SearchHistory.matching(['優里', 'レオ'], ''), ['優里', 'レオ']);
  });
}
