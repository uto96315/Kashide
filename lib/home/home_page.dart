import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/auth/account_switch_providers.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/mypage/my_page.dart';
import 'package:str_gram_beta/playlist/playlist_page.dart';
import 'package:str_gram_beta/search/search_page.dart';
import 'package:str_gram_beta/common/home_tab_bar.dart';
import 'package:str_gram_beta/post/post_page.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_page.dart';
import 'package:str_gram_beta/timeline/timeline_page.dart';
import 'package:url_launcher/url_launcher.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with WidgetsBindingObserver {
  StreamSubscription<RemoteMessage>? _fcmForegroundSub;
  StreamSubscription<RemoteMessage>? _fcmOpenedSub;
  var _openingDailyLyricId = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fcmForegroundSub = FirebaseMessaging.onMessage.listen((message) {
      if (_dailyLyricId(message) != null) {
        _showDailyLyricNotice(message);
        return;
      }
      ref.read(notificationInboxProvider).load();
    });
    _fcmOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final dateId = _dailyLyricId(message);
      if (dateId == null) return;
      _openDailyLyric(dateId, fromNotification: true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pushTokenServiceProvider).syncForCurrentUser();
      ref.read(notificationInboxProvider).load();
      unawaited(_resolveInitialNotification());
    });
  }

  Future<void> _resolveInitialNotification() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (!mounted) return;
      final dateId = _dailyLyricId(message);
      if (dateId != null) {
        _openDailyLyric(dateId, fromNotification: true);
        return;
      }
    } catch (error) {
      debugPrint('daily lyric notification launch failed: $error');
    }
    if (!mounted) return;
    ref.read(dailyLyricLaunchProvider.notifier).markReady();
  }

  String? _dailyLyricId(RemoteMessage? message) {
    if (message == null || message.data['type'] != 'daily_lyric') return null;
    final dateId = message.data['dailyLyricId'];
    if (dateId is! String || dateId.isEmpty) return null;
    return dateId;
  }

  void _showDailyLyricNotice(RemoteMessage message) {
    final dateId = _dailyLyricId(message);
    if (dateId == null || !mounted) return;
    final body = message.notification?.body ?? '今日の歌詞が届いています';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(body),
        action: SnackBarAction(
          label: '開く',
          onPressed: () => _openDailyLyric(dateId, fromNotification: true),
        ),
      ),
    );
  }

  void _openDailyLyric(String dateId, {required bool fromNotification}) {
    if (_openingDailyLyricId == dateId) return;
    _openingDailyLyricId = dateId;
    ref.read(dailyLyricLaunchProvider.notifier).openedFromNotification(dateId);
    if (fromNotification) {
      unawaited(
        ref
            .read(appAnalyticsProvider)
            .logDailyLyricNotificationOpened(dailyLyricId: dateId),
      );
    }
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            builder: (_) => DailyLyricPage(
              dateId: dateId,
              analyticsSource: 'notification',
              dismissOnClose: true,
            ),
          ),
        )
        .whenComplete(() {
          if (_openingDailyLyricId == dateId) _openingDailyLyricId = '';
        });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fcmForegroundSub?.cancel();
    _fcmOpenedSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(homeProvider).refreshLatestVersions());
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(homeProvider);
    if (!model.versionChecked) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: mainColor)),
      );
    }
    if (ref.watch(accountSwitchInProgressProvider)) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: mainColor)),
      );
    }
    if (model.needToUpDate) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '新しいバージョンがリリースされました。\nアップデートをお願いします。',
                  style: TextStyle(fontSize: 16, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () async {
                    final url = model.updateUrl;
                    if (url != null && url.isNotEmpty) {
                      await launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  child: const Text('Storeからアップデートする'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final tabIndex = ref.watch(homeTabIndexProvider);
    final sessionKey = ref.watch(sessionRefreshKeyProvider);
    final notificationUnread = ref.watch(
      notificationInboxProvider.select((m) => m.unreadCount),
    );
    final chrome = ref.watch(homeChromeProvider);
    final immersiveDeck = tabIndex == 0 && chrome.timelineDeck;
    final overlayTab = immersiveDeck && chrome.deckTabRevealed;
    final hideTab = immersiveDeck && !chrome.deckTabRevealed;
    final pages = [
      TimelinePage(
        key: ValueKey('home-timeline-$sessionKey'),
        isActive: tabIndex == 0,
      ),
      SearchPage(key: ValueKey('home-search-$sessionKey')),
      PlaylistPage(key: ValueKey('home-playlist-$sessionKey')),
      MyPage(key: ValueKey('home-mypage-$sessionKey')),
    ];
    final tabBar = HomeTabBar(
      index: tabIndex,
      notificationUnreadCount: notificationUnread,
      onChanged: (index) async {
        if (index != tabIndex) {
          await ref.read(cardPreviewPlayerProvider).stop();
        }
        ref.read(homeTabIndexProvider.notifier).setTab(index);
      },
      onPost: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const PostPage(null, analyticsSource: 'home_create_button'),
          ),
        );
      },
    );
    return Scaffold(
      extendBody: immersiveDeck,
      body: Stack(
        children: [
          IndexedStack(index: tabIndex, children: pages),
          if (overlayTab)
            Positioned(left: 0, right: 0, bottom: 0, child: tabBar),
        ],
      ),
      bottomNavigationBar: hideTab || overlayTab ? null : tabBar,
    );
  }
}
