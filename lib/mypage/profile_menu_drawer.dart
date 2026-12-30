import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/app_dialog.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/auth/account_switch_providers.dart';
import 'package:str_gram_beta/auth/saved_account.dart';
import 'package:str_gram_beta/common/network_image_utils.dart';
import 'package:str_gram_beta/auth/saved_accounts_store.dart';
import 'package:str_gram_beta/auth/user_session_refresh.dart';
import 'package:str_gram_beta/auth/anonymous_user.dart';
import 'package:str_gram_beta/auth/link_email_account_page.dart';
import 'package:str_gram_beta/login/login_page.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:str_gram_beta/editUserDetails/edit_user_details_page.dart';
import 'package:str_gram_beta/liked/liked_posts_page.dart';
import 'package:str_gram_beta/mypage/my_model.dart';
import 'package:str_gram_beta/playlist/playlist_page.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_admin.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_admin_page.dart';
import 'package:str_gram_beta/user/blocked_users_page.dart';

/// マイページ用・iOS 設定風の右ドロワー。
class ProfileMenuDrawer extends ConsumerStatefulWidget {
  const ProfileMenuDrawer({
    super.key,
    required this.model,
    required this.onLogOut,
  });

  final MyModel model;
  final Future<void> Function() onLogOut;

  static const _bg = Color(0xFFF2F2F7);
  static const _label = Color(0xFF3A3A3C);
  static const _secondary = Color(0xFF8E8E93);
  @override
  ConsumerState<ProfileMenuDrawer> createState() => _ProfileMenuDrawerState();
}

