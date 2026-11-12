import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/providers.dart';
import '../../domain/comment_domain.dart';

class CommentArea extends ConsumerWidget {
  const CommentArea(this.id, this.commentsList, {super.key});

  final String id;
  final List<CommentDomain> commentsList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(postDetailProvider(id));
    final primary = kashidePrimaryText(context);
    final secondary = kashideSecondaryText(context);
    if (commentsList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'まだコメントはありません',
          textAlign: TextAlign.center,
          style: TextStyle(color: secondary),
        ),
      );
    }
    return Column(
      children: commentsList.map((comment) {
        final hasImage = comment.commenterImageUrl.isNotEmpty && comment.commenterImageUrl != 'null';
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: kashidePostCardBackground(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: kashideAvatarPlaceholderFill(context),
                    backgroundImage: hasImage ? NetworkImage(comment.commenterImageUrl) : null,
                    child: hasImage ? null : Icon(Icons.person, size: 16, color: secondary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                comment.commenterName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                            Text(comment.commentedAt, style: TextStyle(fontSize: 12, color: secondary)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          comment.comment,
                          style: TextStyle(fontSize: 14, height: 1.45, color: primary),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    icon: Icon(Icons.more_horiz, size: 18, color: secondary),
                    onSelected: (value) async {
                      if (value == 'delete') {
                        final ok = await model.deleteComment(id, comment.id);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('コメントを削除できませんでした')),
                          );
                        }
                      } else if (value == 'report') {
                        await model.reportComment(id, comment.id, comment.comment);
                      }
                    },
                    itemBuilder: (_) => comment.commenterId == model.uid
                        ? const [PopupMenuItem(value: 'delete', child: Text('削除する'))]
                        : const [PopupMenuItem(value: 'report', child: Text('報告する'))],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
