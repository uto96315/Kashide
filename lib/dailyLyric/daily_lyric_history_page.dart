import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/screen_top.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_page.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric_repository.dart';
import 'package:str_gram_beta/domain/post_domain.dart';

class DailyLyricHistoryPage extends StatefulWidget {
  const DailyLyricHistoryPage({super.key});

  @override
  State<DailyLyricHistoryPage> createState() => _DailyLyricHistoryPageState();
}

class _DailyLyricHistoryPageState extends State<DailyLyricHistoryPage> {
  late final Future<List<({DailyLyricEntry entry, Post? post})>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<({DailyLyricEntry entry, Post? post})>> _load() async {
    final repository = DailyLyricRepository();
    final entries = await repository.fetchHistory();
    final posts = await Future.wait(
      entries.map((entry) => repository.fetchPost(entry.postId)),
    );
    return [
      for (var i = 0; i < entries.length; i++)
        (entry: entries[i], post: posts[i]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const ScreenTop(title: '過去の歌詞'),
          Expanded(
            child: FutureBuilder<List<({DailyLyricEntry entry, Post? post})>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: mainColor),
                  );
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('過去の歌詞を読み込めませんでした'));
                }
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const Center(child: Text('まだ歌詞がありません'));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: Theme.of(context).dividerColor,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final post = item.post;
                    final title = post == null || post.singName.trim().isEmpty
                        ? '歌詞を開けませんでした'
                        : post.singName.trim();
                    final artist = post?.artist.trim() ?? '';
                    final line = post == null
                        ? ''
                        : post.text
                              .split('\n')
                              .map((row) => row.trim())
                              .firstWhere(
                                (row) => row.isNotEmpty,
                                orElse: () => '',
                              );
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      title: Text(
                        formatDailyLyricDate(item.entry.id),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (line.isNotEmpty)
                            Text(
                              line,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: dailyLyricSerif.copyWith(
                                fontSize: 16,
                                height: 1.6,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            artist.isEmpty ? title : '$title  /  $artist',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      onTap: post == null
                          ? null
                          : () {
                              Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DailyLyricPage(
                                    dateId: item.entry.id,
                                    analyticsSource: 'history',
                                    initialBackgroundKey:
                                        item.entry.backgroundKey,
                                  ),
                                ),
                              );
                            },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
