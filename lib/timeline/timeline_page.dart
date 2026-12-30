import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/editPost/edit_post_page.dart';
import 'package:str_gram_beta/common/open_user_profile.dart';
import 'package:str_gram_beta/notification/notification_page.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/postDetail/post_detail_page.dart';
import '../common/ThemeColor.dart';
import '../common/kashide_theme.dart';
import '../common/app_dialog.dart';
import '../common/empty_state.dart';
import '../common/playlist_picker_sheet.dart';
import '../common/home_tab_bar.dart';
import '../common/screen_top.dart';
import 'timeline_lyric_feed_card.dart';
import '../providers.dart';
import '../share/lyric_card_tutorial.dart';
import '../share/lyric_share_page.dart';
import '../share/post_share_selection.dart';
import 'swipe_deck.dart';
import 'swipe_deck_tutorial_cue.dart';
import 'timeline_view_tutorial_cue.dart';
import 'timeline_filter_sheet.dart';
import 'timeline_model.dart';
import 'timeline_sort.dart';
import 'timeline_controls_tutorial.dart';
import '../post/post_page.dart';
import '../dailyLyric/daily_lyric_dismissal.dart';
import '../dailyLyric/daily_lyric_page.dart';

class TimelinePage extends ConsumerStatefulWidget {
  const TimelinePage({super.key, this.isActive = true});

  /// HomePage は IndexedStack に全タブを保持するため、選択中のときだけ true。
  final bool isActive;

