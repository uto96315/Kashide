import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:str_gram_beta/auth/saved_account.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/network_image_utils.dart';
import 'package:str_gram_beta/common/primary_button.dart';
import 'package:str_gram_beta/providers.dart';

class TopPage extends ConsumerWidget {
  const TopPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(topProvider);
    final saved = ref.watch(savedAccountsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: kashideAuthScaffoldBackground(context),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    kashideAuthScaffoldBackground(context),
                    kashideSoftPinkSurface(context),
                  ]
                : [Colors.white, const Color(0xFFFFF3F6)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              children: [
                const Spacer(),
                SizedBox(
                  width: MediaQuery.sizeOf(context).width * 0.52,
                  child: Image.asset(
                    'images/splash_new.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '気に入った歌詞から、曲に出会う',
                  style: TextStyle(
                    fontSize: 15,
                    color: kashideSecondaryText(context),
                  ),
                ),
                if (saved.ready && saved.accounts.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '保存済みアカウント',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kashideSecondaryText(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...saved.accounts.map(
                    (account) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SavedAccountChip(
                        label: SavedAccount.listLabel(saved.accounts, account),
                        iconUrl: account.iconUrl,
                        onTap: () => _signInSaved(context, ref, account.uid),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                PrimaryButton(
                  label: 'はじめる',
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _signInSaved(
    BuildContext context,
    WidgetRef ref,
    String uid,
  ) async {
    final account = ref
        .read(savedAccountsProvider)
        .accounts
        .where((a) => a.uid == uid)
        .firstOrNull;
    if (account == null) return;
    try {
      await ref.read(accountSwitchServiceProvider).switchToAccount(account);
      await ref.read(savedAccountsProvider).reload();
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'ログインに失敗しました。通常のログインからやり直してください。')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ログインに失敗しました: $e')));
    }
  }
}

class _SavedAccountChip extends StatelessWidget {
  const _SavedAccountChip({
    required this.label,
    required this.iconUrl,
    required this.onTap,
  });

  final String label;
  final String? iconUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = normalizeNetworkImageUrl(iconUrl);
    final hasAvatar = avatarUrl != null;
    return Material(
      color: kashidePostCardBackground(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: kashideAvatarPlaceholderFill(context),
                backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
                child: hasAvatar
                    ? null
                    : Icon(
                        CupertinoIcons.person_fill,
                        size: 18,
                        color: kashideSecondaryText(context),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: kashidePrimaryText(context),
                  ),
                ),
              ),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 18,
                color: kashideToolbarIcon(context, muted: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
