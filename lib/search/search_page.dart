import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/search/search_history.dart';
import 'package:str_gram_beta/search/search_model.dart';
import 'package:str_gram_beta/search/search_genre_tile.dart';
import 'package:str_gram_beta/searchResult/searchResult_page.dart';

import '../genre/genre_page.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const _horizontal = 20.0;

  final _focusNode = FocusNode();
  var _fieldFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_fieldFocused == _focusNode.hasFocus) return;
    setState(() => _fieldFocused = _focusNode.hasFocus);
  }

  Future<void> _submitSearch(SearchModel model, String raw) async {
    final query = raw.trim();
    if (query.isEmpty) return;
    await model.rememberSearch(query);
    if (!mounted) return;
    _focusNode.unfocus();
    ref
        .read(appAnalyticsProvider)
        .logSearchSubmitted(queryLength: query.characters.length);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultPage(query, mainColor),
      ),
    );
    model.searchTextController.clear();
    model.onSearchFieldChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(searchProvider);
    final history = SearchHistory.matching(
      model.searchHistory,
      model.searchTextController.text,
    );
    final showHistory = _fieldFocused && history.isNotEmpty;
    return GestureDetector(
      onTap: () => _focusNode.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: kashideGroupedBackground(context),
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _horizontal,
                    12,
                    _horizontal,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SearchField(
                        controller: model.searchTextController,
                        focusNode: _focusNode,
                        onChanged: model.onSearchFieldChanged,
                        onSubmit: (text) => _submitSearch(model, text),
                      ),
                      const SizedBox(height: 24),
                      if (showHistory)
                        _SearchHistoryHeader(onClear: model.clearSearchHistory)
                      else
                        Text(
                          'ジャンルから探す',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              if (showHistory)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    _horizontal,
                    0,
                    _horizontal,
                    24,
                  ),
                  sliver: SliverList.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: Theme.of(context).dividerColor,
                    ),
                    itemBuilder: (context, index) {
                      final query = history[index];
                      return _SearchHistoryTile(
                        query: query,
                        onTap: () => _submitSearch(model, query),
                        onRemove: () => model.removeSearchHistory(query),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    _horizontal,
                    0,
                    _horizontal,
                    24,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.65,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final genre = model.defaultGenresList[index];
                      return SearchGenreTile(
                        genre: genre,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GenrePage(genre, 'genre'),
                            ),
                          );
                        },
                      );
                    }, childCount: model.defaultGenresList.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchHistoryHeader extends StatelessWidget {
  const _SearchHistoryHeader({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '最近の検索',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        TextButton(onPressed: onClear, child: const Text('消去')),
      ],
    );
  }
}

class _SearchHistoryTile extends StatelessWidget {
  const _SearchHistoryTile({
    required this.query,
    required this.onTap,
    required this.onRemove,
  });

  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.history_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: Text(query, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: '履歴から削除',
        onPressed: onRemove,
        icon: Icon(
          Icons.close_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.isNotEmpty;
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: '歌詞・曲名・アーティスト',
        hintStyle: TextStyle(
          fontSize: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        filled: true,
        fillColor: kashideSearchFieldFill(context),
        prefixIcon: Icon(
          CupertinoIcons.search,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        suffixIcon: hasText
            ? IconButton(
                icon: Icon(
                  CupertinoIcons.clear_circled_solid,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                onPressed: () {
                  widget.controller.clear();
                  widget.onChanged('');
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        isDense: true,
      ),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmit,
    );
  }
}
