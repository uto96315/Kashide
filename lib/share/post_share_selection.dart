/// 一覧から複数投稿を選んでシェアするときの選択状態。
class PostShareSelection {
  PostShareSelection({this.limit = maxLyricShareSelection});

  static const maxLyricShareSelection = 10;

  final int limit;
  final List<String> _ids = [];
  var active = false;

  List<String> get ids => List<String>.unmodifiable(_ids);
  int get count => _ids.length;
  bool get isEmpty => _ids.isEmpty;
  bool contains(String id) => _ids.contains(id);

  /// 長押しで選択モードに入る。上限を超えるときは false。
  bool start(String id) {
    active = true;
    if (_ids.contains(id)) return true;
    if (_ids.length >= limit) return false;
    _ids.add(id);
    return true;
  }

  /// 選択のオンオフ。上限を超えて追加しようとしたときは false。
  bool toggle(String id) {
    if (!active) return start(id);
    if (_ids.remove(id)) return true;
    if (_ids.length >= limit) return false;
    _ids.add(id);
    return true;
  }

  void retainWhere(bool Function(String id) test) {
    _ids.removeWhere((id) => !test(id));
  }

  void clear() {
    _ids.clear();
    active = false;
  }
}
