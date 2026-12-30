import 'dart:async';

import 'package:in_app_review/in_app_review.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:timeago/timeago.dart' as timeAgo;
import '../auth/anonymous_user.dart';
import '../domain/post_domain.dart';
import '../post/post_lyrics.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';


class MyModel extends ChangeNotifier {
  var _disposed = false;

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  var user = FirebaseAuth.instance.currentUser;
  var uid = FirebaseAuth.instance.currentUser?.uid;
  var sidebarKey = GlobalKey<ScaffoldState>();
  final deviceInfoPlugin = DeviceInfoPlugin();

  String? userName;
  String? userIntroduction;
  String? userAge;
  String? userGender;
  String? userImageURL;
  List<dynamic>? userFavorite;
  List<Post> userPostsList = [];
  bool postsReady = false;
  int likedPostsCount = 0;
  bool likedCountReady = false;
  String? iosVersion;// 現在のiosバージョン
  String? androidVersion; // 現在のandroidバージョン
  String? latestIosVersion; // 最新のiosバージョン
  String? latestAndroidVersion; // 最新のandroidバージョン

  void bindCurrentAuthUser() {
    user = FirebaseAuth.instance.currentUser;
    uid = user?.uid;
  }

  bool _sessionStillActive(String? loadUid) =>
      loadUid != null && loadUid == FirebaseAuth.instance.currentUser?.uid;

  /// アカウント切替後にキャッシュを捨てて再取得する。
  void clearSessionCaches() {
    bindCurrentAuthUser();
    userName = null;
    userIntroduction = null;
    userAge = null;
    userGender = null;
    userImageURL = null;
    userFavorite = null;
    userPostsList = [];
    postsReady = false;
    likedPostsCount = 0;
    likedCountReady = false;
  }

  void loadSessionData() {
    clearSessionCaches();
    _notify();
    unawaited(getUserData());
    unawaited(getUserPosts());
    unawaited(loadLikedCount());
    unawaited(getVersions());
  }

  // ユーザー情報の取得
  Future getUserData() async{
    bindCurrentAuthUser();
    final loadUid = user?.uid;
    if (loadUid == null) return;
    final doc = FirebaseFirestore.instance.collection("users").doc(loadUid);
    final get = await doc.get();
    if (!_sessionStillActive(loadUid)) return;
    final data = get.data();

    userName = data?["userName"];
    if ((userName?.trim().isEmpty ?? true) && (user?.isAnonymous ?? false)) {
      userName = anonymousDisplayName;
      await doc.set({'userName': anonymousDisplayName}, SetOptions(merge: true));
    }
    userIntroduction = data?["introduction"];
    userAge = data?["age"];
    userGender = data?["gender"];
    userFavorite = data?["favorite"];
    userImageURL = data?["iconUrl"];

    _notify();
  }


  //　ログアウトさせる処理
  Future logOut() async{
    await FirebaseAuth.instance.signOut();
    _notify();
  }

  // バージョンを取得する関数
  Future getVersions()async{
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    String version = packageInfo.version; // 現在のバージョンを取得

    if(Platform.isAndroid) {
      print("OSはandroidでバージョンは${version}です");
      androidVersion = version;
    }
    else {
      print("OSはiOSでバージョンは${version}です");
      iosVersion = version;
    }
  }

  Future<void> loadLikedCount() async {
    bindCurrentAuthUser();
    final loadUid = user?.uid;
    if (loadUid == null) {
      likedPostsCount = 0;
      likedCountReady = true;
      _notify();
      return;
    }
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(loadUid)
        .collection('likePost')
        .get();
    if (!_sessionStillActive(loadUid)) return;
    likedPostsCount = snap.docs.length;
    likedCountReady = true;
    _notify();
  }

  // ユーザーの投稿を取得する処理
  // todo: ここをasMapに変換する
  Future getUserPosts() async{
    bindCurrentAuthUser();
    final loadUid = user?.uid;
    if (loadUid == null) {
      userPostsList = [];
      postsReady = true;
      _notify();
      return;
    }
    final doc = FirebaseFirestore
        .instance
        .collection("posts")
        .where("posterId", isEqualTo: loadUid)
        .orderBy("createdAt", descending: true);

    final snapshot = await doc.get();
    if (!_sessionStillActive(loadUid)) return;
    final commentCounts = await Future.wait(
      snapshot.docs.map((doc) => getCommentCount(doc.id)),
    );
    if (!_sessionStillActive(loadUid)) return;
    userPostsList = snapshot.docs.asMap().entries.map((entry) {
      final doc = entry.value;
      return Post(
            doc["artist"],
            doc["singName"],
            doc["text"],
            doc["posterId"],
            doc["likedCount"],
            doc["genres"],
            displayUserName(userName),
            userImageURL ?? "",
            createTimeMessage(doc["createdAt"].toDate()),
            doc.id,
            commentCounts[entry.key],
            doc["explanation"],
            doc["youtubeLink"],
            textSegments: lyricSegmentsFromFirestore(doc.data()),
        );
    }).toList();
    postsReady = true;
    _notify();
  }

  // 投稿時間から〜分前に変換する
  String createTimeMessage(DateTime postDateTime) {
    final now = DateTime.now();
    final difference = now.difference(postDateTime);
    return timeAgo.format(now.subtract(difference), locale: "ja");
  }


  // コメント数の取得
  Future getCommentCount(String id) async{
    final doc = FirebaseFirestore.instance
        .collection("posts").doc(id).collection("comments");
    final snapshot = await doc.get();
    final count = snapshot.docs.length;

    return count;
  }


  // 投稿を削除する処理
  Future deletePosts(String id) async{
    final doc = FirebaseFirestore.instance
        .collection("posts").doc(id);

    await doc.delete();

    await getUserPosts();
    _notify();
  }

  // 投稿を報告する処理
  // todo: 処理後にダイアログを表示する
  Future reportPosts(String id) async{
    final doc = FirebaseFirestore.instance
        .collection("reportedPosts");

    await doc.add({
      "id": id,
      "reportedAt": DateTime.now(),
      "posterId": uid
    });
    _notify();
  }

  // レビューを促す処理
  void requestReview() {
    final review = InAppReview.instance;
    review.isAvailable().then((available) {
      if (available) {
        review.requestReview();
      }
    });
    _notify();
  }
}
