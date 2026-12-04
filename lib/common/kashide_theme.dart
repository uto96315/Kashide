import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';

ThemeData kashideLightTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: mainColor);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    canvasColor: Colors.white,
    dividerColor: const Color(0xFFE5E5EA),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF1C1C1E),
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Color(0xFFF2F2F7),
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    iconTheme: const IconThemeData(color: Color(0xFF636366)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: Color(0xFF8E8E93), fontSize: 16),
      labelStyle: const TextStyle(color: Color(0xFF8E8E93)),
      prefixIconColor: const Color(0xFF8E8E93),
      suffixIconColor: const Color(0xFF8E8E93),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: mainColor, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: mainColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mainColor.withValues(alpha: 0.2),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ),
    cardColor: Colors.white,
    popupMenuTheme: const PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE5E5EA),
      thickness: 0.5,
    ),
  );
}

ThemeData kashideDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: mainColor,
    brightness: Brightness.dark,
  );
  // 真っ黒に寄せすぎない（iOS ダーク寄りのチャコール）
  const scaffold = Color(0xFF1C1C1F);
  const elevated = Color(0xFF25252A);
  const border = Color(0xFF3A3A42);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme.copyWith(
      surface: elevated,
      onSurface: const Color(0xFFEAEAEF),
      onSurfaceVariant: const Color(0xFF9A9AA3),
      surfaceContainerHighest: const Color(0xFF323238),
      outline: border,
    ),
    scaffoldBackgroundColor: scaffold,
    canvasColor: scaffold,
    dividerColor: border,
    appBarTheme: const AppBarTheme(
      backgroundColor: scaffold,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: elevated,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: elevated,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: elevated,
      surfaceTintColor: Colors.transparent,
    ),
    iconTheme: const IconThemeData(color: Color(0xFFB4B4BC)),
    primaryIconTheme: const IconThemeData(color: Color(0xFFEAEAEF)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF2C2C2E),
      hintStyle: const TextStyle(color: Color(0xFF9A9AA3), fontSize: 16),
      labelStyle: const TextStyle(color: Color(0xFFAEAEB2)),
      prefixIconColor: const Color(0xFFAEAEB2),
      suffixIconColor: const Color(0xFFAEAEB2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: mainColor, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: mainColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textTheme: Typography.whiteMountainView,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: elevated,
      indicatorColor: mainColor.withValues(alpha: 0.35),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ),
    cardColor: elevated,
    popupMenuTheme: const PopupMenuThemeData(
      color: elevated,
      surfaceTintColor: Colors.transparent,
    ),
    listTileTheme: const ListTileThemeData(iconColor: Color(0xFFAEAEB2)),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF323238),
      labelStyle: const TextStyle(color: Color(0xFFEAEAEF)),
      side: const BorderSide(color: border),
      selectedColor: mainColor.withValues(alpha: 0.28),
    ),
    dividerTheme: const DividerThemeData(color: border, thickness: 0.5),
  );
}

/// アプリ全体のステータスバー・ナビゲーションバー用の配色。
/// ThemeData のOSバー用引数がないFlutter版でも利用できるよう、
/// MaterialApp の AnnotatedRegion から適用する。
SystemUiOverlayStyle kashideSystemUiOverlayStyle(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(
        systemNavigationBarColor: isDark
            ? const Color(0xFF1C1C1F)
            : Colors.white,
        systemNavigationBarDividerColor: isDark
            ? const Color(0xFF1C1C1F)
            : Colors.white,
      );
}

/// 一覧・マイページなどのグループ背景。
Color kashideGroupedBackground(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1C1C1F)
      : const Color(0xFFF2F2F7);
}

Color kashideToolbarIcon(BuildContext context, {bool muted = false}) {
  if (muted) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8E8E93)
        : const Color(0xFF8E8E93);
  }
  return Theme.of(context).colorScheme.onSurface;
}

Color kashideFilterBannerFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? mainColor.withValues(alpha: 0.22)
      : const Color(0xFFFFF1F5);
}

Color kashideFilterBannerText(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFF5DDE5)
      : const Color(0xFF59434B);
}

Color kashideViewToggleTrackFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF323238)
      : const Color(0xFFFFF1F5);
}

Color kashideViewToggleTrackBorder(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF3A3A3C)
      : const Color(0xFFFFD6E4);
}

Color kashideViewToggleIdleIcon(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFAEAEB2)
      : const Color(0xFF6B6B70);
}

Color kashideGenreTabBarFill(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color kashidePostCardBackground(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF222228)
      : Colors.white;
}

Color kashidePostLyricsFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF2E2E36)
      : const Color(0xFFF7F9F9);
}

Color kashidePostLyricsBorder(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF45454F)
      : const Color(0xFFEFF3F4);
}

Color kashideSheetHandle(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF5C5C66)
      : const Color(0xFFE5E5EA);
}

Color kashideSegmentTrackFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF323238)
      : const Color(0xFFF2F2F7);
}

Color kashideSegmentSelectedFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF3E3E48)
      : Colors.white;
}

Color kashideSearchFieldFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF323238)
      : const Color(0xFFE5E5EA);
}

Color kashideTabBarBackground(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xD91C1C22)
      : const Color(0xF2FFFFFF);
}

Color kashideNotificationTileFill(
  BuildContext context, {
  required bool unread,
}) {
  if (!unread) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF2A2A32)
        : Colors.white;
  }
  return Theme.of(context).brightness == Brightness.dark
      ? mainColor.withValues(alpha: 0.16)
      : const Color(0xFFFFF7F8);
}

Color kashidePrimaryText(BuildContext context) {
  return Theme.of(context).colorScheme.onSurface;
}

Color kashideSecondaryText(BuildContext context) {
  return Theme.of(context).colorScheme.onSurfaceVariant;
}

/// 投稿フロー・曲選択などのフォーム系画面背景。
Color kashideFormScaffoldBackground(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1C1C1F)
      : const Color(0xFFF7F7FA);
}

/// ログイン・登録系の薄いグレー背景。
Color kashideAuthScaffoldBackground(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1C1C1F)
      : const Color(0xFFF9F9F9);
}

Color kashideSurfaceElevated(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color kashideInputFillColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF2C2C2E)
      : Colors.white;
}

Color kashideAvatarPlaceholderFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF3A3A42)
      : const Color(0xFFE5E5EA);
}

Color kashideAvatarAccentFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? mainColor.withValues(alpha: 0.22)
      : const Color(0xFFFFE4EC);
}

Color kashideSoftPinkSurface(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? mainColor.withValues(alpha: 0.14)
      : const Color(0xFFFFF7F8);
}

Color kashideChipUnselectedFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF323238)
      : Colors.white;
}

Color kashideChipSelectedFill(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? mainColor.withValues(alpha: 0.22)
      : const Color(0xFFFFEEF3);
}

Color kashideChipBorder(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF45454F)
      : const Color(0xFFE8E4E8);
}

Color kashideErrorBannerText(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFFF8A9B)
      : const Color(0xFFCF6679);
}

/// テキストフィールド本文（入力中の文字）。
TextStyle kashideInputTextStyle(BuildContext context, {double fontSize = 16}) {
  return TextStyle(fontSize: fontSize, color: kashidePrimaryText(context));
}
