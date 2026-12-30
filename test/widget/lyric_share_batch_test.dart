import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/share/lyric_share_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'lyric_card_tutorial_v1_local': true,
    });
  });

  testWidgets('batch share shows the current song title in full', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LyricSharePage(
            items: [
              LyricShareData(
                lyrics: '頭の中の地図をひっくり返したら',
                title: 'かわE',
                artist: 'NICO Touches the Walls',
              ),
              LyricShareData(
                lyrics: '生き急いで搾り取って',
                title: 'レオ',
                artist: '優里',
              ),
              LyricShareData(
                lyrics: '描いた夢は叶わないことの方が多い',
                title: 'この想いを歌に',
                artist: '平井堅',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('かわE'), findsWidgets);
    expect(find.text('保存'), findsOneWidget);
    expect(find.text('シェア'), findsOneWidget);
    expect(find.text('表示中の1枚だけ、背景と文字を変えられます'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('次の歌詞'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('レオ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('batch share text tools fit without overflow', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LyricSharePage(
            items: [
              LyricShareData(
                lyrics: '頭の中の地図をひっくり返したら',
                title: 'かわE',
                artist: 'NICO Touches the Walls',
              ),
              LyricShareData(
                lyrics: '生き急いで搾り取って',
                title: 'レオ',
                artist: '優里',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('文字'));
    await tester.pumpAndSettle();

    expect(find.text('明朝'), findsOneWidget);
    expect(find.text('なし'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
