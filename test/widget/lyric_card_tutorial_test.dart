import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/share/lyric_card_tutorial.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('share tutorial explains making a lyric card', (tester) async {
    final target = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              key: target,
              width: 48,
              height: 48,
            ),
          ),
        ),
      ),
    );

    final shown = LyricCardTutorial.showIfNeeded(
      tester.element(find.byType(Scaffold)),
      uid: null,
      target: target,
    );
    await tester.pumpAndSettle();

    expect(find.text('自分だけの歌詞カード'), findsOneWidget);
    expect(
      find.text('シェアから、背景や文字を選んでかっこいい歌詞カードが作れます。保存もシェアもできます。'),
      findsOneWidget,
    );

    await tester.tap(find.text('わかった'));
    await tester.pumpAndSettle();
    expect(await shown, isTrue);
    expect(await LyricCardTutorial.shouldShow(null), isFalse);
  });
}
