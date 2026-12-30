import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/timeline/swipe_deck_tutorial_cue.dart';
import 'package:str_gram_beta/timeline/timeline_view_tutorial_cue.dart';

class TimelineControlsTutorial {
  static const _steps = <_TutorialStep>[
    _TutorialStep('上下にスクロール', '上にスワイプして次の歌詞へ。いいねは右のハートから。'),
    _TutorialStep('表示を切り替える', '右上の切替で、スワイプのカードと縦の一覧を行き来できます。'),
    _TutorialStep('メニューを出す', '下の引き出しでタブと投稿ボタンが出ます。次の歌詞へ進むと、また隠れます。'),
  ];

  static const _viewStepIndex = 1;
  static const _menuStepIndex = 2;

  static String _key(String? uid) =>
      'timeline_controls_tutorial_v4_${uid ?? 'local'}';

  static Future<void> showIfNeeded(
    BuildContext context, {
    required String? uid,
    required List<GlobalKey> targets,
    SwipeDeckTutorialCue? swipeCue,
    TimelineViewTutorialCue? viewCue,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_key(uid)) ?? false) return;
    await run(
      context,
      uid: uid,
      targets: targets,
      swipeCue: swipeCue,
      viewCue: viewCue,
      markComplete: true,
    );
  }

  /// マイページなどから再表示（完了済みでも表示する）。
  static Future<bool> run(
    BuildContext context, {
    required String? uid,
    required List<GlobalKey> targets,
    SwipeDeckTutorialCue? swipeCue,
    TimelineViewTutorialCue? viewCue,
    bool markComplete = false,
  }) async {
    if (!context.mounted) return false;
    if (targets.length != _steps.length) return false;

    final rects = <Rect>[];
    for (final target in targets) {
      final renderObject = target.currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return false;
      rects.add(renderObject.localToGlobal(Offset.zero) & renderObject.size);
    }

    final overlay = Overlay.of(context, rootOverlay: true);
    if (!overlay.mounted) return false;
    final overlayRenderObject = overlay.context.findRenderObject();
    if (overlayRenderObject is! RenderBox || !overlayRenderObject.hasSize) {
      return false;
    }
    final overlaySize = MediaQuery.sizeOf(context);
    final overlayOrigin = overlayRenderObject.localToGlobal(Offset.zero);
    final overlayRects = rects
        .map((rect) => rect.shift(-overlayOrigin))
        .toList(growable: false);
    final completed = Completer<void>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: _TutorialOverlay(
          steps: _steps,
          targets: targets,
          targetRects: overlayRects,
          overlaySize: overlaySize,
          swipeCue: swipeCue,
          viewCue: viewCue,
          onFinished: completed.complete,
        ),
      ),
    );
    overlay.insert(entry);
    await completed.future;
    entry.remove();
    entry.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      swipeCue?.reset();
      viewCue?.reset();
    });
    if (markComplete) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(uid), true);
    }
    return true;
  }
}

class _TutorialStep {
  const _TutorialStep(this.title, this.description);

  final String title;
  final String description;
}

class _TutorialOverlay extends StatefulWidget {
  const _TutorialOverlay({
    required this.steps,
    required this.targets,
    required this.targetRects,
    required this.overlaySize,
    required this.swipeCue,
    required this.viewCue,
    required this.onFinished,
  });

  final List<_TutorialStep> steps;
  final List<GlobalKey> targets;
  final List<Rect> targetRects;
  final Size overlaySize;
  final SwipeDeckTutorialCue? swipeCue;
  final TimelineViewTutorialCue? viewCue;
  final VoidCallback onFinished;

  @override
  State<_TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<_TutorialOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _swipeDemo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _viewDemo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  var _step = 0;
  late List<Rect> _targetRects = widget.targetRects;

  @override
  void initState() {
    super.initState();
    _swipeDemo.addListener(_syncSwipeCue);
    _viewDemo.addListener(_syncViewCue);
    _applyStepAnimations();
    WidgetsBinding.instance.addPostFrameCallback((_) => _remeasureTargets());
  }

  void _remeasureTargets() {
    if (!mounted) return;
    final overlayBox = context.findRenderObject();
    if (overlayBox is! RenderBox || !overlayBox.hasSize) return;
    final overlayOrigin = overlayBox.localToGlobal(Offset.zero);
    final next = <Rect>[];
    for (final target in widget.targets) {
      final renderObject = target.currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      next.add(
        (renderObject.localToGlobal(Offset.zero) & renderObject.size).shift(
          -overlayOrigin,
        ),
      );
    }
    setState(() => _targetRects = next);
  }

