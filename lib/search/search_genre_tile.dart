import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/genre_browse_scene.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';

/// 検索タブのジャンルタイル（写真＋下部だけ薄いスクリム）。
class SearchGenreTile extends StatelessWidget {
  const SearchGenreTile({super.key, required this.genre, required this.onTap});

  final String genre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asset = genreBrowseImageFor(genre);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final veil = isDark ? Colors.black : Colors.white;
    return Material(
      color: isDark ? const Color(0xFF2A2A32) : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1.65,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: isDark ? 0.78 : 0.92,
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
                      veil.withValues(alpha: isDark ? 0.5 : 0.06),
                    ],
                    stops: const [0, 0.5, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    genre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : kashidePrimaryText(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