  @override
  ConsumerState<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends ConsumerState<TimelinePage> {
  /// デフォルトは歌詞カード一覧。スワイプ表示は表示切替から利用できる。
  var _deck = false;
  var _tutorialCheckScheduled = false;
  var _shareTutorialCheckScheduled = false;
  var _shareTutorialRunning = false;
  var _replayTutorialQueued = false;
  var _dailyLyricPromptScheduled = false;
  var _feedLoadedLogged = false;
  final _shareSelection = PostShareSelection();

  bool get _showDeck => _viewTutorialCue.deckOverride ?? _deck;
  final _sortTutorialKey = GlobalKey();
  final _filterTutorialKey = GlobalKey();
  final _viewTutorialKey = GlobalKey();
  final _cardTutorialKey = GlobalKey();
  final _shareTutorialKey = GlobalKey();
  final _deckMenuTutorialKey = GlobalKey();
  final _swipeTutorialCue = SwipeDeckTutorialCue();
  final _viewTutorialCue = TimelineViewTutorialCue();

  @override
  void initState() {
    super.initState();
    _viewTutorialCue.addListener(_onViewTutorialCueChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appAnalyticsProvider).logFeedOpened(view: 'list');
    });
  }

  void _onViewTutorialCueChanged() {
    if (!mounted) return;
    if (_viewTutorialCue.deckOverride == false) {
      ref.read(cardPreviewPlayerProvider).stop();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant TimelinePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive && _shareSelection.active) {
      _shareSelection.clear();
    }
  }

  @override
  void dispose() {
    _viewTutorialCue.removeListener(_onViewTutorialCueChanged);
    _swipeTutorialCue.dispose();
    _viewTutorialCue.dispose();
    super.dispose();
  }

  Future<void> _playCardPreview(Post post) async {
    await ref.read(cardPreviewPlayerProvider).playForPost(post);
  }

  Widget _timelineTrailingActions({
    required TimelineModel model,
    required int notificationUnread,
    bool onPhoto = false,
  }) {
    final idleColor = onPhoto ? Colors.white : null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SortButton(
          key: _sortTutorialKey,
          sortOrder: model.sortOrder,
          idleColor: idleColor,
          onSelected: (order) => model.setSortOrder(order),
        ),
        _FilterButton(
          key: _filterTutorialKey,
          active: model.filter.isActive,
          idleColor: idleColor,
          onPressed: () async {
            final next = await showTimelineFilterSheet(
              context,
              initial: model.filter,
              availableGenres: model.availableFilterGenres,
            );
            if (next != null) await model.setFilter(next);
          },
        ),
        _ViewToggle(
          key: _viewTutorialKey,
          deck: _showDeck,
          onChanged: (deck) {
            if (!deck) ref.read(cardPreviewPlayerProvider).stop();
            unawaited(
              ref
                  .read(appAnalyticsProvider)
                  .logFeedOpened(view: deck ? 'deck' : 'list'),
            );
            setState(() {
              _deck = deck;
              _viewTutorialCue.reset();
              if (deck) _shareSelection.clear();
            });
          },
        ),
        IconButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const NotificationPage()),
            );
            if (!mounted) return;
            await ref.read(notificationInboxProvider).load();
          },
          icon: _NotificationBellIcon(
            unread: notificationUnread,
            idleColor: idleColor,
          ),
        ),
      ],
    );
  }

  Future<void> _runControlsTutorial({required bool force}) async {
    if (!mounted || !widget.isActive) return;
    if (!_deck) {
      ref.read(cardPreviewPlayerProvider).stop();
      setState(() => _deck = true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
    }
    final targets = [_cardTutorialKey, _viewTutorialKey, _deckMenuTutorialKey];
    final uid = ref.read(timelineProvider).uid;
    for (var attempt = 0; attempt < 5; attempt++) {
      if (!mounted || !widget.isActive) return;
      if (attempt > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      if (!_targetsReady(targets)) continue;
      if (!ref.read(homeChromeProvider).hideBottomTab) continue;
      if (force) {
        await TimelineControlsTutorial.run(
          context,
          uid: uid,
          targets: targets,
          swipeCue: _swipeTutorialCue,
          viewCue: _viewTutorialCue,
        );
      } else {
        await TimelineControlsTutorial.showIfNeeded(
          context,
          uid: uid,
          targets: targets,
          swipeCue: _swipeTutorialCue,
          viewCue: _viewTutorialCue,
        );
      }
      unawaited(_maybeShowShareTutorial());
      return;
    }
    unawaited(_maybeShowShareTutorial());
  }

  Future<void> _maybeShowShareTutorial() async {
    if (!mounted || !widget.isActive || _shareSelection.active) return;
    if (_shareTutorialRunning) return;
    final uid = ref.read(timelineProvider).uid;
    if (!await LyricCardTutorial.shouldShow(uid)) return;
    for (var attempt = 0; attempt < 8; attempt++) {
      if (!mounted || !widget.isActive || _shareSelection.active) return;
      if (attempt > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 220));
      }
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent != true) continue;
      if (!_targetsReady([_shareTutorialKey])) continue;
      _shareTutorialRunning = true;
      try {
        await LyricCardTutorial.showIfNeeded(
          context,
          uid: uid,
          target: _shareTutorialKey,
        );
      } finally {
        _shareTutorialRunning = false;
      }
      return;
    }
    if (mounted) _shareTutorialCheckScheduled = false;
  }

  bool _targetsReady(List<GlobalKey> targets) {
    for (final key in targets) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return false;
    }
    return true;
  }

  Future<void> _toggleTimelinePreview(Post post) async {
    final player = ref.read(cardPreviewPlayerProvider);
    if (player.playingPostId == post.id && player.isPlaying) {
      await player.stop();
      return;
    }
    await player.playForPost(post);
    await ref.read(appAnalyticsProvider).logPreviewPlayed(source: 'timeline');
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(timelineProvider);
    final previewPlayer = ref.watch(cardPreviewPlayerProvider);
    final posts = model.visiblePosts;

    if (model.postsReady && !_feedLoadedLogged) {
      _feedLoadedLogged = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(appAnalyticsProvider)
            .logFeedLoaded(
              view: _showDeck ? 'deck' : 'list',
              postCount: posts.length,
            );
      });
    }

    final notificationUnread = ref.watch(
      notificationInboxProvider.select((m) => m.unreadCount),
    );

    final replayScheduled = ref.watch(timelineControlsTutorialReplayProvider);
    if (replayScheduled && widget.isActive && !_replayTutorialQueued) {
      _replayTutorialQueued = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _replayTutorialQueued = false;
        if (!mounted || !widget.isActive) return;
        if (!ref.read(timelineControlsTutorialReplayProvider)) return;
        ref.read(timelineControlsTutorialReplayProvider.notifier).consume();
        unawaited(_runControlsTutorial(force: true));
      });
    }

    final dailyLyric = ref.watch(dailyLyricTodayProvider);
    final dailyLaunch = ref.watch(dailyLyricLaunchProvider);
    final dailyPost = dailyLyric.post;
    if (widget.isActive &&
        dailyLaunch.ready &&
        !_dailyLyricPromptScheduled &&
        !dailyLyric.loading &&
        dailyPost != null &&
        dailyLyric.dateId != null &&
        dailyLaunch.openedDateId != dailyLyric.dateId) {
      _dailyLyricPromptScheduled = true;
      final dateId = dailyLyric.dateId!;
      final navigator = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if (!widget.isActive) {
          setState(() => _dailyLyricPromptScheduled = false);
          return;
        }
        if (await DailyLyricDismissal.isDismissed(dateId)) return;
        if (!mounted || !widget.isActive) {
          if (mounted) setState(() => _dailyLyricPromptScheduled = false);
          return;
        }
        await navigator.push<void>(
          MaterialPageRoute(
            builder: (_) => DailyLyricPage(
              dateId: dateId,
              analyticsSource: 'app_open',
              dismissOnClose: true,
            ),
          ),
        );
      });
    }

    final chrome = ref.watch(homeChromeProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(homeChromeProvider.notifier).setTimelineDeck(_showDeck);
    });

    if (widget.isActive && _deck && !_tutorialCheckScheduled) {
      _tutorialCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!widget.isActive || !_deck) {
          _tutorialCheckScheduled = false;
          return;
        }
        unawaited(_runControlsTutorial(force: false));
      });
    }

    if (widget.isActive &&
        !_shareSelection.active &&
        !_shareTutorialCheckScheduled) {
      _shareTutorialCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!widget.isActive) {
          _shareTutorialCheckScheduled = false;
          return;
        }
        unawaited(_maybeShowShareTutorial());
      });
    }

    return Scaffold(
      backgroundColor: _showDeck
          ? Colors.black
          : Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          if (!_showDeck)
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _showDeck
                        ? Colors.black.withValues(alpha: 0.50)
                        : Theme.of(
                            context,
                          ).colorScheme.surface.withValues(alpha: 0.80),
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScreenTop(
                        showBack: false,
                        title: _shareSelection.active && !_showDeck
                            ? (_shareSelection.count == 0
                                  ? '項目を選択'
                                  : '${_shareSelection.count}件選択中')
                            : null,
                        trailing: _shareSelection.active && !_showDeck
                            ? IconButton(
                                tooltip: '選択を解除',
                                onPressed: () =>
                                    setState(_shareSelection.clear),
                                icon: const Icon(Icons.close_rounded),
                              )
                            : _timelineTrailingActions(
                                model: model,
                                notificationUnread: notificationUnread,
                              ),
                      ),
                      if (!_showDeck && !_shareSelection.active)
                        _TimelineGenreTabs(
                          genres: model.availableFilterGenres.toList(
                            growable: false,
                          ),
                          selectedGenre: model.filter.genres.length == 1
                              ? model.filter.genres.first
                              : null,
                          allSelected: model.filter.genres.isEmpty,
                          onSelected: (genre) =>
                              unawaited(_selectTimelineGenre(model, genre)),
                          onSwipe: (direction) =>
                              _stepTimelineGenre(model, direction),
                        ),
                      if (model.filter.isActive && model.filterApplying)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: LinearProgressIndicator(
                            color: mainColor,
                            minHeight: 2,
                          ),
                        ),
                      if (model.filterLoadError != null ||
                          model.sortLoadError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            model.filterLoadError ?? model.sortLoadError!,
                            style: TextStyle(
                              fontSize: 13,
                              color: kashideErrorBannerText(context),
                            ),
                          ),
                        ),
                      if (model.filterClientGenreFallback &&
                          model.filterLoadError == null &&
                          model.filter.isActive)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          child: Text(
                            'ジャンル絞り込みを端末側で実行しています（Firestore インデックス待ち）。',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (model.filter.songArtist?.trim().isNotEmpty == true ||
                          model.filter.songTitle?.trim().isNotEmpty == true ||
                          model.filter.genres.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          child: Material(
                            color: kashideFilterBannerFill(context),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.music_note_rounded,
                                    color: mainColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      model.filter.songTitle
                                                  ?.trim()
                                                  .isNotEmpty ==
                                              true
                                          ? '楽曲「${model.filter.songTitle}」で絞り込み中'
                                          : model.filter.songArtist
                                                    ?.trim()
                                                    .isNotEmpty ==
                                                true
                                          ? '歌手「${model.filter.songArtist}」で絞り込み中'
                                          : 'ジャンル「${model.filter.genres.join('・')}」で絞り込み中',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: kashideFilterBannerText(context),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => model.setFilter(
                                      model.filter.copyWith(
                                        genres: const {},
                                        clearSongArtist: true,
                                        clearSongTitle: true,
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: mainColor,
                                      minimumSize: const Size(52, 36),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('解除'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_showDeck && model.postsReady)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '表示: ${model.sortOrder.label}'
                              '${model.filter.isActive ? ' · 絞り込み中' : ''}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: _showDeck
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      SwipeDeck(
                        key: _cardTutorialKey,
                        posts: model.visiblePosts,
                        likedIds: model.likedPostIds,
                        loadingMore: model.loadingMore,
                        hasMore: model.hasMorePosts,
                        onLike: (post) => model.likePost(post.id),
                        onScrollPast: (id) {
                          unawaited(model.recordSwipePast(id));
                          unawaited(
                            ref.read(appAnalyticsProvider).logFeedSwiped(),
                          );
                        },
                        onOpen: (post) async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PostDetailPage(post.id, false),
                            ),
                          );
                        },
                        onOpenUser: (post) {
                          openUserProfile(
                            context,
                            posterId: post.posterId,
                            userName: post.userName,
                          );
                        },
                        onFilterArtist: (artist) => model.setFilter(
                          model.filter.copyWith(
                            genres: const {},
                            songArtist: artist,
                            clearSongTitle: true,
                          ),
                        ),
                        onFilterGenre: (genre) => model.setFilter(
                          model.filter.copyWith(
                            genres: {genre},
                            clearSongArtist: true,
                            clearSongTitle: true,
                          ),
                        ),
                        onPlay: _toggleTimelinePreview,
                        onShare: (post) => unawaited(
                          openLyricShare(
                            context,
                            LyricShareData(
                              lyrics: post.text,
                              title: post.singName,
                              artist: post.artist,
                              genres: post.genres.whereType<String>().toList(),
                            ),
                          ),
                        ),
                        onAddToPlaylist: (post) =>
                            _pickPlaylist(context, model, post),
                        onNeedMore: model.loadMorePosts,
                        onStopPreview: () =>
                            ref.read(cardPreviewPlayerProvider).stop(),
                        onForegroundCard: (post) async {
                          await ref
                              .read(appAnalyticsProvider)
                              .logLyricViewed(view: 'deck');
                          if (!ref.read(cardAutoplaySettingsProvider).enabled) {
                            return;
                          }
                          await _playCardPreview(post);
                        },
                        swipeCue: _swipeTutorialCue,
                        shareTutorialKey: _shareTutorialKey,
                        onCreatePost: () {
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PostPage(
                                null,
                                analyticsSource: 'timeline_deck_end',
                              ),
                            ),
                          );
                        },
                        onCardChanged: () =>
                            ref.read(homeChromeProvider.notifier).hideDeckTab(),
                        onRevealMenu: () => ref
                            .read(homeChromeProvider.notifier)
                            .revealDeckTab(),
                        menuRevealed: chrome.deckTabRevealed,
                        menuButtonKey: _deckMenuTutorialKey,
                        bottomOverlayInset: chrome.deckTabRevealed
                            ? HomeTabBar.overlayExtent(context)
                            : 0,
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: ScreenTop(
                          showBack: false,
                          trailing: _timelineTrailingActions(
                            model: model,
                            notificationUnread: notificationUnread,
                            onPhoto: true,
                          ),
                        ),
                      ),
                    ],
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      final metrics = notification.metrics;
                      if (metrics.pixels > metrics.maxScrollExtent - 480) {
                        model.loadMorePosts();
                      }
                      return false;
                    },
                    child: RefreshIndicator(
                      color: mainColor,
                      onRefresh: () async {
                        await Future.wait([
                          model.getFirstPostData(),
                          ref.read(dailyLyricTodayProvider).load(),
                        ]);
                      },
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            if (!model.postsReady)
                              const Padding(
                                padding: EdgeInsets.only(top: 80),
                                child: CircularProgressIndicator(
                                  color: mainColor,
                                ),
                              )
                            else if (posts.isEmpty)
                              EmptyState(
                                message: model.filterLoadError != null
                                    ? '絞り込みを読み込めませんでした'
                                    : model.filter.isActive
                                    ? '条件に合う投稿がありません'
                                    : 'まだ歌詞の投稿がありません',
                                detail: model.filterLoadError,
                              )
                            else
                              Column(
                                children: [
                                  if (model.filter.isActive ||
                                      model.sortOrder !=
                                          TimelineSortOrder.random)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        8,
                                        16,
                                        4,
                                      ),
                                      child: Text(
                                        model.filter.isActive
                                            ? model.filterBannerText(
                                                posts.length,
                                              )
                                            : '${posts.length}件 · ${model.sortOrder.label}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  for (
                                    var index = 0;
                                    index < posts.length;
                                    index++
                                  )
                                    TimelineLyricFeedCard(
                                      key: ValueKey(posts[index].id),
                                      shareButtonKey: index == 0
                                          ? _shareTutorialKey
                                          : null,
                                      post: posts[index],
                                      selecting: _shareSelection.active,
                                      selected: _shareSelection.contains(
                                        posts[index].id,
                                      ),
                                      onLongPress: () =>
                                          _startShareSelection(posts[index].id),
                                      onToggleSelect: () =>
                                          _toggleShareSelection(
                                            posts[index].id,
                                          ),
                                      onPlay: _toggleTimelinePreview,
                                      onFilterSong: () => model.setFilter(
                                        model.filter.copyWith(
                                          genres: const {},
                                          songTitle: posts[index].singName,
                                          clearSongArtist: true,
                                        ),
                                      ),
                                      onFilterArtist: () => model.setFilter(
                                        model.filter.copyWith(
                                          genres: const {},
                                          songArtist: posts[index].artist,
                                          clearSongTitle: true,
                                        ),
                                      ),
                                      isPlaying:
                                          previewPlayer.playingPostId ==
                                              posts[index].id &&
                                          previewPlayer.isPlaying,
                                      onPlaylist: () => _pickPlaylist(
                                        context,
                                        model,
                                        posts[index],
                                      ),
                                      onShare: () => unawaited(
                                        openLyricShare(
                                          context,
                                          LyricShareData(
                                            lyrics: posts[index].text,
                                            title: posts[index].singName,
                                            artist: posts[index].artist,
                                            genres: posts[index].genres
                                                .whereType<String>()
                                                .toList(),
                                          ),
                                        ),
                                      ),
                                      menuItems:
                                          posts[index].posterId == model.uid
                                          ? const [
                                              PopupMenuItem(
                                                value: 'edit',
                                                child: Text('編集する'),
                                              ),
                                              PopupMenuItem(
                                                value: 'delete',
                                                child: Text('削除する'),
                                              ),
                                            ]
                                          : const [
                                              PopupMenuItem(
                                                value: 'report',
                                                child: Text('報告する'),
                                              ),
                                              PopupMenuItem(
                                                value: 'block',
                                                child: Text('ブロックする'),
                                              ),
                                            ],
                                      onMenu: (value) => _onPostMenu(
                                        context,
                                        model,
                                        posts[index],
                                        value,
                                      ),
                                    ),
                                ],
                              ),
                            if (model.loadingMore)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: CircularProgressIndicator(
                                  color: mainColor,
                                ),
                              ),
                            // The home navigation is intentionally overlaid as
                            // translucent glass; retain a comfortable final
                            // scroll position beneath it.
                            const SizedBox(height: 120),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          if (!_showDeck && _shareSelection.active)
            _ShareSelectionDock(
              count: _shareSelection.count,
              onShare: _shareSelection.isEmpty
                  ? null
                  : () => unawaited(_shareSelectedPosts(posts)),
            ),
        ],
      ),
    );
  }

  void _startShareSelection(String postId) {
    unawaited(ref.read(cardPreviewPlayerProvider).stop());
    HapticFeedback.mediumImpact();
    final added = _shareSelection.start(postId);
    setState(() {});
    if (!added && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '一度にシェアできるのは${PostShareSelection.maxLyricShareSelection}件までです',
          ),
        ),
      );
    }
  }

  void _toggleShareSelection(String postId) {
    final changed = _shareSelection.toggle(postId);
    setState(() {});
    if (!changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '一度にシェアできるのは${PostShareSelection.maxLyricShareSelection}件までです',
          ),
        ),
      );
    }
  }

  Future<void> _shareSelectedPosts(List<Post> posts) async {
    final byId = {for (final post in posts) post.id: post};
    final selected = [
      for (final id in _shareSelection.ids)
        if (byId[id] != null) byId[id]!,
    ];
    if (selected.isEmpty) return;
    await openLyricShares(context, [
      for (final post in selected)
        LyricShareData(
          lyrics: post.text,
          title: post.singName,
          artist: post.artist,
          genres: post.genres.whereType<String>().toList(),
        ),
    ]);
  }

  Future<void> _selectTimelineGenre(dynamic model, String? genre) async {
    if (genre == null && model.filter.genres.isEmpty) return;
    if (genre != null &&
        model.filter.genres.length == 1 &&
        model.filter.genres.contains(genre)) {
      return;
    }
    await model.setFilter(
      model.filter.copyWith(genres: genre == null ? <String>{} : {genre}),
    );
  }

  void _stepTimelineGenre(dynamic model, int direction) {
    final genres = model.availableFilterGenres.toList(growable: false);
    final tabs = <String?>[null, ...genres];
    final current = model.filter.genres.length == 1
        ? model.filter.genres.first
        : null;
    final currentIndex = tabs.indexOf(current);
    final nextIndex = (currentIndex + direction)
        .clamp(0, tabs.length - 1)
        .toInt();
    if (nextIndex == currentIndex) return;
    unawaited(_selectTimelineGenre(model, tabs[nextIndex]));
  }

  Future<void> _onPostMenu(
    BuildContext context,
    dynamic model,
    dynamic post,
    String value,
  ) async {
    if (value == 'delete') {
      final ok = await showAppConfirm(
        context,
        title: '投稿を削除',
        message: 'この投稿を削除しますか？',
        confirm: '削除する',
        destructive: true,
      );
      if (ok) await model.deletePosts(post.id);
    } else if (value == 'block') {
      final ok = await showAppConfirm(
        context,
        title: 'ブロック',
        message: 'このユーザーをブロックしますか？',
        confirm: 'ブロックする',
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      await ref.read(blockListProvider).blockUser(post.posterId);
      ref.read(timelineProvider).removePostsByPoster(post.posterId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ブロックしました')));
    } else if (value == 'report') {
      final ok = await showAppConfirm(
        context,
        title: '報告',
        message: 'この投稿を報告しますか？',
        confirm: '報告する',
        destructive: true,
      );
      if (!ok || !context.mounted) return;
      await model.reportPosts(post.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('報告しました')));
    } else if (value == 'edit') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EditPostPage(
            post.id,
            post.text,
            post.artist,
            post.singName,
            post.genres,
            post.explanation,
            post.youtubeLink,
            textSegments: post.textSegments,
          ),
        ),
      );
    }
  }

  Future<bool> _pickPlaylist(
    BuildContext context,
    dynamic model,
    dynamic post,
  ) async {
    final added = await showPlaylistPickerSheet(
      context,
      playlists: model.playList,
      onSelect: (playlistId) async {
        await model.addToPlaylist(
          playlistId,
          post.artist,
          post.singName,
          post.youtubeLink,
          post.id,
        );
      },
      onCreate: (name) async {
        model.addPlaylistController.text = name;
        model.setNewName(name);
        await model.addNewPlaylist();
        await model.getPlayListData();
        model.addPlaylistController.text = '';
      },
    );
    if (added) {
      await ref.read(appAnalyticsProvider).logPlaylistSaved();
    }
    return added;
  }
}