  @override
  void dispose() {
    _swipeDemo.removeListener(_syncSwipeCue);
    _viewDemo.removeListener(_syncViewCue);
    _swipeDemo.dispose();
    _viewDemo.dispose();
    widget.swipeCue?.reset(notify: false);
    widget.viewCue?.reset(notify: false);
    super.dispose();
  }

  void _applyStepAnimations() {
    _swipeDemo.stop();
    _viewDemo.stop();
    widget.swipeCue?.reset(notify: false);
    widget.viewCue?.reset(notify: false);
    if (_step == 0 && widget.swipeCue != null) {
      _swipeDemo
        ..reset()
        ..repeat();
    } else if (_step == TimelineControlsTutorial._viewStepIndex &&
        widget.viewCue != null) {
      _viewDemo
        ..reset()
        ..repeat();
    } else {
      if (widget.swipeCue != null) {
        _swipeDemo.forward(from: 0);
      }
      if (widget.viewCue != null) {
        _viewDemo.forward(from: 0);
      }
    }
  }

  void _syncSwipeCue() {
    if (widget.swipeCue == null || _step != 0) return;
    widget.swipeCue!.dragDy = _tutorialScrollDragOffset(_swipeDemo.value);
  }

  void _syncViewCue() {
    if (widget.viewCue == null ||
        _step != TimelineControlsTutorial._viewStepIndex) {
      return;
    }
    widget.viewCue!.previewDeck(_tutorialDeckPreview(_viewDemo.value));
  }

  /// カード → 一覧 → カード（1周期の末尾は常にカード）。
  static bool _tutorialDeckPreview(double t) {
    if (t < 0.36) return true;
    if (t < 0.58) return false;
    return true;
  }

  void _endTutorialOnCardMode() {
    widget.viewCue?.previewDeck(true);
    widget.viewCue?.reset();
  }

  Rect _spotlightRect() {
    return _targetRects[_step].inflate(8);
  }

  /// 上方向へ少しスライドして戻るデモ（実カードに反映）。
  static double _tutorialScrollDragOffset(double t) {
    if (t < 0.35) {
      return -Curves.easeOut.transform(t / 0.35) * 60;
    }
    if (t < 0.55) {
      return -60 * (1 - Curves.easeIn.transform((t - 0.35) / 0.2));
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = widget.overlaySize;
    final cardWidth = (screenSize.width - 36).clamp(0.0, 340.0).toDouble();
    return Material(
      color: Colors.transparent,
      child: SizedBox.fromSize(
        size: screenSize,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: AbsorbPointer(
                child: CustomPaint(
                  painter: _SpotlightPainter(_spotlightRect()),
                ),
              ),
            ),
            Align(
              alignment: _step == TimelineControlsTutorial._menuStepIndex
                  ? Alignment.topCenter
                  : Alignment.bottomCenter,
              child: SafeArea(
                top: _step == TimelineControlsTutorial._menuStepIndex,
                bottom: _step != TimelineControlsTutorial._menuStepIndex,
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
                            Text(
                              '${_step + 1} / ${widget.steps.length}',
                              style: const TextStyle(
                                color: mainColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.steps[_step].title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: kashidePrimaryText(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.steps[_step].description,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: kashideSecondaryText(context),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: cardWidth - 40,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  TextButton(
                                    onPressed: () {
                                      _endTutorialOnCardMode();
                                      widget.onFinished();
                                    },
                                    child: const Text('スキップ'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: mainColor,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 48),
                                    ),
                                    onPressed: _next,
                                    child: Text(
                                      _step == widget.steps.length - 1
                                          ? 'はじめる'
                                          : '次へ',
                                    ),
                                  ),
                                ],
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

  void _next() {
    if (_step == widget.steps.length - 1) {
      _endTutorialOnCardMode();
      widget.onFinished();
      return;
    }
    if (_step == 0) {
      widget.swipeCue?.reset();
    }
    if (_step == TimelineControlsTutorial._viewStepIndex) {
      _endTutorialOnCardMode();
    }
    setState(() => _step++);
    _applyStepAnimations();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _remeasureTargets();
      WidgetsBinding.instance.addPostFrameCallback((_) => _remeasureTargets());
    });
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.rect);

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
  bool shouldRepaint(_SpotlightPainter oldDelegate) => rect != oldDelegate.rect;
}
