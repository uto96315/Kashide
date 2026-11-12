import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/network_image_utils.dart';
import 'package:str_gram_beta/common/screen_top.dart';
import 'package:str_gram_beta/providers.dart';

class EditUserDetailsPage extends ConsumerWidget {
  const EditUserDetailsPage(this.userName, this.userAge, this.userIntroduction,
      this.userGender, this.userFavorite, this.userImageUrl,
      {super.key});

  final String userName;
  final String userAge;
  final String userIntroduction;
  final String userGender;
  final List<dynamic> userFavorite;
  final String userImageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(editUserDetailsProvider(EditUserArgs(
      userName: userName,
      userIntroduction: userIntroduction,
      userGender: userGender,
      userAge: userAge,
      userFavorite: userFavorite,
      userImageUrl: userImageUrl,
    )));
    return GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Scaffold(
          backgroundColor: kashideFormScaffoldBackground(context),
          body: Column(
            children: [
              ScreenTop(
                title: 'アカウント編集',
                trailing: TextButton(
                  onPressed: model.canPush
                      ? () async {
                          model.startLoading();
                          try {
                            await model.updateUserData();
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          } finally {
                            model.endLoading();
                          }
                        }
                      : null,
                  child: const Text('編集完了'),
                ),
              ),
              Expanded(
                child: Center(
            child: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 30),

                      GestureDetector(
                        onTap: () async {
                          await model.pickImage();
                        },

                        // アイコン画像
                        child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              border: Border.all(color: Theme.of(context).dividerColor),
                              borderRadius: BorderRadius.circular(100),
                              color: kashideAvatarPlaceholderFill(context),
                              image: model.imageFile != null
                                  ? DecorationImage(
                                      image: FileImage(model.imageFile!),
                                      fit: BoxFit.cover)
                                  : isUsableNetworkImageUrl(model.userImageUrl)
                                      ? DecorationImage(
                                          image: NetworkImage(
                                            normalizeNetworkImageUrl(model.userImageUrl)!,
                                          ),
                                          fit: BoxFit.cover)
                                      : null,
                            ),
                            child: (model.imageFile != null ||
                                    isUsableNetworkImageUrl(model.userImageUrl))
                                ? null
                                : Icon(Icons.person, color: kashideSecondaryText(context))),
                      ),

                      TextButton(
                        onPressed: ()async{
                          await model.pickImage();
                        },
                        child: Text(
                          'タップで画像を変更',
                          style: TextStyle(color: kashideSecondaryText(context)),
                        ),
                      ),

                      // ユーザーネーム入力欄
                      TextField(
                        maxLength: 50,
                        controller: model.userNameController,
                        style: kashideInputTextStyle(context),
                        cursorColor: mainColor,
                        decoration:
                            const InputDecoration(labelText: "ユーザーネーム(必須)"),
                        onChanged: (text) {
                          model.setUserName(text);
                        },
                      ),
                      const SizedBox(height: 15),

                      // 自己紹介入力欄
                      TextField(
                        controller: model.userIntroductionController,
                        maxLines: null,
                        maxLength: 150,
                        style: kashideInputTextStyle(context),
                        cursorColor: mainColor,
                        decoration:
                            const InputDecoration(labelText: "自己紹介(任意)"),
                        onChanged: (text) {
                          model.setUserName(text);
                        },
                      ),
                      const SizedBox(height: 15),

                      // 年代選択欄
                      Row(
                        children: [
                          Text(
                            '年代',
                            style: TextStyle(fontSize: 16, color: kashideSecondaryText(context)),
                          ),
                          const SizedBox(width: 10),
                        ],
                      ),
                      SizedBox(
                        height: 50,
                        child: DropdownButton<String>(
                            isExpanded: true,
                            dropdownColor: kashideSurfaceElevated(context),
                            value: model.userAge,
                            style: kashideInputTextStyle(context, fontSize: 15),
                            hint: Text(
                              "選択してください(任意)",
                              style: TextStyle(fontSize: 15, color: kashideSecondaryText(context)),
                            ),
                            items: [
                              for (int i = 1; i < 10; i++) ...{
                                DropdownMenuItem(
                                  value: "${i}0代",
                                  child: Text("${i}0代", style: kashideInputTextStyle(context, fontSize: 15)),
                                )
                              },
                              DropdownMenuItem(
                                value: "99以上",
                                child: Text("それ以上", style: kashideInputTextStyle(context, fontSize: 15)),
                              )
                            ],
                            onChanged: (select) {
                              model.setUserAge(select ?? "error");
                            }),
                      ),
                      const SizedBox(height: 15),

                      // 性別入力欄
                      Row(
                        children: [
                          Text(
                            '性別',
                            style: TextStyle(fontSize: 16, color: kashideSecondaryText(context)),
                          ),
                          const SizedBox(width: 10),
                        ],
                      ),
                      SizedBox(
                        height: 50,
                        child: DropdownButton<String>(
                            isExpanded: true,
                            dropdownColor: kashideSurfaceElevated(context),
                            value: model.userGender ?? "",
                            style: kashideInputTextStyle(context, fontSize: 15),
                            hint: Text(
                              "選択してください(任意)",
                              style: TextStyle(fontSize: 15, color: kashideSecondaryText(context)),
                            ),
                            items: model.genderList
                                .map((String gender) => DropdownMenuItem(
                                      value: gender,
                                      child: Text(gender, style: kashideInputTextStyle(context, fontSize: 15)),
                                    ))
                                .toList(),
                            onChanged: (select) {
                              model.setUserGender(select ?? "error");
                            }),
                      ),
                      const SizedBox(height: 30),

                      // 興味選択欄
                      Row(
                        children: [
                          Text(
                            '興味があるジャンル(複数選択可能)',
                            style: TextStyle(fontSize: 16, color: kashideSecondaryText(context)),
                          ),
                          const SizedBox(width: 10),
                        ],
                      ),
                      const SizedBox(height: 15),

                      // リストから生成
                      Wrap(
                          runSpacing: 15,
                          spacing: 10,
                          children: model.favoriteList.map((tag) {
                            final isSelected = model.userFavorite.contains(tag);
                            return InkWell(
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(32)),
                              onTap: () {
                                if (isSelected) {
                                  model.removeFavorite(tag);
                                } else {
                                  model.setFavorite(tag);
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 15, vertical: 8),
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.all(
                                      Radius.circular(32)),
                                  border: Border.all(
                                    width: 2,
                                    color: isSelected ? mainColor : kashideChipBorder(context),
                                  ),
                                  color: isSelected ? mainColor : kashideChipUnselectedFill(context),
                                ),
                                child: Text(
                                  tag,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : kashideSecondaryText(context),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          }).toList()
                      ),
                      const SizedBox(height: 50),

                      const SizedBox(height: 100),

                      // アカウント削除ボタン
                      SizedBox(
                        width: 200,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () async {
                            model.startLoading();

                            showCupertinoDialog(
                                context: context,
                                builder: (_){
                                  return CupertinoAlertDialog(
                                    content: const Text("アカウントを削除すると復元できません。よろしいですか？"),
                                    actions: [
                                      CupertinoDialogAction(
                                        child: const Text("はい"),
                                        onPressed: ()async{
                                          try {
                                            await model.deleteUser();
                                          } catch(e) {
                                            print(e.toString());
                                            return;
                                          } finally {
                                            Navigator.popUntil(context, (route) => route.isFirst);  // トップ画面に遷移
                                          }
                                        },
                                      ),
                                      CupertinoDialogAction(
                                        child: const Text("いいえ"),
                                        onPressed: (){
                                          Navigator.pop(context);
                                        },
                                      )
                                    ],
                                  );
                                }
                            );
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          child: const Text("アカウントを削除する"),
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
            ),
              ),
              ),
            ],
          ),
        ),
      );
  }
}
