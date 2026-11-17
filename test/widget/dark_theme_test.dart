import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/primary_button.dart';

void main() {
  test('dark theme uses dark system surfaces and light foregrounds', () {
    final theme = kashideDarkTheme();

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF1C1C1F));
    expect(theme.appBarTheme.systemOverlayStyle, SystemUiOverlayStyle.light);
    expect(theme.colorScheme.onSurface, const Color(0xFFEAEAEF));
  });

  testWidgets('disabled primary button uses a dark surface in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: kashideDarkTheme(),
        home: const Scaffold(
          body: PrimaryButton(label: '投稿する', onPressed: null),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find.descendant(of: find.byType(PrimaryButton), matching: find.byType(Material)),
    );
    expect(material.color, const Color(0xFF3A3A42));
    expect(tester.widget<Text>(find.text('投稿する')).style!.color, const Color(0xFFAEAEB2));
  });
}
