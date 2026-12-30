import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/element/favorite/favorite_model.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/timeline/timeline_lyric_feed_card.dart';

import '../helpers/fake_post.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required bool selecting,
    required bool selected,
    VoidCallback? onToggleSelect,
    VoidCallback? onLongPress,
    VoidCallback? onShare,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favoriteProvider.overrideWith((ref, args) {
            final model = FavoriteModel(args.postId, args.likedCount);
            model.isLiked = false;
            model.likedCount = args.likedCount ?? 0;
            return model;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TimelineLyricFeedCard(
              post: fakePost(),
              menuItems: const [
                PopupMenuItem(value: 'edit', child: Text('編集する')),
              ],
              onMenu: (_) async {},
              selecting: selecting,
              selected: selected,
              onToggleSelect: onToggleSelect,
              onLongPress: onLongPress,
              onShare: onShare,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('long press starts selection without opening detail', (
    tester,
  ) async {
    var longPressed = false;
    await pumpCard(
      tester,
      selecting: false,
      selected: false,
      onLongPress: () => longPressed = true,
    );

    await tester.longPress(find.text('砂漠の街に住んでても'));
    await tester.pump();
    expect(longPressed, isTrue);
    expect(find.text('編集する'), findsNothing);
  });

  testWidgets('selection mode tap toggles instead of sharing', (tester) async {
    var toggled = false;
    var shared = false;
    await pumpCard(
      tester,
      selecting: true,
      selected: false,
      onToggleSelect: () => toggled = true,
      onShare: () => shared = true,
    );

    expect(find.byIcon(Icons.circle_outlined), findsOneWidget);
    expect(find.byIcon(Icons.ios_share_rounded), findsNothing);
    await tester.tap(find.text('砂漠の街に住んでても'));
    await tester.pump();
    expect(toggled, isTrue);
    expect(shared, isFalse);
  });

  testWidgets('selected card shows a filled check', (tester) async {
    await pumpCard(tester, selecting: true, selected: true);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.ios_share_rounded), findsNothing);
  });
}
