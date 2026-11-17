import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/lyric_line_break_tuning.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';

/// カード全面の歌詞（投稿された箇所のみ）。
class CardLyricsPane extends StatelessWidget {
  const CardLyricsPane({
    super.key,
    required this.post,
    required this.maxWidth,
    required this.maxHeight,
  });

  final Post post;
  final double maxWidth;
  final double maxHeight;

  List<String> _postedSnippets() {
    final fromSeg = lyricBlocksForDisplay(post);
    if (fromSeg.length > 1) return fromSeg;
    final raw =
        fromSeg.isEmpty ? post.text.trim() : fromSeg.first.trim();
    if (raw.isEmpty) return const [];
    if (raw.contains('\n\n')) {
      return raw
          .split(RegExp(r'\n\n+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [raw];
  }

  String _displayText(String block) {
    return LyricLineBreakTuning.mergeShortContinuationLines(block);
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _postedSnippets();
    if (blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: maxHeight,
      child: ListView(
        // カード全体の上下スワイプは投稿切替に使う。ここで縦ドラッグを
        // 取得すると親の SwipeDeck が次の投稿へ進めなくなるため、歌詞は
        // 表示専用にする。
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(2, 4, 4, 20),
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            _LyricBlockTile(
              text: _displayText(blocks[i]),
              maxWidth: maxWidth,
              focused: true,
              isPosted: true,
              dimmed: false,
            ),
          ],
        ],
      ),
    );
  }
}

class _LyricBlockTile extends StatelessWidget {
  const _LyricBlockTile({
    required this.text,
    required this.maxWidth,
    required this.focused,
    required this.isPosted,
    required this.dimmed,
    this.onTap,
  });

  final String text;
  final double maxWidth;
  final bool focused;
  final bool isPosted;
  final bool dimmed;
  final VoidCallback? onTap;

  static const _ink = [
    Shadow(offset: Offset(-0.6, 0), color: Color(0xCC000000)),
    Shadow(offset: Offset(0.6, 0), color: Color(0xCC000000)),
    Shadow(offset: Offset(0, 0.8), color: Color(0xCC000000)),
    Shadow(blurRadius: 7, color: Color(0x99000000)),
  ];

  double _alpha() {
    if (focused) return 1;
    if (isPosted) return 0.96;
    if (dimmed) return 0.9;
    return 0.94;
  }

  @override
  Widget build(BuildContext context) {
    final body = LyricLineBreakTuning.prepareCardDisplay(
      rawText: text,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: focused ? 25 : 21,
        height: 1.72,
        fontWeight: focused ? FontWeight.w400 : FontWeight.w300,
        color: Colors.white.withValues(alpha: _alpha()),
        shadows: _ink,
        letterSpacing: 0.8,
      ),
      maxWidth: maxWidth,
      textAlign: TextAlign.left,
    );

    Widget child = Text(
      body.text,
      style: body.style,
      textAlign: TextAlign.left,
    );

    if (onTap != null) {
      child = GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
    }

    return child;
  }
}
