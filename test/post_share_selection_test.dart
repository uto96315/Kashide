import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/share/post_share_selection.dart';

void main() {
  test('long press starts selection and keeps insertion order', () {
    final selection = PostShareSelection(limit: 3);
    expect(selection.start('a'), isTrue);
    expect(selection.active, isTrue);
    expect(selection.toggle('b'), isTrue);
    expect(selection.ids, ['a', 'b']);
    expect(selection.toggle('a'), isTrue);
    expect(selection.ids, ['b']);
  });

  test('selection stops at the limit', () {
    final selection = PostShareSelection(limit: 2);
    expect(selection.start('a'), isTrue);
    expect(selection.toggle('b'), isTrue);
    expect(selection.toggle('c'), isFalse);
    expect(selection.ids, ['a', 'b']);
  });

  test('clear exits selection mode', () {
    final selection = PostShareSelection();
    selection.start('a');
    selection.clear();
    expect(selection.active, isFalse);
    expect(selection.ids, isEmpty);
  });
}
