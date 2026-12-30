import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';

/// シェアボタンが初めて見えたとき、歌詞カードを作れることを伝える。
class LyricCardTutorial {
  static String _key(String? uid) =>
      'lyric_card_tutorial_v1_${uid ?? 'local'}';

  static Future<bool> shouldShow(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_key(uid)) ?? false);
  }

  static Future<void> markComplete(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(uid), true);
  }

  static Future<bool> showIfNeeded(
    BuildContext context, {
    required String? uid,
    required GlobalKey target,
  }) async {
    if (!await shouldShow(uid)) return false;
    if (!context.mounted) return false;
    final shown = await show(context, target: target);
    if (shown) await markComplete(uid);
    return shown;
  }

  static Future<bool> show(
    BuildContext context, {
    required GlobalKey target,
  }) async {
    final renderObject = target.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return false;

    final overlay = Overlay.of(context, rootOverlay: true);
    if (!overlay.mounted) return false;
    final overlayRenderObject = overlay.context.findRenderObject();
    if (overlayRenderObject is! RenderBox || !overlayRenderObject.hasSize) {
      return false;
    }

    final overlayOrigin = overlayRenderObject.localToGlobal(Offset.zero);
    final targetRect =
        (renderObject.localToGlobal(Offset.zero) & renderObject.size).shift(
          -overlayOrigin,
        );
    final overlaySize = MediaQuery.sizeOf(context);
    final completed = Completer<void>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: _LyricCardTutorialOverlay(
          targetRect: targetRect,
          overlaySize: overlaySize,
          onFinished: completed.complete,
        ),
      ),
    );
    overlay.insert(entry);
    await completed.future;
    entry.remove();
    entry.dispose();
    return true;
  }
}

class _LyricCardTutorialOverlay extends StatelessWidget {
  const _LyricCardTutorialOverlay({
    required this.targetRect,
    required this.overlaySize,
    required this.onFinished,
  });

  final Rect targetRect;
  final Size overlaySize;
  final VoidCallback onFinished;

  @override
  Widget build(BuildContext context) {
    final cardWidth = (overlaySize.width - 36).clamp(0.0, 340.0).toDouble();
    final hole = targetRect.inflate(10);
    return Material(
      color: Colors.transparent,
      child: SizedBox.fromSize(
        size: overlaySize,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: AbsorbPointer(
                child: CustomPaint(painter: _ShareSpotlightPainter(hole)),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: SizedBox(
                    width: cardWidth,
                    child: Material(
                      color: kashidePostCardBackground(context),
                      elevation: 12,
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '歌詞カード',
                              style: TextStyle(
                                color: mainColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '自分だけの歌詞カード',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: kashidePrimaryText(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'シェアから、背景や文字を選んでかっこいい歌詞カードが作れます。保存もシェアもできます。',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: kashideSecondaryText(context),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: mainColor,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 48),
                                ),
                                onPressed: onFinished,
                                child: const Text('わかった'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareSpotlightPainter extends CustomPainter {
  const _ShareSpotlightPainter(this.rect);

  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final fullScreen = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)));
    final dimmedArea = Path.combine(PathOperation.difference, fullScreen, hole);
    canvas.drawPath(
      dimmedArea,
      Paint()..color = Colors.black.withValues(alpha: 0.72),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(18)),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ShareSpotlightPainter oldDelegate) =>
      rect != oldDelegate.rect;
}
