import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/post_lyrics_text.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/postDetail/post_detail_page.dart';
import 'package:str_gram_beta/providers.dart';

/// 一覧タイムライン用の、歌詞を主役にしたコンパクトなカード。
class TimelineLyricFeedCard extends ConsumerWidget {
  const TimelineLyricFeedCard({
    super.key,
    required this.post,
    required this.menuItems,
    required this.onMenu,
    this.onPlaylist,
    this.onShare,
    this.onPlay,
    this.onFilterSong,
    this.onFilterArtist,
    this.isPlaying = false,
  });

  static const _addToPlaylistValue = '__add_to_playlist__';

  final Post post;
  final List<PopupMenuEntry<String>> menuItems;
  final Future<void> Function(String value) onMenu;
  final VoidCallback? onPlaylist;
  final VoidCallback? onShare;
  final Future<void> Function(Post post)? onPlay;
  final VoidCallback? onFilterSong;
  final VoidCallback? onFilterArtist;
  final bool isPlaying;

  void _openDetail(BuildContext context) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post.id, false)),
    );
  }

  void _openComments(BuildContext context) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post.id, true)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const foreground = Color(0xFF27262B);
    const muted = Color(0xFF6B6870);
    final genreLabel = post.genres
        .whereType<String>()
        .where((genre) => genre.trim().isNotEmpty)
        .take(2)
        .map((genre) => '#${genre.trim()}')
        .join('  ·  ');

    return Padding(
      padding: EdgeInsets.zero,
      child: Material(
        color: const Color(0xFFF8F3EC),
        child: Ink.image(
          image: const AssetImage('images/card_other.jpg'),
          fit: BoxFit.cover,
          child: InkWell(
            onTap: () {
              ref.read(appAnalyticsProvider).logLyricViewed(view: 'list');
              _openDetail(context);
            },
            child: Ink(
              decoration: const BoxDecoration(color: Color(0xFFF8F3EC)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 0),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.graphic_eq_rounded,
                            color: Color(0xFFE58BA7),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: GestureDetector(
                                    onTap: onFilterSong,
                                    behavior: HitTestBehavior.opaque,
                                    child: Text(
                                      post.singName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: foreground,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const Text(
                                  ' – ',
                                  style: TextStyle(color: muted, fontSize: 13),
                                ),
                                Flexible(
                                  child: GestureDetector(
                                    onTap: onFilterArtist,
                                    behavior: HitTestBehavior.opaque,
                                    child: Text(
                                      post.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              color: muted,
                              size: 20,
                            ),
                            onSelected: (value) async {
                              if (value == _addToPlaylistValue) {
                                onPlaylist?.call();
                              } else {
                                await onMenu(value);
                              }
                            },
                            itemBuilder: (_) => [
                              if (onPlaylist != null)
                                const PopupMenuItem(
                                  value: _addToPlaylistValue,
                                  child: Text('プレイリストに追加'),
                                ),
                              ...menuItems,
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      PostLyricsText.fromPost(
                        post,
                        textAlign: TextAlign.left,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontFamilyFallback: [
                            'Noto Serif JP',
                            'Hiragino Mincho ProN',
                            'Yu Mincho',
                          ],
                          fontSize: 20,
                          height: 1.62,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              genreLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFB56D86),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          _TimelineAction(
                            icon: Icons.playlist_add_rounded,
                            onTap: onPlaylist ?? () {},
                          ),
                          _TimelineAction(
                            icon: Icons.ios_share_rounded,
                            onTap: onShare ?? () {},
                          ),
                          _TimelineAction(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: post.commentCount > 0
                                ? '${post.commentCount}'
                                : null,
                            onTap: () => _openComments(context),
                          ),
                          _TimelineFavorite(
                            postId: post.id,
                            likedCount: post.likedCount,
                          ),
                          _TimelinePlayButton(
                            isPlaying: isPlaying,
                            onTap: onPlay == null ? null : () => onPlay!(post),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelinePlayButton extends StatelessWidget {
  const _TimelinePlayButton({required this.isPlaying, this.onTap});

  final VoidCallback? onTap;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 42,
          height: 44,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: const Color(0xFF27262B),
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineAction extends StatelessWidget {
  const _TimelineAction({required this.icon, required this.onTap, this.label});

  final IconData icon;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF27262B);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 42,
          height: 44,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Icon(icon, color: ink, size: 20),
              const SizedBox(height: 2),
              Text(
                label ?? ' ',
                maxLines: 1,
                style: const TextStyle(color: ink, fontSize: 11, height: 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineFavorite extends ConsumerWidget {
  const _TimelineFavorite({required this.postId, required this.likedCount});

  final String postId;
  final int likedCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(favoriteProvider(FavoriteArgs(postId, likedCount)));
    final liked = model.isLiked;
    return _TimelineAction(
      icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      label: (model.likedCount ?? 0) > 0 ? '${model.likedCount}' : null,
      onTap: () async {
        final adding = !liked;
        await model.doLike(postId, likedCount);
        await model.checkLiked();
        if (model.isLiked == adding) {
          await ref.read(appAnalyticsProvider).logLyricLiked(added: adding);
        }
      },
    );
  }
}
