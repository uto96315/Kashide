

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/primary_button.dart';
import 'package:str_gram_beta/common/screen_top.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/song/song_pick_page.dart';
import 'package:str_gram_beta/song/song_quote.dart';

class EditPostPage extends ConsumerWidget {
  const EditPostPage(
      this.postId,
      this.defaultText,
      this.defaultSingerName,
      this.defaultSingName,
      this.defaultGenreList,
      this.explanation,
      this.youtubeLink,
      {super.key, this.textSegments = const []});

  final String postId;
  final String explanation;
  final String defaultText;
  final String defaultSingerName;
  final String defaultSingName;
  final String youtubeLink;
  final List defaultGenreList;
  final List<String> textSegments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(editPostProvider(EditPostArgs(
      postId: postId,
      defaultText: defaultText,
      defaultSingerName: defaultSingerName,
      defaultSingName: defaultSingName,
      defaultGenreList: defaultGenreList,
      explanation: explanation,
      youtubeLink: youtubeLink,
      textSegments: textSegments,
    )));
    return Scaffold(
        backgroundColor: kashideFormScaffoldBackground(context),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PrimaryButton(
              label: model.updating ? '更新しています…' : '編集完了',
              onPressed: model.canPush && !model.updating
                  ? () async {
                      try {
                        await model.updatePost();
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('更新できませんでした。もう一度お試しください。')),
                        );
                        return;
                      }
                      if (!context.mounted) return;
                      await ref.read(timelineProvider).getFirstPostData();
                      ref.invalidate(myPageProvider);
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context);
                      messenger.showSnackBar(const SnackBar(content: Text('更新しました')));
                    }
                  : null,
            ),
          ),
        ),
        body: SingleChildScrollView(
          child: Center(
            child: Column(
                children: [
                  const ScreenTop(),

                  // 好きな理由記入欄
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: TextField(
                      controller: model.explanationController,
                      maxLines: null,
                      maxLength: 300,
                      style: kashideInputTextStyle(context),
                      cursorColor: mainColor,
                      decoration: const InputDecoration(
                        labelText: "この曲への思い（任意）",
                      ),
                      onChanged: (text) {
                        model.setExplanation(text);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      final quote = await Navigator.push<SongQuote>(
                        context,
                        MaterialPageRoute(builder: (_) => const SongPickPage()),
                      );
                      if (quote != null) model.applyQuote(quote);
                    },
                    icon: Icon(Icons.library_music, color: kashideSecondaryText(context)),
                    label: Text(
                      '曲と歌詞の範囲を選び直す',
                      style: TextStyle(color: kashidePrimaryText(context)),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 歌詞
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: TextField(
                      controller: model.postLyricsController,
                      maxLines: null,
                      maxLength: 300,
                      style: kashideInputTextStyle(context),
                      cursorColor: mainColor,
                      decoration: InputDecoration(
                        labelText: "心に響いた歌詞を入力しましょう(必須)",
                        suffixIcon: IconButton(
                          onPressed: () {
                            model.pasteText(model.postLyricsController);
                          },
                          icon: Icon(Icons.paste, color: kashideSecondaryText(context)),
                        ),
                      ),
                      onChanged: (text) {
                        model.setLyrics(text);
                      },
                    ),
                  ),
                  const SizedBox(height: 15),

                  // 歌手名入力欄
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: TextField(
                      controller: model.postSingerController,
                      maxLength: 50,
                      style: kashideInputTextStyle(context),
                      cursorColor: mainColor,
                      decoration: InputDecoration(
                        labelText: "歌手名(任意)",
                        suffixIcon: IconButton(
                          onPressed: () {
                            model.pasteText(model.postSingerController);
                          },
                          icon: Icon(Icons.paste, color: kashideSecondaryText(context)),
                        ),
                      ),
                      onChanged: (text) {
                        model.setSinger(text);
                      },
                    ),
                  ),

                  const SizedBox(height: 15),

                  // 曲名入力欄
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: TextField(
                      controller: model.postSingNameController,
                      maxLength: 50,
                      style: kashideInputTextStyle(context),
                      cursorColor: mainColor,
                      decoration: InputDecoration(
                        labelText: "曲名(任意)",
                        suffixIcon: IconButton(
                          onPressed: () {
                            model.pasteText(model.postSingNameController);
                          },
                          icon: Icon(Icons.paste, color: kashideSecondaryText(context)),
                        ),
                      ),
                      onChanged: (text) {
                        model.setSing(text);
                      },
                    ),
                  ),
                  const SizedBox(height: 15),


                  // Youtubeなどのリンクを貼る
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: TextField(
                      controller: model.youtubeLinkController,
                      maxLines: 1,
                      maxLength: 200,
                      style: kashideInputTextStyle(context),
                      cursorColor: mainColor,
                      decoration: InputDecoration(
                        labelText: "Youtubeリンク",
                        suffixIcon: IconButton(
                          onPressed: () {
                            model.pasteText(model.youtubeLinkController);
                          },
                          icon: Icon(Icons.paste, color: kashideSecondaryText(context)),
                        ),
                      ),
                      onChanged: (text){
                        model.setYoutubeLink(text);
                      },
                    ),
                  ),
                  const SizedBox(height: 15),


                  // デフォルトジャンルリスト
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: Row(
                      children: [
                        Text(
                          'ジャンル(タップで選択)',
                          style: TextStyle(fontSize: 17, color: kashideSecondaryText(context)),
                        ),
                        const SizedBox(width: 10),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: Row(
                      children: [
                        Text(
                          '※最大三つまで',
                          style: TextStyle(fontSize: 12, color: kashideSecondaryText(context)),
                        ),
                        const SizedBox(width: 10),
                      ],
                    ),
                  ),
                  const SizedBox( height: 20 ),

                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: Wrap(
                      runSpacing: 15,
                      spacing: 10,
                      children: [
                        for(final genre in model.defaultGenresList)
                          InkWell(
                            onTap: (){
                              if(model.selectedGenreList.contains(genre)) {
                                model.deleteGenre(genre);
                                return;
                              }
                              model.setGenre(genre);
                            },
                            child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 15, vertical: 8),
                                decoration: BoxDecoration(
                                    borderRadius: const BorderRadius.all(Radius.circular(32)),
                                    border: Border.all(
                                      width: 2,
                                      color: model.selectedGenreList.contains(genre)
                                          ? mainColor
                                          : kashideChipBorder(context),
                                    ),
                                    color: model.selectedGenreList.contains(genre)
                                        ? kashideChipSelectedFill(context)
                                        : kashideChipUnselectedFill(context)),
                                child: RichText(
                                  text: TextSpan(children: [
                                    TextSpan(
                                        text: genre,
                                        style: TextStyle(
                                          color: model.selectedGenreList.contains(genre)
                                              ? mainColor
                                              : kashidePrimaryText(context),
                                        )
                                    ),
                                  ]),
                                )),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox( height: 30 ),

                  // ジャンル追加欄
                  SizedBox(
                    width: MediaQuery.of(context).size.width*0.8,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: model.genreController,
                            enabled: model.genreMaxLength,
                            maxLength: 15,
                            textInputAction: TextInputAction.done,
                            style: kashideInputTextStyle(context),
                            cursorColor: mainColor,
                            decoration: const InputDecoration(
                              labelText: "ジャンルを追加する",
                              hintText: "追加を押すか、完了で追加できます",
                            ),
                            onFieldSubmitted: (text) {
                              model.setGenre(text);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: model.genreMaxLength
                              ? () => model.setGenre(model.genreController.text)
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('追加'),
                          style: FilledButton.styleFrom(
                            foregroundColor: mainColor,
                            backgroundColor: kashideChipSelectedFill(context),
                            minimumSize: const Size(76, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
          ),
        ),
      );
  }
}