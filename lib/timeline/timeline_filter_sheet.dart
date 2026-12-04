import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/timeline/timeline_filter.dart';

Future<TimelineFilterState?> showTimelineFilterSheet(
  BuildContext context, {
  required TimelineFilterState initial,
  required Set<String> availableGenres,
}) {
  return showModalBottomSheet<TimelineFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _TimelineFilterSheet(
      initial: initial,
      availableGenres: availableGenres,
    ),
  );
}

class _TimelineFilterSheet extends StatefulWidget {
  const _TimelineFilterSheet({
    required this.initial,
    required this.availableGenres,
  });

  final TimelineFilterState initial;
  final Set<String> availableGenres;

  @override
  State<_TimelineFilterSheet> createState() => _TimelineFilterSheetState();
}

class _TimelineFilterSheetState extends State<_TimelineFilterSheet> {
  late Set<String> _genres = Set<String>.from(widget.initial.genres);
  late TimelineCommentFilter _comments = widget.initial.commentFilter;
  late TimelineTriFilter _youtube = widget.initial.youtubeFilter;
  late TimelineTriFilter _explanation = widget.initial.explanationFilter;
  var _showAllGenres = false;

  /// 折りたたみ時に見せる件数（だいたい2行）。
  static const _collapsedGenreVisibleCount = 6;

  TimelineFilterState get _draft => TimelineFilterState(
    genres: _genres,
    commentFilter: _comments,
    youtubeFilter: _youtube,
    explanationFilter: _explanation,
    songArtist: widget.initial.songArtist,
    songTitle: widget.initial.songTitle,
  );

  List<String> get _orderedGenres {
    final sorted = widget.availableGenres.toList()..sort();
    return [
      for (final g in sorted)
        if (_genres.contains(g)) g,
      for (final g in sorted)
        if (!_genres.contains(g)) g,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final genres = _orderedGenres;
    final canCollapseGenres = genres.length > _collapsedGenreVisibleCount;
    final visibleGenres = _showAllGenres || !canCollapseGenres
        ? genres
        : genres.take(_collapsedGenreVisibleCount).toList();
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: kashideSheetHandle(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '絞り込み',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () =>
                              Navigator.pop(context, TimelineFilterState.empty),
                          child: const Text(
                            'クリア',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: mainColor,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context, _draft),
                          child: const Text(
                            '適用',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionTitle('ジャンル'),
                    const SizedBox(height: 8),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final genre in visibleGenres)
                            FilterChip(
                              label: Text(
                                genre,
                                style: TextStyle(
                                  color: _genres.contains(genre)
                                      ? mainColor
                                      : kashidePrimaryText(context),
                                ),
                              ),
                              backgroundColor: kashideChipUnselectedFill(
                                context,
                              ),
                              selected: _genres.contains(genre),
                              selectedColor: mainColor.withValues(alpha: 0.28),
                              checkmarkColor: mainColor,
                              side: BorderSide(
                                color: Theme.of(context).dividerColor,
                              ),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _genres.add(genre);
                                  } else {
                                    _genres.remove(genre);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ),
                    if (canCollapseGenres)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              setState(() => _showAllGenres = !_showAllGenres),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _showAllGenres ? '閉じる' : '残りを表示',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: mainColor,
                                ),
                              ),
                              Icon(
                                _showAllGenres
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                size: 20,
                                color: mainColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    const _SectionTitle('コメント'),
                    const SizedBox(height: 8),
                    _SegmentRow<TimelineCommentFilter>(
                      values: TimelineCommentFilter.values,
                      selected: _comments,
                      label: (v) => switch (v) {
                        TimelineCommentFilter.all => 'すべて',
                        TimelineCommentFilter.withComments => 'あり',
                        TimelineCommentFilter.withoutComments => 'なし',
                      },
                      onChanged: (v) => setState(() => _comments = v),
                    ),
                    const SizedBox(height: 16),
                    const _SectionTitle('再生リンク'),
                    const SizedBox(height: 8),
                    _SegmentRow<TimelineTriFilter>(
                      values: TimelineTriFilter.values,
                      selected: _youtube,
                      label: (v) => switch (v) {
                        TimelineTriFilter.all => 'すべて',
                        TimelineTriFilter.yes => 'あり',
                        TimelineTriFilter.no => 'なし',
                      },
                      onChanged: (v) => setState(() => _youtube = v),
                    ),
                    const SizedBox(height: 16),
                    const _SectionTitle('ひとこと'),
                    const SizedBox(height: 8),
                    _SegmentRow<TimelineTriFilter>(
                      values: TimelineTriFilter.values,
                      selected: _explanation,
                      label: (v) => switch (v) {
                        TimelineTriFilter.all => 'すべて',
                        TimelineTriFilter.yes => 'あり',
                        TimelineTriFilter.no => 'なし',
                      },
                      onChanged: (v) => setState(() => _explanation = v),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _SegmentRow<T> extends StatelessWidget {
  const _SegmentRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: kashideSegmentTrackFill(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected == value
                        ? kashideSegmentSelectedFill(context)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: selected == value
                        ? const [
                            BoxShadow(color: Color(0x14000000), blurRadius: 4),
                          ]
                        : null,
                  ),
                  child: Text(
                    label(value),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected == value
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: selected == value
                          ? mainColor
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
