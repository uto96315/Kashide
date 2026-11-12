import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/common/primary_button.dart';
import 'package:str_gram_beta/auth/user_session_refresh.dart';
import 'package:str_gram_beta/providers.dart';

class RegisterUserDetailsPage extends ConsumerWidget {
  const RegisterUserDetailsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(registerUserDetailsProvider);
    final name = model.userNameController.text.trim();

    final addingAccount = ModalRoute.of(context)?.settings.arguments == true;

    return PopScope(
      canPop: false,
      child: GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: kashideSoftPinkSurface(context),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    children: [
                      _AvatarPicker(
                        image: model.imageFile,
                        onTap: model.pickImage,
                      ),
                      const SizedBox(height: 28),
                      TextField(
                        controller: model.userNameController,
                        maxLength: 50,
                        textAlign: TextAlign.center,
                        autofocus: true,
                        onChanged: model.setUserName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: kashidePrimaryText(context),
                        ),
                        cursorColor: mainColor,
                        decoration: InputDecoration(
                          hintText: 'ユーザー名',
                          hintStyle: TextStyle(
                            color: kashideSecondaryText(context),
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: kashideInputFillColor(context),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: model.userIntroductionController,
                        maxLength: 160,
                        maxLines: 4,
                        minLines: 3,
                        onChanged: model.setUserIntroduction,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.45,
                          color: kashidePrimaryText(context),
                        ),
                        cursorColor: mainColor,
                        decoration: InputDecoration(
                          hintText: '自己紹介を追加（任意）',
                          hintStyle: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            color: kashideSecondaryText(context),
                          ),
                          counterText: '',
                          isDense: true,
                          contentPadding: EdgeInsets.fromLTRB(8, 4, 8, 8),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  20 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: PrimaryButton(
                  label: 'Kashideの世界に入る',
                  loading: model.isLoading,
                  onPressed: name.isEmpty
                      ? null
                      : () async {
                          model.startLoading();
                          try {
                            await model.registerUserData();
                            if (!context.mounted) return;
                            refreshAfterAccountChange(
                              ref,
                              homeTabIndex: addingAccount ? 3 : 0,
                            );
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          } finally {
                            model.endLoading();
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({required this.onTap, this.image});

  final File? image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kashideInputFillColor(context),
              border: Border.all(color: mainColor.withValues(alpha: 0.45), width: 3),
              image: image == null ? null : DecorationImage(image: FileImage(image!), fit: BoxFit.cover),
            ),
            child: image == null ? const Icon(Icons.person, size: 72, color: Color(0xFFFFB3C7)) : null,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: onTap,
          child: Text(
            image == null ? '画像を追加（任意）' : '画像を変更',
            style: TextStyle(fontSize: 13, color: kashideSecondaryText(context)),
          ),
        ),
      ],
    );
  }
}
