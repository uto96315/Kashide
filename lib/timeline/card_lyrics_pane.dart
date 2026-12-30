import 'package:flutter/material.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';

/// 投稿の改行だけを残す。スペースでは改行しない。
String cardLyricPhraseLines(String raw) {
  final lines = <String>[];
  for (final rawLine in raw.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      if (lines.isNotEmpty && lines.last.isNotEmpty) lines.add('');
      continue;
    }
    lines.add(line);
  }
  return lines.join('\n');
}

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
    final raw = blocks.isNotEmpty ? blocks.join('\n\n') : post.text.trim();
    return cardLyricPhraseLines(raw);
  }

  double _fontSize(String text, double maxWidth) {
    final lines = text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final length = text.characters.length;
    var size = 22.0;
    if (lines.length <= 2 && length <= 44) {
      size = 24;
    } else if (lines.length > 7 || length > 180) {
      size = 18;
    }
    const minSize = 16.0;
    while (size > minSize && !_linesFit(lines, size, maxWidth)) {
      size -= 0.5;
    }
    return size;
  }

  bool _linesFit(List<String> lines, double fontSize, double maxWidth) {
    if (maxWidth <= 0) return true;
    final style = _textStyle(fontSize);
    for (final line in lines) {
      final painter = TextPainter(
        text: TextSpan(text: line, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (painter.width > maxWidth) return false;
    }
    return true;
  }

  TextStyle _textStyle(double fontSize) {
    return TextStyle(
      fontFamily: 'serif',
      fontFamilyFallback: const [
        'Noto Serif JP',
        'Hiragino Mincho ProN',
        'Yu Mincho',
      ],
      fontSize: fontSize,
      height: 1.7,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: const Color(0xFFFFFFFF),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lyrics = _lyrics();
    if (lyrics.isEmpty) return const SizedBox.shrink();

    final fontSize = _fontSize(lyrics, maxWidth);
    final style = _textStyle(fontSize);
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
