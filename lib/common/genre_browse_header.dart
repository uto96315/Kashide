import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/genre_browse_scene.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';

/// ジャンル絞り込み結果のヘッダ（検索 Browse と同系統の写真タイル）。
class GenreBrowseHeader extends StatelessWidget {
  const GenreBrowseHeader({
    super.key,
    required this.genre,
    required this.postCount,
  });

  final String genre;
  final int postCount;

  @override
  Widget build(BuildContext context) {
    final asset = genreBrowseImageFor(genre);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = kashidePrimaryText(context);
    final secondary = kashideSecondaryText(context);
    final veil = isDark ? Colors.black : Colors.white;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 2.35,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: isDark ? 0.75 : 0.92,
                    child: Image.asset(asset, fit: BoxFit.cover),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          veil.withValues(alpha: isDark ? 0.35 : 0.38),
                          veil.withValues(alpha: isDark ? 0.2 : 0.14),
                          veil.withValues(alpha: isDark ? 0.55 : 0.06),
                        ],
                        stops: const [0, 0.5, 1],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Spacer(),
                        Text(
                          genre,
                          style: TextStyle(
                            fontSize: 20,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$postCount件の投稿',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white70 : secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 歌手名・曲名など写真なしの結果ヘッダ。
class QueryResultHeader extends StatelessWidget {
  const QueryResultHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: kashidePrimaryText(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: kashideSecondaryText(context)),
          ),
        ],
      ),
    );
  }
}