class _ProfileMenuDrawerState extends ConsumerState<ProfileMenuDrawer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAccountList());
  }

  Future<void> _refreshAccountList() async {
    if (!mounted) return;
    await ref.read(savedAccountsProvider).ensureCurrentListed();
  }

  @override
  Widget build(BuildContext context) {
    final autoplay = ref.watch(cardAutoplaySettingsProvider);
    final themeSettings = ref.watch(appThemeSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final menuBg =
        Theme.of(context).drawerTheme.backgroundColor ??
        (isDark ? const Color(0xFF1C1C1E) : ProfileMenuDrawer._bg);
    final labelColor = isDark ? Colors.white : ProfileMenuDrawer._label;
    final secondaryColor = isDark
        ? const Color(0xFFAEAEB2)
        : ProfileMenuDrawer._secondary;
    final savedAccounts = ref.watch(savedAccountsProvider);
    final authUser = FirebaseAuth.instance.currentUser;
    final currentUid = authUser?.uid;
    final isAnonymous = authUser?.isAnonymous ?? false;
    final currentAccount = savedAccounts.accounts
        .where((a) => a.uid == currentUid)
        .firstOrNull;
    final profileName =
        isAnonymous && savedAccounts.ready && currentAccount != null
        ? SavedAccount.listLabel(savedAccounts.accounts, currentAccount)
        : displayUserName(widget.model.userName);
    final version = Platform.isIOS
        ? widget.model.iosVersion
        : widget.model.androidVersion;
    final hasAvatar = isUsableNetworkImageUrl(widget.model.userImageURL);

    return Drawer(
      backgroundColor: menuBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      width: MediaQuery.sizeOf(context).width * 0.86,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      CupertinoIcons.xmark,
                      size: 22,
                      color: labelColor,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: kashideAvatarPlaceholderFill(
                              context,
                            ),
                            backgroundImage: hasAvatar
                                ? NetworkImage(
                                    normalizeNetworkImageUrl(
                                      widget.model.userImageURL,
                                    )!,
                                  )
                                : null,
                            child: hasAvatar
                                ? null
                                : Icon(
                                    CupertinoIcons.person_fill,
                                    size: 28,
                                    color: kashideSecondaryText(context),
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              profileName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: labelColor,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (savedAccounts.ready) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                        child: Text(
                          'アカウント',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondaryColor.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      _Section(
                        children: [
                          if (savedAccounts.accounts.isEmpty)
                            _Tile(
                              icon: CupertinoIcons.person_fill,
                              title: profileName,
                              showChevron: false,
                              onTap: () {},
                            )
                          else
                            for (
                              var i = 0;
                              i < savedAccounts.accounts.length;
                              i++
                            )
                              _AccountTile(
                                account: savedAccounts.accounts[i],
                                title: SavedAccount.listLabel(
                                  savedAccounts.accounts,
                                  savedAccounts.accounts[i],
                                ),
                                selected:
                                    savedAccounts.accounts[i].uid == currentUid,
                                showDivider: i < savedAccounts.accounts.length,
                                onTap: () => _switchAccount(
                                  context,
                                  ref,
                                  savedAccounts.accounts[i],
                                ),
                                onRemove: () => _removeAccount(
                                  context,
                                  ref,
                                  savedAccounts.accounts[i],
                                ),
                              ),
                          _Tile(
                            icon: CupertinoIcons.person_add,
                            title: 'アカウントを追加',
                            showDivider: false,
                            onTap: () => _openAddAccount(
                              context,
                              ref,
                              savedAccounts.accounts.length,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    _Section(
                      children: [
                        if (isDailyLyricAdminUser(authUser))
                          _Tile(
                            icon: CupertinoIcons.book,
                            title: '今日の歌詞を選ぶ',
                            onTap: () => _closeAndPush(
                              context,
                              const DailyLyricAdminPage(),
                            ),
                          ),
                        if (isAnonymous)
                          _Tile(
                            icon: CupertinoIcons.envelope,
                            title: 'メールアドレスを登録',
                            onTap: () => _closeAndPush(
                              context,
                              const LinkEmailAccountPage(),
                            ),
                          ),
                        _Tile(
                          icon: CupertinoIcons.person_crop_circle,
                          title: 'プロフィール編集',
                          onTap: () => _closeAndPush(
                            context,
                            EditUserDetailsPage(
                              widget.model.userName ?? '',
                              widget.model.userAge ?? '',
                              widget.model.userIntroduction ?? '',
                              widget.model.userGender ?? '',
                              widget.model.userFavorite!,
                              widget.model.userImageURL ?? '',
                            ),
                          ),
                        ),
                        _Tile(
                          icon: CupertinoIcons.heart,
                          title: 'いいねした歌詞',
                          onTap: () =>
                              _closeAndPush(context, const LikedPostsPage()),
                        ),
                        _Tile(
                          icon: CupertinoIcons.lightbulb,
                          title: 'タイムラインの使い方',
                          onTap: () {
                            Navigator.pop(context);
                            ref.read(homeTabIndexProvider.notifier).setTab(0);
                            ref
                                .read(
                                  timelineControlsTutorialReplayProvider
                                      .notifier,
                                )
                                .schedule();
                          },
                        ),
                        _Tile(
                          icon: CupertinoIcons.music_note_list,
                          title: 'プレイリスト',
                          onTap: () =>
                              _closeAndPush(context, const PlaylistPage()),
                        ),
                        _Tile(
                          icon: CupertinoIcons.hand_raised,
                          title: 'ブロック中のユーザー',
                          onTap: () =>
                              _closeAndPush(context, const BlockedUsersPage()),
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _Section(
                      children: [
                        _SwitchTile(
                          icon: CupertinoIcons.moon_fill,
                          title: 'ダークモード',
                          subtitle: 'オフにすると従来の明るい表示に戻ります',
                          value: themeSettings.darkMode,
                          onChanged: (v) =>
                              ref.read(appThemeSettingsProvider).setDarkMode(v),
                        ),
                        _SwitchTile(
                          icon: CupertinoIcons.play_circle,
                          title: 'カード表示で曲を自動再生',
                          subtitle: 'Apple Music プレビュー（約30秒）をアプリ内で再生します',
                          value: autoplay.enabled,
                          onChanged: (v) async {
                            await ref
                                .read(cardAutoplaySettingsProvider)
                                .setEnabled(v);
                            if (!v)
                              await ref.read(cardPreviewPlayerProvider).stop();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _Section(
                      children: [
                        _Tile(
                          icon: CupertinoIcons.star,
                          title: Platform.isIOS
                              ? 'App Store で評価する'
                              : 'ストアで評価する',
                          onTap: () {
                            Navigator.pop(context);
                            widget.model.requestReview();
                          },
                          showDivider: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _Section(
                      children: [
                        _Tile(
                          icon: CupertinoIcons.square_arrow_right,
                          title: 'ログアウト',
                          titleColor: const Color(0xFFFF3B30),
                          iconColor: const Color(0xFFFF3B30),
                          showChevron: false,
                          showDivider: false,
                          onTap: () async {
                            Navigator.pop(context);
                            final ok = await showAppConfirm(
                              context,
                              title: 'ログアウト',
                              message: 'ログアウトしますか？',
                              confirm: 'ログアウト',
                            );
                            if (!ok || !context.mounted) return;
                            await widget.onLogOut();
                          },
                        ),
                      ],
                    ),
                    if ((version ?? '').isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'バージョン $version',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: ProfileMenuDrawer._secondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _closeAndPush(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _switchAccount(
    BuildContext context,
    WidgetRef ref,
    SavedAccount account,
  ) async {
    if (account.uid == FirebaseAuth.instance.currentUser?.uid) return;
    if (account.isAnonymousPlaceholder && !account.canQuickSwitch) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('この匿名アカウントは切り替え設定が未完了です。利用中の端末でアカウントを再登録してください。'),
        ),
      );
      return;
    }
    if (!account.canQuickSwitch) {
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LoginPage(
            initialEmail: account.email,
            reauthForQuickSwitch: true,
          ),
        ),
      );
      return;
    }
    ref.read(accountSwitchInProgressProvider.notifier).set(true);
    Navigator.pop(context);
    try {
      await ref
          .read(accountSwitchServiceProvider)
          .switchToAccount(account, homeTabIndex: 3);
      await ref.read(savedAccountsProvider).reload();
    } on FirebaseAuthException catch (_) {
      ref.read(accountSwitchInProgressProvider.notifier).set(false);
      if (!context.mounted) return;
      if (account.isAnonymousPlaceholder) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('匿名アカウントの切り替えに失敗しました。Functions のデプロイを確認してください。'),
          ),
        );
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LoginPage(
            initialEmail: account.email,
            reauthForQuickSwitch: true,
          ),
        ),
      );
    } catch (e) {
      ref.read(accountSwitchInProgressProvider.notifier).set(false);
      if (!context.mounted) return;
      final message = account.isAnonymousPlaceholder
          ? '匿名アカウントの切り替えに失敗しました。'
          : '切り替えに失敗しました。パスワードを変更した場合は再度ログインしてください。';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openAddAccount(
    BuildContext context,
    WidgetRef ref,
    int count,
  ) async {
    if (count >= maxSavedAccounts) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('アカウントは最大$maxSavedAccounts件まで保存できます')),
      );
      return;
    }
    final ok = await _ensureCurrentAccountPasswordSaved(context, ref);
    if (!ok || !context.mounted) return;
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage(addingAccount: true)),
    );
  }

  /// 別アカウント追加前に、今のアカウントをワンタップ切替できるようパスワードを保存する。
  Future<bool> _ensureCurrentAccountPasswordSaved(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email?.trim();
    if (user == null) return false;
    if (user.isAnonymous) {
      await ref.read(savedAccountsProvider).persistAnonymous();
      return true;
    }
    if (email == null || email.isEmpty) return true;

    await ref.read(savedAccountsProvider).ensureCurrentListed();
    final current = ref
        .read(savedAccountsProvider)
        .accounts
        .where((a) => a.uid == user.uid)
        .firstOrNull;
    if (current != null && current.canQuickSwitch) return true;

    final password = await _promptPassword(
      context,
      title: '現在のアカウントを保存',
      message: '追加後に戻れるよう、いまのアカウントのパスワードを入力してください。',
    );
    if (password == null || password.isEmpty) return false;

    try {
      final cred = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);
      await ref
          .read(savedAccountsProvider)
          .syncAfterAuth(email: email, password: password);
      return true;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('パスワードが正しくないか、保存に失敗しました。')),
        );
      }
      return false;
    }
  }

  Future<String?> _promptPassword(
    BuildContext context, {
    required String title,
    required String message,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              autocorrect: false,
              style: kashideInputTextStyle(ctx),
              cursorColor: mainColor,
              decoration: const InputDecoration(labelText: 'パスワード'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result != true) return null;
    return controller.text;
  }

  Future<void> _removeAccount(
    BuildContext context,
    WidgetRef ref,
    SavedAccount account,
  ) async {
    final ok = await showAppConfirm(
      context,
      title: '端末から削除',
      message: '${account.label} をこの端末の一覧から削除します。Firebase のアカウント自体は削除されません。',
      confirm: '削除',
    );
    if (!ok || !context.mounted) return;

    final isCurrent = account.uid == FirebaseAuth.instance.currentUser?.uid;
    await ref.read(savedAccountsProvider).removeFromDevice(account.uid);
    if (isCurrent) {
      await FirebaseAuth.instance.signOut();
      refreshAfterAccountChange(ref);
      if (!context.mounted) return;
      Navigator.popUntil(context, ModalRoute.withName('/'));
    }
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.account,
    required this.title,
    required this.selected,
    required this.onTap,
    required this.onRemove,
    this.showDivider = true,
  });

  final SavedAccount account;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = normalizeNetworkImageUrl(account.iconUrl);
    final hasAvatar = avatarUrl != null;
    final primary = kashidePrimaryText(context);
    final secondary = kashideSecondaryText(context);
    final divider = Theme.of(context).dividerColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onRemove,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: kashideAvatarPlaceholderFill(context),
                    backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
                    child: hasAvatar
                        ? null
                        : Icon(
                            CupertinoIcons.person_fill,
                            size: 16,
                            color: secondary,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: primary,
                          ),
                        ),
                        if (!account.isAnonymousPlaceholder &&
                            account.displayName != null &&
                            account.displayName!.isNotEmpty)
                          Text(
                            account.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: 22,
                      color: Color(0xFFFF749E),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 0.5, indent: 52, color: divider),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = isDark ? Colors.white : ProfileMenuDrawer._label;
    final secondary = isDark
        ? const Color(0xFFAEAEB2)
        : ProfileMenuDrawer._secondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 22, color: secondary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: label,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: secondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: const Color(0xFFFF749E),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.titleColor,
    this.iconColor,
    this.showChevron = true,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? titleColor;
  final Color? iconColor;
  final bool showChevron;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final resolvedTitle = titleColor ?? kashidePrimaryText(context);
    final resolvedIcon = iconColor ?? kashideSecondaryText(context);
    final divider = Theme.of(context).dividerColor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: showDivider
                ? null
                : const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: resolvedIcon),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: resolvedTitle,
                      ),
                    ),
                  ),
                  if (showChevron)
                    Icon(
                      CupertinoIcons.chevron_forward,
                      size: 18,
                      color: kashideToolbarIcon(context, muted: true),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 0.5, indent: 52, color: divider),
      ],
    );
  }
}
