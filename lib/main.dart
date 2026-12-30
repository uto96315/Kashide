import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:str_gram_beta/auth/account_switch_providers.dart';
import 'package:flutter/services.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/timeline/timeline_page.dart';
import 'package:str_gram_beta/home/home_page.dart';
import 'package:str_gram_beta/login/login_page.dart';
import 'package:str_gram_beta/mypage/my_page.dart';
import 'package:str_gram_beta/notification/notification_page.dart';
import 'package:str_gram_beta/post/post_page.dart';
import 'package:str_gram_beta/register/register_page.dart';
import 'package:str_gram_beta/search/search_page.dart';
import 'package:str_gram_beta/top/top_page.dart';
import 'registerUserDetails/register_user_details_page.dart';
import 'firebase_options.dart';
import 'package:timeago/timeago.dart' as timeAgo;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
  debugPrint("Handling a background message: ${message.messageId}");
}

// main
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp, // 縦固定
  ]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  timeAgo.setLocaleMessages("ja", timeAgo.JaMessages()); // 〜分前で表示するため

  // 通知設定
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  FirebaseMessaging messaging = FirebaseMessaging.instance; // 通知用

  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    announcement: true,
    badge: true,
    carPlay: true,
    criticalAlert: true,
    provisional: false,
    sound: true,
  );

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('Got a message whilst in the foreground!');
    debugPrint('Message data: ${message.data}');
    if (message.notification != null) {
      debugPrint(
        'Message also contained a notification: ${message.notification.toString()}',
      );
    }
  });
  debugPrint('通知可否：User granted permission: ${settings.authorizationStatus}');
  String? token;
  try {
    token = await messaging.getToken();
  } catch (e) {
    debugPrint('FCM token を取得できませんでした: $e');
  }
  debugPrint("Token : $token");

  // 開いた時に通知のバッジを削除する
  try {
    await AppBadgePlus.updateBadge(0);
  } catch (e) {
    debugPrint(e.toString());
  }

  // run App
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountSwitching = ref.watch(accountSwitchInProgressProvider);
    final themeSettings = ref.watch(appThemeSettingsProvider);
    return MaterialApp(
      title: '',
      theme: kashideLightTheme(),
      darkTheme: kashideDarkTheme(),
      themeMode: themeSettings.darkMode ? ThemeMode.dark : ThemeMode.light,
      navigatorObservers: [
        FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
      ],
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: kashideSystemUiOverlayStyle(context),
        child: child ?? const SizedBox.shrink(),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: mainColor)),
            );
          }
          if (snapshot.hasData) {
            return HomePage();
          }
          if (accountSwitching) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: mainColor)),
            );
          }
          return const TopPage();
        },
      ),

      // 以下にルーティングを記載
      routes: {
        "/login": (context) => const LoginPage(),
        "/register": (context) => const RegisterPage(),
        "/home": (context) => HomePage(),
        "/first": (context) => const TimelinePage(),
        "/search": (context) => const SearchPage(),
        "/notification": (context) => const NotificationPage(),
        "/myPage": (context) => const MyPage(),
        "/registerUserDetails": (context) => const RegisterUserDetailsPage(),
        "/post": (context) =>
            const PostPage(null, analyticsSource: 'named_route_post'),
        // "/editUserDetails": (context) => EditUserDetailsPage("", ""),
      },
    );
  }
}
