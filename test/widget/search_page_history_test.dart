import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/search/search_model.dart';
import 'package:str_gram_beta/search/search_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('search history appears after the field is focused', (
    tester,
  ) async {
    final model = SearchModel()..searchHistory = ['優里', 'レオ'];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [searchProvider.overrideWith((ref) => model)],
        child: const MaterialApp(home: SearchPage()),
      ),
    );
    await tester.pump();

    expect(find.text('ジャンルから探す'), findsOneWidget);
    expect(find.text('最近の検索'), findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.pump();

    expect(find.text('最近の検索'), findsOneWidget);
    expect(find.text('優里'), findsOneWidget);
    expect(find.text('レオ'), findsOneWidget);
    expect(find.text('ジャンルから探す'), findsNothing);
  });
}
