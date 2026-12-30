import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:str_gram_beta/dailyLyric/daily_lyric.dart';
import 'package:str_gram_beta/domain/post_domain.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';

class DailyLyricRepository {
  DailyLyricRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<DailyLyricEntry?> fetchById(String dateId, {DateTime? now}) async {
    final snap = await _firestore.collection('dailyLyrics').doc(dateId).get();
    return parseDailyLyricDocument(snap.id, snap.data(), now: now);
  }

  Future<List<DailyLyricEntry>> fetchHistory({DateTime? now}) async {
    final snap = await _firestore.collection('dailyLyrics').limit(120).get();
    final clock = now ?? DateTime.now();
    final entries = <DailyLyricEntry>[];
    for (final doc in snap.docs) {
      final entry = parseDailyLyricDocument(doc.id, doc.data(), now: clock);
      if (entry != null) entries.add(entry);
    }
    entries.sort((a, b) => b.id.compareTo(a.id));
    return entries;
  }

  Future<void> assign({
    required String dateId,
    required String postId,
    required String updatedBy,
  }) {
    return _firestore.collection('dailyLyrics').doc(dateId).set({
      'postId': postId,
      'enabled': true,
      'source': 'admin',
      'backgroundKey': dailyLyricBackgroundKeyFor(dateId),
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<Post>> recentPosts({int limit = 200}) async {
    final snap = await _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return [
      for (final doc in snap.docs) ?_postFromData(doc.id, doc.data()),
    ];
  }

  Future<Post?> fetchPost(String postId) async {
    final snap = await _firestore.collection('posts').doc(postId).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;

    final posterId = data['posterId'] as String? ?? '';
    var userName = '';
    var userImageUrl = '';
    if (posterId.isNotEmpty) {
      final user = await _firestore.collection('users').doc(posterId).get();
      final userData = user.data();
      userName = userData?['userName'] as String? ?? '';
      userImageUrl = userData?['iconUrl'] as String? ?? '';
    }

    return _postFromData(
      snap.id,
      data,
      userName: userName,
      userImageUrl: userImageUrl,
    );
  }
}

Post? _postFromData(
  String id,
  Map<String, dynamic>? data, {
  String userName = '',
  String userImageUrl = '',
}) {
  if (data == null) return null;
  final createdRaw = data['createdAt'];
  final created = createdRaw is Timestamp ? createdRaw.toDate() : DateTime.now();
  final genres = data['genres'];
  return Post(
    data['artist'] as String? ?? '',
    data['singName'] as String? ?? '',
    data['text'] as String? ?? '',
    data['posterId'] as String? ?? '',
    (data['likedCount'] as num?)?.toInt() ?? 0,
    genres is List ? genres : const [],
    userName,
    userImageUrl,
    '',
    id,
    0,
    data['explanation'] as String? ?? '',
    data['youtubeLink'] as String? ?? '',
    createdAtMillis: created.millisecondsSinceEpoch,
    textSegments: lyricSegmentsFromFirestore(data),
  );
}
