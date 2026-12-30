import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/screen_top.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_repository.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/providers.dart';

class DailyLyricAdminPage extends ConsumerStatefulWidget {
  const DailyLyricAdminPage({super.key});

  @override
  ConsumerState<DailyLyricAdminPage> createState() => _DailyLyricAdminPageState();
}

class _DailyLyricAdminPageState extends ConsumerState<DailyLyricAdminPage> {
  final _repository = DailyLyricRepository();
  final _search = TextEditingController();
  late String _dateId;
  var _loading = true;
  var _savingId = '';
  String? _selectedPostId;
  String? _error;
  List<Post> _posts = const [];

  @override
  void initState() {
    super.initState();
    _dateId = dailyLyricIdFor(DateTime.now());
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await _repository.recentPosts();
      final entry = await _repository.fetchById(
        _dateId,
        now: DateTime.now().add(const Duration(days: 8)),
      );
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _selectedPostId = entry?.postId;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '歌詞を読み込めませんでした';
      });
    }
  }

  Future<void> _assign(Post post) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _savingId.isNotEmpty) return;
    setState(() => _savingId = post.id);
    try {
      await _repository.assign(dateId: _dateId, postId: post.id, updatedBy: uid);
      if (_dateId == dailyLyricIdFor(DateTime.now())) {
        await ref.read(dailyLyricTodayProvider).load();
      }
      if (!mounted) return;
      setState(() {
        _selectedPostId = post.id;
        _savingId = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${formatDailyLyricDate(_dateId)}の歌詞にしました')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingId = '');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存できませんでした。管理者アカウントでログインしているか確認してください')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = _posts.where((post) {
      if (query.isEmpty) return true;
      final haystack = '${post.singName}\n${post.artist}\n${post.text}'.toLowerCase();
      return haystack.contains(query);
    }).toList();
    final dates = [
      for (var offset = 0; offset < 7; offset++)
        dailyLyricIdFor(DateTime.now().add(Duration(days: offset))),
    ];

    return Scaffold(
      body: Column(
        children: [
          const ScreenTop(title: '今日の歌詞を選ぶ'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              '選ばない日は、正午に投稿から自動で1件選ばれ、通知されます。',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: dates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final dateId = dates[index];
                final selected = dateId == _dateId;
                final label = index == 0
                    ? '今日'
                    : index == 1
                    ? '明日'
                    : formatDailyLyricDate(dateId).split(' ').first;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _dateId = dateId);
                    _load();
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '曲名・歌手・歌詞で探す',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(child: _body(visible)),
        ],
      ),
    );
  }

  Widget _body(List<Post> visible) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: mainColor));
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    if (visible.isEmpty) {
      return const Center(child: Text('該当する投稿がありません'));
    }
    return ListView.separated(
      itemCount: visible.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: Theme.of(context).dividerColor),
      itemBuilder: (context, index) {
        final post = visible[index];
        final selected = post.id == _selectedPostId;
        final line = post.text
            .split('\n')
            .map((row) => row.trim())
            .firstWhere((row) => row.isNotEmpty, orElse: () => '');
        final song = post.singName.trim().isEmpty ? '無題' : post.singName.trim();
        return ListTile(
          selected: selected,
          title: Text('$song  /  ${post.artist}', maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(line, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: _savingId == post.id
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: mainColor),
                )
              : Icon(selected ? Icons.check_circle : Icons.circle_outlined, color: selected ? mainColor : null),
          onTap: () => _assign(post),
        );
      },
    );
  }
}
