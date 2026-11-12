import 'package:flutter/material.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';

/// プレイリストへ曲を追加したら `true`。
Future<bool> showPlaylistPickerSheet(
  BuildContext context, {
  required List<dynamic> playlists,
  required Future<void> Function(String playlistId) onSelect,
  required Future<void> Function(String name) onCreate,
}) async {
  final added = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kashideSheetHandle(sheetContext),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'プレイリストに追加',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: kashidePrimaryText(sheetContext),
                ),
              ),
              const SizedBox(height: 16),
              if (playlists.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'プレイリストがありません',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kashideSecondaryText(sheetContext)),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Theme.of(sheetContext).dividerColor),
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      final name = playlist['playlistName'] as String? ?? '';
                      final id = playlist['id'] as String? ?? '';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.queue_music, color: kashidePrimaryText(sheetContext)),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: kashidePrimaryText(sheetContext),
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right, color: kashideSecondaryText(sheetContext)),
                        onTap: () async {
                          await onSelect(id);
                          if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                        },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kashidePrimaryText(sheetContext),
                  side: BorderSide(color: Theme.of(sheetContext).dividerColor),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  if (!context.mounted) return;
                  final name = await _askNewPlaylistName(context);
                  if (name != null && name.isNotEmpty) {
                    await onCreate(name);
                  }
                },
                child: const Text('新しいプレイリストを作る', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
    },
  );
  return added ?? false;
}

Future<String?> _askNewPlaylistName(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => const _NewPlaylistNameDialog(),
  );
}

class _NewPlaylistNameDialog extends StatefulWidget {
  const _NewPlaylistNameDialog();

  @override
  State<_NewPlaylistNameDialog> createState() => _NewPlaylistNameDialogState();
}

class _NewPlaylistNameDialogState extends State<_NewPlaylistNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'プレイリスト名',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: kashidePrimaryText(context),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              style: kashideInputTextStyle(context),
              cursorColor: Theme.of(context).colorScheme.primary,
              decoration: InputDecoration(
                hintText: 'お気に入りの曲',
                hintStyle: TextStyle(color: kashideSecondaryText(context)),
                filled: true,
                fillColor: kashideSearchFieldFill(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onSubmitted: (value) => Navigator.pop(context, value.trim()),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('キャンセル', style: TextStyle(color: kashideSecondaryText(context))),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, _controller.text.trim()),
                    child: Text(
                      '作る',
                      style: TextStyle(
                        color: kashidePrimaryText(context),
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
    );
  }
}
