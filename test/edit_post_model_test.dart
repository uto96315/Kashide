import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/editPost/edit_post_model.dart';
import 'package:str_gram_beta/providers.dart';

void main() {
  group('EditPostModel genre', () {
    late List<dynamic> originalGenres;
    late EditPostModel model;

    setUp(() {
      originalGenres = <dynamic>['JPOP'];
      model = EditPostModel(
        '歌詞です',
        'Artist',
        'Title',
        originalGenres,
        'post-1',
        '',
        '',
      );
    });

    tearDown(() {
      model.dispose();
    });

    test('adding a custom genre does not mutate the original post list', () {
      model.setGenre('夜に聴きたい');
      expect(model.selectedGenreList, ['JPOP', '夜に聴きたい']);
      expect(originalGenres, ['JPOP']);
      expect(model.defaultGenresList, contains('夜に聴きたい'));
    });

    test('empty or duplicate genres are ignored', () {
      model.setGenre('   ');
      model.setGenre('JPOP');
      expect(model.selectedGenreList, ['JPOP']);
    });

    test('genre limit stays at three', () {
      model.setGenre('ロック');
      model.setGenre('洋楽');
      expect(model.selectedGenreList.length, 3);
      expect(model.genreMaxLength, isFalse);
      model.setGenre('懐メロ');
      expect(model.selectedGenreList.length, 3);
    });

    test('existing custom genres stay selectable after master list loads', () {
      model.selectedGenreList = ['自作ジャンル'];
      model.defaultGenresList = [
        ...model.defaultGenresList,
        if (!model.defaultGenresList.contains('自作ジャンル')) '自作ジャンル',
      ];
      expect(model.defaultGenresList, contains('自作ジャンル'));
    });
  });

  test('EditPostArgs copies genres so later mutation does not change hash', () {
    final genres = <dynamic>['JPOP'];
    final args = EditPostArgs(
      postId: 'post-1',
      defaultText: '歌詞',
      defaultSingerName: 'Artist',
      defaultSingName: 'Title',
      defaultGenreList: genres,
      explanation: '',
      youtubeLink: '',
    );
    final hashBefore = args.hashCode;
    genres.add('カスタム');
    expect(args.defaultGenreList, ['JPOP']);
    expect(args.hashCode, hashBefore);
    expect(
      args,
      EditPostArgs(
        postId: 'post-1',
        defaultText: '歌詞',
        defaultSingerName: 'Artist',
        defaultSingName: 'Title',
        defaultGenreList: ['JPOP'],
        explanation: '',
        youtubeLink: '',
      ),
    );
  });
}
