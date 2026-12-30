import 'package:firebase_auth/firebase_auth.dart';

/// Firestore ルールの `isDailyLyricAdmin` と同じメール。
const dailyLyricAdminEmail = 'yuto.mabe@gmail.com';

bool isDailyLyricAdminUser(User? user) {
  final email = user?.email?.trim().toLowerCase();
  return email == dailyLyricAdminEmail;
}
