import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/playlist_picker_sheet.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_dismissal.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_history_page.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_model.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/share/lyric_share_page.dart';

class DailyLyricPage extends ConsumerStatefulWidget {
  const DailyLyricPage({
    required this.dateId,
    required this.analyticsSource,
    this.dismissOnClose = false,
    this.initialBackgroundKey,
    super.key,
  });

  final String dateId;
  final String analyticsSource;

  /// 起動時の全画面を閉じた日は、その日付の自動表示をしない。
  final bool dismissOnClose;

  /// 履歴など、開く前に分かっている背景。読み込み中の差し替えを防ぐ。
  final String? initialBackgroundKey;

  @override
  ConsumerState<DailyLyricPage> createState() => _DailyLyricPageState();
}

class _DailyLyricPageState extends ConsumerState<DailyLyricPage> {
  var _loggedView = false;
  var _startedPlayback = false;

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(dailyLyricProvider(widget.dateId));
    final post = model.post;

    if (!_loggedView && post != null && model.entry != null) {
      _loggedView = true;
      final lyricId = model.entry!.id;
      final source = widget.analyticsSource;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(
          ref
              .read(appAnalyticsProvider)
              .logDailyLyricViewed(dailyLyricId: lyricId, source: source),
        );
        if (!ref.read(cardAutoplaySettingsProvider).enabled) return;
        _startedPlayback = true;
        unawaited(ref.read(cardPreviewPlayerProvider).playForPost(post));
      });
    }

    final today = ref.watch(dailyLyricTodayProvider);
    final backgroundKey =
        model.entry?.backgroundKey ??
        widget.initialBackgroundKey ??
        (today.dateId == widget.dateId ? today.entry?.backgroundKey : null);
    final asset = model.loading && (backgroundKey == null || backgroundKey.isEmpty)
        ? null
        : dailyLyricBackgroundAsset(
            key: backgroundKey,
            dateId: widget.dateId,
          );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        if (widget.dismissOnClose) {
          unawaited(DailyLyricDismissal.dismiss(widget.dateId));
        }
        if (!_startedPlayback) return;
        final player = ref.read(cardPreviewPlayerProvider);
        if (player.playingPostId == post?.id) {
          unawaited(player.stop());
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (asset != null)
                Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x73000000),
                      Color(0x33000000),
                      Color(0x40000000),
                      Color(0xB3000000),
                    ],
                    stops: [0, 0.28, 0.62, 1],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _DailyLyricTopBar(
                      title: widget.dateId == dailyLyricIdFor(DateTime.now())
                          ? '今日の歌詞'
                          : '過去の歌詞',
                      dateLabel: formatDailyLyricDate(widget.dateId),
                      onHistory: () {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DailyLyricHistoryPage(),
                          ),
                        );
                      },
                    ),
                    Expanded(child: _body(context, model)),
                    if (post != null) _DailyLyricFooter(post: post),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, DailyLyricController model) {
    if (model.loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    final post = model.post;
    if (post == null) {
      final message = model.error ?? '今日の歌詞はまだ届いていません';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: dailyLyricSerif.copyWith(
                color: Colors.white,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DailyLyricHistoryPage(),
                  ),
                );
              },
              child: const Text(
                '過去の歌詞',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.fromLTRB(28, 12, 28, 12);
        final lyrics = _dailyLyricLines(post);
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  lyrics,
                  textAlign: TextAlign.center,
                  softWrap: false,
                  style: dailyLyricSerif.copyWith(
                    color: Colors.white,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 投稿の改行だけを残す。行の途中では改行しない。
String _dailyLyricLines(Post post) {
  String linesOf(String block) {
    return block
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  final blocks = lyricBlocksForDisplay(post)
      .map(linesOf)
      .where((block) => block.isNotEmpty)
      .toList();
  if (blocks.isNotEmpty) return blocks.join('\n\n');
  return linesOf(post.text);
}

class _DailyLyricTopBar extends StatelessWidget {
  const _DailyLyricTopBar({
    required this.title,
    required this.dateLabel,
    required this.onHistory,
  });

  final String title;
  final String dateLabel;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onHistory,
            child: const Text(
              '過去',
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyLyricFooter extends ConsumerWidget {
  const _DailyLyricFooter({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(cardPreviewPlayerProvider);
    final playing = player.playingPostId == post.id && player.isPlaying;
    final favorite = ref.watch(
      favoriteProvider(FavoriteArgs(post.id, post.likedCount)),
    );
    final song = post.singName.trim().isEmpty ? '無題' : post.singName.trim();
    final artist = post.artist.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (artist.isNotEmpty)
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: playing ? '停止' : '再生',
            onPressed: () async {
              final preview = ref.read(cardPreviewPlayerProvider);
              if (playing) {
                await preview.stop();
                return;
              }
              await preview.playForPost(post);
            },
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            tooltip: favorite.isLiked ? 'いいねを解除' : 'いいね',
            onPressed: () async {
              await favorite.doLike(post.id, favorite.likedCount ?? post.likedCount);
            },
            icon: Icon(
              favorite.isLiked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: favorite.isLiked ? mainColor : Colors.white,
            ),
          ),
          IconButton(
            tooltip: '保存',
            onPressed: () => _save(context, ref),
            icon: const Icon(Icons.bookmark_border_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'シェア',
            onPressed: () {
              openLyricShare(
                context,
                LyricShareData(
                  lyrics: post.text,
                  title: post.singName,
                  artist: post.artist,
                  genres: post.genres.whereType<String>().toList(),
                ),
              );
            },
            icon: const Icon(Icons.ios_share_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final timeline = ref.read(timelineProvider);
    if (timeline.playList.isEmpty) {
      await timeline.getPlayListData();
    }
    if (!context.mounted) return;
    await showPlaylistPickerSheet(
      context,
      playlists: timeline.playList,
      onSelect: (playlistId) async {
        await timeline.addToPlaylist(
          playlistId,
          post.artist,
          post.singName,
          post.youtubeLink,
          post.id,
        );
      },
      onCreate: (name) async {
        timeline.addPlaylistController.text = name;
        timeline.setNewName(name);
        await timeline.addNewPlaylist();
        await timeline.getPlayListData();
        timeline.addPlaylistController.text = '';
      },
    );
  }
}