class _NotificationBellIcon extends StatelessWidget {
  const _NotificationBellIcon({required this.unread, this.idleColor});

  final int unread;
  final Color? idleColor;

  @override
  Widget build(BuildContext context) {
    final hasUnread = unread > 0;
    final icon = Icon(
      hasUnread ? Icons.notifications_rounded : Icons.notifications_none,
      color: hasUnread ? mainColor : (idleColor ?? kashideToolbarIcon(context)),
    );
    if (!hasUnread) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            decoration: BoxDecoration(
              color: mainColor,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              unread > 99 ? '99+' : '$unread',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineGenreTabs extends StatefulWidget {
  const _TimelineGenreTabs({
    required this.genres,
    required this.selectedGenre,
    required this.allSelected,
    required this.onSelected,
    required this.onSwipe,
  });

  final List<String> genres;
  final String? selectedGenre;
  final bool allSelected;
  final ValueChanged<String?> onSelected;
  final ValueChanged<int> onSwipe;

  @override
  State<_TimelineGenreTabs> createState() => _TimelineGenreTabsState();
}

class _TimelineGenreTabsState extends State<_TimelineGenreTabs> {
  final _scrollController = ScrollController();
  final _pointerStarts = <int, Offset>{};

  double _tabWidth(String? genre) =>
      ((genre?.length ?? 3) * 14.0 + 28).clamp(72.0, 190.0).toDouble();

  void _keepSelectedVisible() {
    if (!_scrollController.hasClients) return;
    final selected = widget.allSelected ? null : widget.selectedGenre;
    final genreIndex = selected == null ? -1 : widget.genres.indexOf(selected);
    if (selected != null && genreIndex < 0) return;
    final index = selected == null ? 0 : genreIndex + 1;
    final tabs = <String?>[null, ...widget.genres];
    var leadingWidth = 0.0;
    for (var i = 0; i < index; i++) {
      leadingWidth += _tabWidth(tabs[i]);
    }
    final target =
        leadingWidth +
        _tabWidth(tabs[index]) / 2 -
        _scrollController.position.viewportDimension / 2;
    _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  void didUpdateWidget(covariant _TimelineGenreTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedGenre != widget.selectedGenre ||
        oldWidget.allSelected != widget.allSelected ||
        oldWidget.genres.length != widget.genres.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _keepSelectedVisible();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <String?>[null, ...widget.genres];
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Listener(
        onPointerDown: (event) =>
            _pointerStarts[event.pointer] = event.position,
        onPointerCancel: (event) => _pointerStarts.remove(event.pointer),
        onPointerUp: (event) {
          final start = _pointerStarts.remove(event.pointer);
          if (start == null) return;
          final delta = event.position - start;
          if (delta.dx.abs() > 48 && delta.dx.abs() > delta.dy.abs() * 1.25) {
            widget.onSwipe(delta.dx < 0 ? 1 : -1);
          }
        },
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          itemCount: tabs.length,
          itemBuilder: (context, index) {
            final genre = tabs[index];
            final selected = genre == null
                ? widget.allSelected
                : genre == widget.selectedGenre;
            return InkWell(
              onTap: () => widget.onSelected(genre),
              child: SizedBox(
                width: _tabWidth(genre),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 2),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: selected ? mainColor : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    genre ?? 'すべて',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected
                          ? kashidePrimaryText(context)
                          : kashideSecondaryText(context),
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    super.key,
    required this.sortOrder,
    required this.onSelected,
    this.idleColor,
  });

  final TimelineSortOrder sortOrder;
  final ValueChanged<TimelineSortOrder> onSelected;
  final Color? idleColor;

  @override
  Widget build(BuildContext context) {
    final highlighted = sortOrder != TimelineSortOrder.random;
    return PopupMenuButton<TimelineSortOrder>(
      tooltip: '並び替え',
      onSelected: onSelected,
      icon: Icon(
        Icons.sort_rounded,
        color: highlighted
            ? mainColor
            : (idleColor ?? kashideToolbarIcon(context)),
      ),
      itemBuilder: (context) => [
        for (final order in TimelineSortOrder.values)
          CheckedPopupMenuItem(
            value: order,
            checked: sortOrder == order,
            child: Text(order.label),
          ),
      ],
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    super.key,
    required this.active,
    required this.onPressed,
    this.idleColor,
  });

  final bool active;
  final VoidCallback onPressed;
  final Color? idleColor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            Icons.tune_rounded,
            color: active
                ? mainColor
                : (idleColor ?? kashideToolbarIcon(context)),
          ),
          if (active)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: mainColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({super.key, required this.deck, required this.onChanged});

  final bool deck;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // Apple Maps / Material 3 の「選択側を色で埋める」セグメントに寄せる（Kashide 色）
    return Semantics(
      label: deck ? '表示: カード' : '表示: 一覧',
      child: Container(
        height: 36,
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: kashideViewToggleTrackFill(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kashideViewToggleTrackBorder(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _item(
              context: context,
              icon: Icons.format_list_bulleted_rounded,
              tooltip: '一覧表示',
              selected: !deck,
              onTap: () => onChanged(false),
            ),
            const SizedBox(width: 2),
            _item(
              context: context,
              icon: Icons.swipe_rounded,
              tooltip: 'カードでスワイプ',
              selected: deck,
              onTap: () => onChanged(true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 44,
          height: 30,
          decoration: BoxDecoration(
            color: selected ? mainColor : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 21,
            color: selected ? Colors.white : kashideViewToggleIdleIcon(context),
          ),
        ),
      ),
    );
  }
}

class _ShareSelectionDock extends StatelessWidget {
  const _ShareSelectionDock({required this.count, required this.onShare});

  final int count;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
          child: FilledButton(
            onPressed: onShare,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF3D0DC),
              foregroundColor: const Color(0xFF4A2A34),
              disabledBackgroundColor: const Color(
                0xFFF3D0DC,
              ).withValues(alpha: 0.45),
              disabledForegroundColor: const Color(
                0xFF4A2A34,
              ).withValues(alpha: 0.4),
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(count == 0 ? '歌詞を選んでください' : '$count件をシェア'),
          ),
        ),
      ),
    );
  }
}
