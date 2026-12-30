import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:str_gram_beta/common/default_genres.dart';
import 'package:str_gram_beta/post/post_lyrics.dart';
import 'package:str_gram_beta/post/post_validation.dart';
import 'package:str_gram_beta/song/song_quote.dart';

const editPostGenreLimit = 3;

List<String> normalizePostGenres(Iterable<dynamic>? raw, {int? limit}) {
  final seen = <String>{};
  final genres = <String>[];
  for (final item in raw ?? const []) {
    if (item is! String) continue;
    final genre = item.trim();
    if (genre.isEmpty || !seen.add(genre)) continue;
    genres.add(genre);
    if (limit != null && genres.length >= limit) break;
  }
  return genres;
}

class EditPostModel extends ChangeNotifier {
  EditPostModel(
    this.defaultLyrics,
    this.defaultSingerName,
    this.defaultSingName,
    List selectedGenreList,
    this.postId,
    this.defaultExplanation,
    this.youtubeLink, {
    List<String> textSegments = const [],
  }) : selectedGenreList = normalizePostGenres(
         selectedGenreList,
         limit: editPostGenreLimit,
       ),
       lyricSegments = lyricSegmentsFromFirestore({
         'textSegments': textSegments,
       }) {
    postLyricsController.text = defaultLyrics ?? "";
    postSingerController.text = defaultSingerName ?? "";
    postSingNameController.text = defaultSingName ?? "";
    explanationController.text = defaultExplanation ?? "";
    youtubeLinkController.text = youtubeLink ?? "";
    genreMaxLength = this.selectedGenreList.length < editPostGenreLimit;
    _refreshCanPush();
  }

  var uid = FirebaseAuth.instance.currentUser?.uid;

  final postLyricsController = TextEditingController();
  final postSingerController = TextEditingController();
  final postSingNameController = TextEditingController();
  final genreController = TextEditingController();
  final explanationController = TextEditingController();
  final youtubeLinkController = TextEditingController();

  String? postId;
  String? defaultExplanation;
  String? defaultLyrics;
  String? defaultSingerName;
  String? defaultSingName;
  List<String> selectedGenreList;
  List<String> defaultGenresList = [...kFallbackDefaultGenres];
  bool genreMaxLength = true;
  bool canPush = false;
  bool updating = false;
  String? youtubeLink;
  List<String> lyricSegments = [];
  bool _disposed = false;

  Future getDefaultGenres() async {
    final fetched = await fetchDefaultGenres();
    if (_disposed) return;
    defaultGenresList = [
      ...fetched,
      for (final genre in selectedGenreList)
        if (!fetched.contains(genre)) genre,
    ];
    notifyListeners();
  }

  void setExplanation(String explanationText) {
    defaultExplanation = explanationText;
    notifyListeners();
  }

  void applyQuote(SongQuote quote) {
    defaultSingerName = quote.artist;
    defaultSingName = quote.title;
    defaultLyrics = quote.lyrics;
    lyricSegments = quote.lyricSegments.isNotEmpty
        ? List<String>.from(quote.lyricSegments)
        : (quote.lyrics.trim().isEmpty ? [] : [quote.lyrics.trim()]);
    youtubeLink = quote.listenUrl;
    postSingerController.text = quote.artist;
    postSingNameController.text = quote.title;
    postLyricsController.text = quote.lyrics;
    youtubeLinkController.text = quote.listenUrl;
    _refreshCanPush();
    notifyListeners();
  }

  String? validationMessage() {
    return validatePostForm(
      singerName: defaultSingerName ?? postSingerController.text,
      singName: defaultSingName ?? postSingNameController.text,
      lyrics: defaultLyrics ?? postLyricsController.text,
      explanationLength: explanationController.text.length,
      lyricsMinLength: 0,
    );
  }

  void _refreshCanPush() {
    canPush = validationMessage() == null;
  }

  void setLyrics(String text) {
    defaultLyrics = text;
    lyricSegments = [];
    _refreshCanPush();
    notifyListeners();
  }

  void setSinger(String singer) {
    defaultSingerName = singer;
    _refreshCanPush();
    notifyListeners();
  }

  void setSing(String sing) {
    defaultSingName = sing;
    _refreshCanPush();
    notifyListeners();
  }

  void setYoutubeLink(String text) {
    youtubeLink = text;
    notifyListeners();
  }

  void setGenre(String genre) {
    final next = genre.trim();
    if (next.isEmpty) return;
    if (selectedGenreList.length >= editPostGenreLimit) return;
    if (selectedGenreList.contains(next)) return;
    if (!defaultGenresList.contains(next)) {
      defaultGenresList = [...defaultGenresList, next];
    }
    selectedGenreList = [...selectedGenreList, next];
    genreMaxLength = selectedGenreList.length < editPostGenreLimit;
    genreController.clear();
    notifyListeners();
  }

  void deleteGenre(String genre) {
    if (!selectedGenreList.contains(genre)) return;
    selectedGenreList = [
      for (final item in selectedGenreList)
        if (item != genre) item,
    ];
    genreMaxLength = selectedGenreList.length < editPostGenreLimit;
    notifyListeners();
  }

  Future<void> updatePost() async {
    if (updating) return;
    final message = validationMessage();
    if (message != null) {
      throw StateError(message);
    }
    updating = true;
    notifyListeners();
    try {
      final doc = FirebaseFirestore.instance.collection("posts").doc(postId);
      final lyricFields = lyricFieldsForFirestore(
        segments: lyricSegments.isNotEmpty
            ? lyricSegments
            : [(defaultLyrics ?? postLyricsController.text).trim()],
        forUpdate: true,
      );
      await doc.update({
        "artist": (defaultSingerName ?? postSingerController.text).trim().isEmpty
            ? "不明"
            : (defaultSingerName ?? postSingerController.text).trim(),
        "genres": List<String>.from(selectedGenreList),
        ...lyricFields,
        "singName": (defaultSingName ?? postSingNameController.text).trim().isEmpty
            ? "不明"
            : (defaultSingName ?? postSingNameController.text).trim(),
        "explanation": defaultExplanation ?? "",
        "youtubeLink": youtubeLink ?? "",
      });
    } finally {
      updating = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> pasteText(TextEditingController controller) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (_disposed) return;
    final text = data?.text ?? "";
    if (data == null) {
      notifyListeners();
      return;
    }
    controller.text = text;
    if (identical(controller, postLyricsController)) {
      setLyrics(text);
      return;
    }
    if (identical(controller, postSingerController)) {
      setSinger(text);
      return;
    }
    if (identical(controller, postSingNameController)) {
      setSing(text);
      return;
    }
    if (identical(controller, youtubeLinkController)) {
      setYoutubeLink(text);
      return;
    }
    if (identical(controller, explanationController)) {
      setExplanation(text);
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    postLyricsController.dispose();
    postSingerController.dispose();
    postSingNameController.dispose();
    genreController.dispose();
    explanationController.dispose();
    youtubeLinkController.dispose();
    super.dispose();
  }
}
