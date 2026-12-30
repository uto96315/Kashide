import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';

/// 5スロット（中央は投稿）。選択インジケータの円は4タブのみスライド（中央は白い投稿ボタンが被せる）。
class HomeTabBar extends StatelessWidget {
  const HomeTabBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onPost,
    this.notificationUnreadCount = 0,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onPost;
  final int notificationUnreadCount;

  static const _slotCount = 5;
  static const _postSlot = 2;

  static const _icons = [
    Icons.home_rounded,
    Icons.search_rounded,
    Icons.queue_music_rounded,
    Icons.person_rounded,
  ];

  static const _circleSize = 48.0;
  static const _postSize = 52.0;
  static const _barHeight = 56.0;
  static const _postOverflow = 10.0;

  /// カードの上に重ねたとき、曲が隠れないように空ける高さ。
  static double overlayExtent(BuildContext context) {
    return MediaQuery.paddingOf(context).bottom + _barHeight + _postOverflow;
  }

  /// タブ index (0..3) → 画面上のスロット (0,1,3,4)。2 は投稿用。
  static int _slotForTab(int tabIndex) =>
      tabIndex < 2 ? tabIndex : tabIndex + 1;

  static int? _tabForSlot(int slot) {
    if (slot == _postSlot) return null;
    return slot < _postSlot ? slot : slot - 1;
  }

  @override
  Widget build(BuildContext context) {
    final barBg = kashideTabBarBackground(context);
    final border = Theme.of(context).dividerColor;
    // The compose button rises above the bar. Clip only the blur layer, never
    // the complete navigation widget, otherwise the button gets cut off.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: barBg,
                  border: Border(
                    top: BorderSide(color: border.withValues(alpha: 0.65)),
                  ),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: SizedBox(
            height: _barHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tabW = constraints.maxWidth / _slotCount;
                final slot = _slotForTab(index);
                final left = tabW * slot + (tabW - _circleSize) / 2;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: left,
                      top: (_barHeight - _circleSize) / 2,
                      width: _circleSize,
                      height: _circleSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var slot = 0; slot < _slotCount; slot++)
                          Expanded(
                            child: slot == _postSlot
                                ? _CenterPostButton(onTap: onPost)
                                : _TabHit(
                                    icon: _icons[_tabForSlot(slot)!],
                                    selected: index == _tabForSlot(slot),
                                    showUnreadDot:
                                        _tabForSlot(slot) == 0 &&
                                        notificationUnreadCount > 0,
                                    onTap: () => onChanged(_tabForSlot(slot)!),
                                  ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _CenterPostButton extends StatelessWidget {
  const _CenterPostButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final postFill = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF2C2C34)
        : kashideAvatarAccentFill(context);
    return SizedBox(
      height: HomeTabBar._barHeight,
      child: Align(
        alignment: Alignment.topCenter,
        child: Transform.translate(
          offset: const Offset(0, -HomeTabBar._postOverflow),
          child: Material(
            color: Colors.transparent,
            elevation: 6,
            shadowColor: Colors.black.withValues(alpha: 0.22),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Ink(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: postFill,
                  border: Border.all(
                    color: mainColor.withValues(alpha: 0.72),
                    width: 1.5,
                  ),
                ),
                child: const SizedBox(
                  width: HomeTabBar._postSize,
                  height: HomeTabBar._postSize,
                  child: Icon(Icons.add_rounded, color: mainColor, size: 32),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabHit extends StatelessWidget {
  const _TabHit({
    required this.icon,
    required this.selected,
    required this.onTap,
    this.showUnreadDot = false,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: HomeTabBar._barHeight,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: selected
                      ? mainColor
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                if (showUnreadDot)
                  const Positioned(
                    right: -1,
                    top: 6,
                    child: SizedBox(
                      width: 8,
                      height: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFFF3B30),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
