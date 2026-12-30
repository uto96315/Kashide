import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/auth/anonymous_user.dart';
import 'package:str_gram_beta/auth/link_email_account_page.dart';
import 'package:str_gram_beta/auth/saved_account.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/screen_top.dart';
import 'package:str_gram_beta/common/app_dialog.dart';
import 'package:str_gram_beta/common/empty_state.dart';
import 'package:str_gram_beta/common/lyric_post_card.dart';
import 'package:str_gram_beta/liked/liked_posts_page.dart';
import 'package:str_gram_beta/playlist/playlist_page.dart';
import 'package:str_gram_beta/mypage/my_model.dart';
import 'package:str_gram_beta/mypage/profile_menu_drawer.dart';
import 'package:str_gram_beta/auth/user_session_refresh.dart';
import 'package:str_gram_beta/providers.dart';
import '../editPost/edit_post_page.dart';

class MyPage extends ConsumerStatefulWidget {
  const MyPage({super.key});

  @override
  ConsumerState<MyPage> createState() => _MyPageState();
}

String _myPageDisplayName({
  required MyModel model,
  required List<SavedAccount> savedAccounts,
  required bool savedReady,
  required bool isAnonymous,
  required String? currentUid,
}) {
  if (model.userName == null) return '読み込み中...';
  if (isAnonymous && savedReady && currentUid != null) {
    final account = savedAccounts.where((a) => a.uid == currentUid).firstOrNull;
    if (account != null) {
      return SavedAccount.listLabel(savedAccounts, account);
    }
  }
  return displayUserName(model.userName);
}

class _MyPageState extends ConsumerState<MyPage> {
  final _scrollController = ScrollController();
  final _postsSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(savedAccountsProvider).ensureCurrentListed();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToPosts() {
    final target = _postsSectionKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = ref.watch(firebaseAuthUserProvider).asData?.value ??
        FirebaseAuth.instance.currentUser;
    final model = ref.watch(myPageProvider);
    final savedAccounts = ref.watch(savedAccountsProvider);
    final playlistModel = ref.watch(playlistProvider);
    final playlistCount = playlistModel.ready ? '${playlistModel.playlists.length}' : '—';
    final currentUid = authUser?.uid;
    final isAnonymous = authUser?.isAnonymous ?? false;

    if (currentUid != null && model.uid != null && model.uid != currentUid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(myPageProvider);
      });
    }
    final displayName = _myPageDisplayName(
      model: model,
      savedAccounts: savedAccounts.accounts,
      savedReady: savedAccounts.ready,
      isAnonymous: isAnonymous,
      currentUid: currentUid,
    );
    final hasAvatar =
        model.userImageURL != null && model.userImageURL != '' && model.userImageURL != 'null';
    final postCount = model.postsReady ? '${model.userPostsList.length}' : '—';
    final likedCount = model.likedCountReady ? '${model.likedPostsCount}' : '—';

    final primary = kashidePrimaryText(context);
    final secondary = kashideSecondaryText(context);

    return Scaffold(
      key: model.sidebarKey,
      backgroundColor: kashideGroupedBackground(context),
      endDrawer: ProfileMenuDrawer(
        model: model,
        onLogOut: () async {
          await model.logOut();
          refreshAfterAccountChange(ref);
          if (!context.mounted) return;
          Navigator.popUntil(context, ModalRoute.withName('/'));
        },
      ),
      body: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: ColoredBox(
                color: kashidePostCardBackground(context),
                child: SafeArea(
                  bottom: false,
                  child: Column(
                  children: [
                    SizedBox(
                      height: 44,
                      child: Row(
                        children: [
                          if (Navigator.of(context).canPop())
                            const AppBackButton()
                          else
                            const SizedBox(width: 8),
                          const Spacer(),
                          IconButton(
                            onPressed: () => model.sidebarKey.currentState?.openEndDrawer(),
                            icon: Icon(CupertinoIcons.bars, size: 24, color: primary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: kashideAvatarPlaceholderFill(context),
                      backgroundImage: hasAvatar ? NetworkImage(model.userImageURL!) : null,
                      child: hasAvatar
                          ? null
                          : Icon(CupertinoIcons.person_fill, size: 40, color: secondary),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: primary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (isAnonymous) ...[
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Material(
                          color: kashideSoftPinkSurface(context),
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const LinkEmailAccountPage()),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'メールアドレスを登録',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: primary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'データを残して別の端末でも使えます',
                                          style: TextStyle(fontSize: 12, color: secondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(CupertinoIcons.chevron_right, size: 18, color: mainColor),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if ((model.userIntroduction ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          model.userIntroduction!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, height: 1.45, color: secondary),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _ProfileStatsBar(
                        postCount: postCount,
                        likedCount: likedCount,
                        playlistCount: playlistCount,
                        onPosts: _scrollToPosts,
                        onLiked: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LikedPostsPage()),
                          );
                        },
                        onPlaylists: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PlaylistPage()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Divider(height: 1, thickness: 0.5, color: Theme.of(context).dividerColor),
                  ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              key: _postsSectionKey,
              child: const SizedBox.shrink(),
            ),
            if (!model.postsReady)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator(color: mainColor)),
              )
            else if (model.userPostsList.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(icon: Icons.edit_outlined, message: 'まだ投稿がありません'),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final post = model.userPostsList[index];
                    return LyricPostCard(
                      post: post,
                      showAuthor: false,
                      menuItems: const [
                        PopupMenuItem(value: 'edit', child: Text('編集する')),
                        PopupMenuItem(value: 'delete', child: Text('削除する')),
                      ],
                      onMenu: (value) async {
                        if (value == 'delete') {
                          final shouldDelete = await showAppConfirm(
                            context,
                            title: '投稿を削除',
                            message: 'この投稿を削除しますか？',
                            confirm: '削除する',
                            destructive: true,
                          );
                          if (shouldDelete) await model.deletePosts(post.id);
                        } else if (value == 'edit') {
                          if (!context.mounted) return;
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
                      },
                    );
                  },
                  childCount: model.userPostsList.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
    );
  }
}

class _ProfileStatsBar extends StatelessWidget {
  const _ProfileStatsBar({
    required this.postCount,
    required this.likedCount,
    required this.playlistCount,
    required this.onPosts,
    required this.onLiked,
    required this.onPlaylists,
  });

  final String postCount;
  final String likedCount;
  final String playlistCount;
  final VoidCallback onPosts;
  final VoidCallback onLiked;
  final VoidCallback onPlaylists;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).dividerColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: kashideSegmentTrackFill(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _ProfileStatCell(
                value: postCount,
                label: '投稿',
                hint: '一覧へ',
                onTap: onPosts,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: border),
            Expanded(
              child: _ProfileStatCell(
                value: likedCount,
                label: 'いいね',
                hint: '見る',
                onTap: onLiked,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: border),
            Expanded(
              child: _ProfileStatCell(
                value: playlistCount,
                label: 'プレイリスト',
                hint: '見る',
                onTap: onPlaylists,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStatCell extends StatelessWidget {
  const _ProfileStatCell({
    required this.value,
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final String value;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: mainColor.withValues(alpha: 0.08),
        highlightColor: mainColor.withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: kashidePrimaryText(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: kashideSecondaryText(context),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: mainColor,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: mainColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
