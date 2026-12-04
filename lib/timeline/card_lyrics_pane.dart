import 'package:flutter/material.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';

/// スワイプカードの歌詞。投稿された改行を保ったまま、長さに応じて
/// 文字サイズと配置を調整する。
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

  String _lyrics() {
    final blocks = lyricBlocksForDisplay(
      post,
    ).map((block) => block.trim()).where((block) => block.isNotEmpty).toList();
    if (blocks.isNotEmpty) return blocks.join('\n\n');
    return post.text.trim();
  }

  double _fontSize(String text) {
    final lines = text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .length;
    final length = text.characters.length;
    if (lines <= 2 && length <= 44) return 26;
    if (lines <= 5 && length <= 120) return 22;
    if (lines <= 7 && length <= 180) return 20;
    return 18;
  }

  @override
  Widget build(BuildContext context) {
    final lyrics = _lyrics();
    if (lyrics.isEmpty) return const SizedBox.shrink();

    final fontSize = _fontSize(lyrics);
    final style = TextStyle(
      fontFamily: 'serif',
      fontFamilyFallback: const [
        'Noto Serif JP',
        'Hiragino Mincho ProN',
        'Yu Mincho',
      ],
      fontSize: fontSize,
      height: 1.78,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.7,
      color: const Color(0xFFFFFCF8),
    );
    final painter = TextPainter(
      text: TextSpan(text: lyrics, style: style),
      textDirection: TextDirection.ltr,
      maxLines: null,
    )..layout(maxWidth: maxWidth);
    final needsScroll = painter.height > maxHeight;

    final text = Text(lyrics, style: style, textAlign: TextAlign.left);
    return SingleChildScrollView(
      physics: needsScroll
          ? const BouncingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: needsScroll ? 0 : maxHeight),
        child: Align(
          alignment: needsScroll ? Alignment.topLeft : Alignment.centerLeft,
          child: text,
        ),
      ),
    );
  }
}
