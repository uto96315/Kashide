import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:str_gram_beta/common/ThemeColor.dart';
import 'package:str_gram_beta/common/app_dialog.dart';
import 'package:str_gram_beta/common/kashide_theme.dart';
import 'package:str_gram_beta/providers.dart';
import 'package:str_gram_beta/share/lyric_card_tutorial.dart';
import 'package:firebase_auth/firebase_auth.dart';

const _kashideAppStoreUrl =
    'https://apps.apple.com/jp/app/kashide/id6444030139';

enum _ShareFont {
  mincho,
  gothic,
  maru;

  String get label => switch (this) {
    mincho => '明朝',
    gothic => 'ゴシック',
    maru => '丸ゴ',
  };

  String get family => switch (this) {
    mincho => 'serif',
    gothic => 'Hiragino Sans',
    maru => 'Hiragino Maru Gothic ProN',
  };

  List<String> get fallback => switch (this) {
    mincho => const ['Noto Serif JP', 'Hiragino Mincho ProN', 'Yu Mincho'],
    gothic => const ['Noto Sans JP', 'Yu Gothic', 'sans-serif'],
    maru => const ['Arial Rounded MT Bold', 'Noto Sans JP', 'Hiragino Sans'],
  };

  FontWeight get weight => switch (this) {
    gothic => FontWeight.w600,
    _ => FontWeight.w500,
  };
}

enum _ShareInk {
  white,
  cream,
  black,
  pink;

  Color get color => switch (this) {
    white => Colors.white,
    cream => const Color(0xFFFFF3D6),
    black => const Color(0xFF1C1C1E),
    pink => const Color(0xFFFFB4C8),
  };
}

enum _ShareDecor { plain, plate, frame }

enum _ShareAspectRatio {
  feed45('4:5', 4 / 5, 1080),
  feed34('3:4', 3 / 4, 1080),
  story916('9:16', 9 / 16, 1080);

  const _ShareAspectRatio(this.label, this.value, this.width);

  final String label;
  final double value;
  final int width;

  int get height => (width / value).round();
}

class _ShareLook {
  _ShareLook({
    required this.backgroundIndex,
    required this.fontSize,
    required this.fontSizeLocked,
    required this.font,
    required this.ink,
    required this.decor,
    required this.align,
    required this.aspect,
  });

  int backgroundIndex;
  double fontSize;
  bool fontSizeLocked;
  _ShareFont font;
  _ShareInk ink;
  _ShareDecor decor;
  TextAlign align;
  _ShareAspectRatio aspect;
}

class LyricShareData {
  const LyricShareData({
    required this.lyrics,
    required this.title,
    required this.artist,
    this.genres = const [],
  });

  final String lyrics;
  final String title;
  final String artist;
  final List<String> genres;
}

class _ShareBackground {
  const _ShareBackground(this.assetPath, this.label, this.genreKeywords)
    : filePath = null;

  const _ShareBackground.file(this.filePath)
    : assetPath = null,
      label = '写真',
      genreKeywords = const [];

  final String? assetPath;
  final String? filePath;
  final String label;
  final List<String> genreKeywords;
}

/// 共有シートで選んだ動作。キャンセルや結果不明のときは null。
String? _completionMessage(ShareResult result) {
  if (result.status == ShareResultStatus.dismissed) return null;
  final raw = result.raw.trim().toLowerCase();
  if (raw.isEmpty || raw == ShareResult.unavailable.raw) return null;
  const saveTargets = [
    'savetocameraroll',
    'com.google.android.apps.photos',
    'com.sec.android.gallery3d',
    'com.sec.android.app.gallery',
    'com.miui.gallery',
    'com.android.gallery',
    'com.huawei.photos',
    'com.coloros.gallery3d',
    'com.oppo.gallery',
  ];
  if (saveTargets.any(raw.contains)) return '保存しました';
  if (raw.contains('copy')) return 'コピーしました';
  return 'シェアしました';
}

Future<void> openLyricShare(BuildContext context, LyricShareData data) {
  return openLyricShares(context, [data]);
}

Future<void> openLyricShares(BuildContext context, List<LyricShareData> items) {
  final cleaned = [
    for (final item in items)
      if (item.lyrics.trim().isNotEmpty) item,
  ];
  if (cleaned.isEmpty) return Future.value();
  return Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => LyricSharePage(items: cleaned)),
  );
}

class LyricSharePage extends ConsumerStatefulWidget {
  const LyricSharePage({required this.items, super.key});

  final List<LyricShareData> items;

  @override
  ConsumerState<LyricSharePage> createState() => _LyricSharePageState();
}

class _LyricSharePageState extends ConsumerState<LyricSharePage> {
  /// 夕景や古いジャンル写真は見た目が近いので外し、雰囲気が分かれるものだけ残す。
  static const _backgroundOptions = <_ShareBackground>[
    _ShareBackground('images/card_night_star.png', '夜空', [
      '失恋',
      'ロック',
      'R&B',
      '切ない',
    ]),
    _ShareBackground('images/card_sea.png', '海', ['恋愛', '人生', '洋楽', 'アイドル']),
    _ShareBackground('images/card_forest.png', '森', ['青春', '人生', '家族']),
    _ShareBackground('images/card_sakura_rain.png', '桜', [
      '恋愛',
      '女性目線',
      'LGBTQ',
      '失恋',
    ]),
    _ShareBackground('images/card_rainy_window.png', '雨', ['失恋', '懐メロ', '切ない']),
    _ShareBackground('images/card_machinami.png', '街', ['JPOP', 'ロック', '青春']),
    _ShareBackground('images/card_room02.png', '部屋', [
      '恋愛',
      '洋楽',
      'ジャニーズ',
      'アイドル',
    ]),
    _ShareBackground('images/card_train_sunset.png', '夕景', [
      '懐メロ',
      '人生',
      '男性目線',
    ]),
    _ShareBackground('images/card_bright.png', '光', ['元気', '勇気', 'アイドル', '自作']),
    _ShareBackground('images/card_with_dog.png', 'となり', ['ペット', '家族', '親子']),
    _ShareBackground('images/card_anime_seisyun.png', '青春', [
      '青春',
      '元気',
      '恋愛',
    ]),
    _ShareBackground('images/card_anime_hanabi.png', '花火', [
      '恋愛',
      '青春',
      '夏',
    ]),
    _ShareBackground('images/card_anime_shituren.png', '失恋', [
      '失恋',
      '切ない',
      '恋愛',
    ]),
    _ShareBackground('images/card_anime_cyusyouga01.png', '夕凪', [
      '人生',
      '恋愛',
      '切ない',
      '洋楽',
    ]),
    _ShareBackground('images/card_anime_cyusyouga02.png', '夜彩', [
      'ロック',
      '失恋',
      '切ない',
      'R&B',
    ]),
  ];

  final _previewKey = GlobalKey();
  final _shareActionsKey = GlobalKey();
  var _shareTutorialScheduled = false;
  late final PageController _backgroundController;
  late final PageController _itemController;
  final _thumbController = ScrollController();
  late final List<Future<String?>> _artworkUrlFutures;
  late double _fontSize;
  late int _selectedBackgroundIndex;
  var _itemIndex = 0;
  var _fontSizeLocked = false;
  var _editingText = false;
  var _font = _ShareFont.mincho;
  var _ink = _ShareInk.white;
  var _decor = _ShareDecor.plain;
  var _align = TextAlign.center;
  _ShareAspectRatio _selectedAspectRatio = _ShareAspectRatio.feed34;
  final List<_ShareBackground> _backgrounds = [..._backgroundOptions];
  late final List<_ShareLook> _looks;
  bool _sharing = false;
  var _busyAction = '';

  LyricShareData get _current => widget.items[_itemIndex];
  Future<String?> get _artworkUrlFuture => _artworkUrlFutures[_itemIndex];
  bool get _isBatch => widget.items.length > 1;

  @override
  void initState() {
    super.initState();
    _selectedBackgroundIndex = _recommendedBackgroundIndex();
    _backgroundController = PageController(
      initialPage: _selectedBackgroundIndex,
    );
    _itemController = PageController();
    _artworkUrlFutures = [
      for (final item in widget.items) _loadArtworkUrl(item),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealThumb(_selectedBackgroundIndex);
      if (mounted) unawaited(_maybeShowShareTutorial());
    });
    _looks = [
      for (final item in widget.items)
        _ShareLook(
          backgroundIndex: _recommendedBackgroundIndexFor(item),
          fontSize: _defaultFontSize(item.lyrics),
          fontSizeLocked: false,
          font: _ShareFont.mincho,
          ink: _ShareInk.white,
          decor: _ShareDecor.plain,
          align: TextAlign.center,
          aspect: _ShareAspectRatio.feed34,
        ),
    ];
    _applyLook(_looks.first);
  }

  void _applyLook(_ShareLook look) {
    _selectedBackgroundIndex = look.backgroundIndex.clamp(
      0,
      _backgrounds.length - 1,
    );
    _fontSize = look.fontSize;
    _fontSizeLocked = look.fontSizeLocked;
    _font = look.font;
    _ink = look.ink;
    _decor = look.decor;
    _align = look.align;
    _selectedAspectRatio = look.aspect;
  }

  void _saveCurrentLook() {
    final look = _looks[_itemIndex];
    look
      ..backgroundIndex = _selectedBackgroundIndex
      ..fontSize = _fontSize
      ..fontSizeLocked = _fontSizeLocked
      ..font = _font
      ..ink = _ink
      ..decor = _decor
      ..align = _align
      ..aspect = _selectedAspectRatio;
  }

  double _defaultFontSize(String lyrics) {
    final lyricLength = lyrics.trim().runes.length;
    return switch (lyricLength) {
      <= 36 => 18.0,
      <= 60 => 16.0,
      <= 90 => 14.0,
      _ => 12.0,
    };
  }

  int _recommendedBackgroundIndex() =>
      _recommendedBackgroundIndexFor(_current);

  int _recommendedBackgroundIndexFor(LyricShareData data) {
    final candidates = <int>[];
    for (var index = 0; index < _backgroundOptions.length; index++) {
      final option = _backgroundOptions[index];
      if (data.genres.any(
        (genre) =>
            option.genreKeywords.any((keyword) => genre.contains(keyword)),
      )) {
        candidates.add(index);
      }
    }
    if (candidates.isEmpty) return 0;
    return candidates[math.Random().nextInt(candidates.length)];
  }

  void _selectItem(int index, {bool fromPager = false}) {
    if (index < 0 || index >= widget.items.length) return;
    if (!fromPager && index != _itemIndex && _itemController.hasClients) {
      _itemController.animateToPage(
        index,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
    if (index == _itemIndex) return;
    _saveCurrentLook();
    setState(() {
      _itemIndex = index;
      _applyLook(_looks[index]);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealThumb(_selectedBackgroundIndex);
    });
  }

  ButtonStyle _quietSegmentStyle(BuildContext context) {
    const selectedColor = Color(0xFFF6D5E0);
    final idle = kashideSecondaryText(context);
    return ButtonStyle(
      visualDensity: VisualDensity.standard,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const Color(0x2EF3D0DC);
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return selectedColor;
        return idle;
      }),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return selectedColor;
        return idle;
      }),
      side: const WidgetStatePropertyAll(BorderSide(color: Color(0x18FFFFFF))),
    );
  }

  void _setFontSize(double value) {
    final next = value.clamp(10.0, 32.0);
    if (next == _fontSize) return;
    HapticFeedback.selectionClick();
    setState(() {
      _fontSize = next;
      _fontSizeLocked = true;
      _saveCurrentLook();
    });
  }

  void _selectBackground(int index) {
    setState(() {
      _selectedBackgroundIndex = index;
      _saveCurrentLook();
    });
    if (_backgroundController.hasClients) {
      _backgroundController.animateToPage(
        index,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
    _revealThumb(index);
  }

  void _revealThumb(int index) {
    if (!_thumbController.hasClients) return;
    const itemExtent = 56.0;
    final target = ((index + 1) * itemExtent - 24).clamp(
      0.0,
      _thumbController.position.maxScrollExtent,
    );
    _thumbController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _uploadBackground() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
    );
    if (image == null || !mounted) return;
    setState(() {
      _backgrounds.add(_ShareBackground.file(image.path));
      _selectedBackgroundIndex = _backgrounds.length - 1;
      _saveCurrentLook();
    });
    if (_backgroundController.hasClients) {
      _backgroundController.jumpToPage(_selectedBackgroundIndex);
    }
  }

  Future<void> _maybeShowShareTutorial() async {
    if (_shareTutorialScheduled) return;
    _shareTutorialScheduled = true;
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    await LyricCardTutorial.showIfNeeded(
      context,
      uid: FirebaseAuth.instance.currentUser?.uid,
      target: _shareActionsKey,
    );
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _itemController.dispose();
    _thumbController.dispose();
    super.dispose();
  }

  Future<String?> _loadArtworkUrl(LyricShareData data) async {
    try {
      return await ref
          .read(songSearchServiceProvider)
          .lookupArtworkUrl(artist: data.artist, title: data.title);
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _bytesFromBoundary(
    RenderRepaintBoundary renderObject, {
    int? targetWidth,
  }) async {
    final width = targetWidth ?? _selectedAspectRatio.width;
    final image = await renderObject.toImage(
      pixelRatio: width / renderObject.size.width,
    );
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('画像データを作成できませんでした');
      return Uint8List.fromList(
        byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        ),
      );
    } finally {
      image.dispose();
    }
  }

  Future<void> _precacheArtwork(String? artworkUrl) async {
    if (artworkUrl == null || artworkUrl.isEmpty || !mounted) return;
    try {
      await precacheImage(NetworkImage(artworkUrl), context);
    } catch (_) {
      // 通信できない場合も、ジャケット画像なしでシェア画像を作る。
    }
  }

  Future<Uint8List> _captureVisiblePreview() async {
    final artworkUrl = await _artworkUrlFuture;
    await _precacheArtwork(artworkUrl);
    await WidgetsBinding.instance.endOfFrame;
    final renderObject = _previewKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('シェア画像を作成できませんでした');
    }
    return _bytesFromBoundary(renderObject);
  }

  Future<Uint8List> _captureOffscreenItem(int index) async {
    final data = widget.items[index];
    final artworkUrl = await _artworkUrlFutures[index];
    await _precacheArtwork(artworkUrl);
    if (!mounted) throw StateError('シェア画像を作成できませんでした');

    final look = _looks[index];
    final background = _backgrounds[look.backgroundIndex.clamp(
      0,
      _backgrounds.length - 1,
    )];
    if (background.assetPath != null) {
      try {
        await precacheImage(AssetImage(background.assetPath!), context);
      } catch (_) {}
    } else if (background.filePath != null) {
      try {
        await precacheImage(FileImage(File(background.filePath!)), context);
      } catch (_) {}
    }
    if (!mounted) throw StateError('シェア画像を作成できませんでした');

    final key = GlobalKey();
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          left: 0,
          top: 0,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.01,
              child: SizedBox(
                width: look.aspect.width.toDouble(),
                height: look.aspect.height.toDouble(),
                child: RepaintBoundary(
                  key: key,
                  child: _LyricShareCard(
                    data: data,
                    artworkUrlFuture: Future.value(artworkUrl),
                    background: background,
                    fontSize: look.fontSize,
                    font: look.font,
                    ink: look.ink,
                    decor: look.decor,
                    align: look.align,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      final renderObject = key.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('シェア画像を作成できませんでした');
      }
      return await _bytesFromBoundary(
        renderObject,
        targetWidth: look.aspect.width,
      );
    } finally {
      entry.remove();
    }
  }

  String _shareCaption() {
    final lines = <String>[
      for (final item in widget.items)
        [
          item.title.trim(),
          item.artist.trim(),
        ].where((value) => value.isNotEmpty).join(' / '),
      _kashideAppStoreUrl,
    ];
    return lines.where((value) => value.isNotEmpty).join('\n');
  }

  Future<({List<Uint8List> images, List<String> names})> _captureShareImages() async {
    _saveCurrentLook();
    final images = <Uint8List>[];
    final names = <String>[];
    if (_isBatch) {
      for (var index = 0; index < widget.items.length; index++) {
        images.add(await _captureOffscreenItem(index));
        names.add('kashide_lyric_${index + 1}.png');
      }
    } else {
      images.add(await _captureVisiblePreview());
      names.add('kashide_lyric.png');
    }
    return (images: images, names: names);
  }

  Future<void> _saveImage() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _busyAction = 'save';
    });
    try {
      final captured = await _captureShareImages();
      for (var index = 0; index < captured.images.length; index++) {
        await Gal.putImageBytes(
          captured.images[index],
          name: captured.names[index].replaceAll('.png', ''),
        );
      }
      if (!mounted) return;
      await showAppMessage(context, '保存しました');
      if (!mounted) return;
      Navigator.of(context).pop();
    } on GalException catch (error, stackTrace) {
      debugPrint('Lyric image save failed: $error\n$stackTrace');
      if (!mounted) return;
      final message = error.type == GalExceptionType.permissionDenied
          ? '写真への保存が許可されていません。設定から許可してください。'
          : '画像を保存できませんでした。もう一度お試しください。';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (error, stackTrace) {
      debugPrint('Lyric image save failed: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('画像を保存できませんでした。もう一度お試しください。')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _busyAction = '';
        });
      }
    }
  }

  Future<void> _shareImage() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _busyAction = 'share';
    });
    try {
      final captured = await _captureShareImages();
      if (!mounted) return;

      final result = await SharePlus.instance.share(
        ShareParams(
          title: 'Kashideで見つけた歌詞',
          text: _shareCaption(),
          files: [
            for (final bytes in captured.images)
              XFile.fromData(bytes, mimeType: 'image/png'),
          ],
          fileNameOverrides: captured.names,
        ),
      );
      if (!mounted) return;
      final message = _completionMessage(result);
      if (message == null) return;
      await showAppMessage(context, message);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      debugPrint('Lyric image share failed: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('画像を作成・共有できませんでした。もう一度お試しください。')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _busyAction = '';
        });
      }
    }
  }

  Widget _backgroundPreview() {
    return PageView.builder(
      controller: _backgroundController,
      itemCount: _backgrounds.length,
      onPageChanged: (index) {
        setState(() => _selectedBackgroundIndex = index);
        _revealThumb(index);
      },
      itemBuilder: (context, index) => RepaintBoundary(
        key: index == _selectedBackgroundIndex ? _previewKey : null,
        child: _shareCard(
          data: _current,
          artworkUrlFuture: _artworkUrlFuture,
          background: _backgrounds[index],
        ),
      ),
    );
  }

  Widget _batchPreview() {
    return PageView.builder(
      controller: _itemController,
      itemCount: widget.items.length,
      onPageChanged: (index) => _selectItem(index, fromPager: true),
      itemBuilder: (context, index) {
        final look = index == _itemIndex ? null : _looks[index];
        final backgroundIndex =
            (look?.backgroundIndex ?? _selectedBackgroundIndex).clamp(
              0,
              _backgrounds.length - 1,
            );
        return RepaintBoundary(
          key: index == _itemIndex ? _previewKey : null,
          child: _shareCard(
            data: widget.items[index],
            artworkUrlFuture: _artworkUrlFutures[index],
            background: _backgrounds[backgroundIndex],
            fontSize: look?.fontSize ?? _fontSize,
            font: look?.font ?? _font,
            ink: look?.ink ?? _ink,
            decor: look?.decor ?? _decor,
            align: look?.align ?? _align,
          ),
        );
      },
    );
  }

  Widget _shareCard({
    required LyricShareData data,
    required Future<String?> artworkUrlFuture,
    required _ShareBackground background,
    double? fontSize,
    _ShareFont? font,
    _ShareInk? ink,
    _ShareDecor? decor,
    TextAlign? align,
  }) {
    return _LyricShareCard(
      data: data,
      artworkUrlFuture: artworkUrlFuture,
      background: background,
      fontSize: fontSize ?? _fontSize,
      font: font ?? _font,
      ink: ink ?? _ink,
      decor: decor ?? _decor,
      align: align ?? _align,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kashideFormScaffoldBackground(context),
      appBar: AppBar(
        backgroundColor: kashideFormScaffoldBackground(context),
        foregroundColor: kashidePrimaryText(context),
        elevation: 0,
        toolbarHeight: 44,
        centerTitle: true,
        title: _isBatch
            ? Text(
                '${widget.items.length}件の歌詞',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kashidePrimaryText(context),
                ),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _selectedAspectRatio.value,
                    child: _isBatch ? _batchPreview() : _backgroundPreview(),
                  ),
                ),
              ),
              if (_isBatch) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      tooltip: '前の歌詞',
                      onPressed: _itemIndex == 0
                          ? null
                          : () => _selectItem(_itemIndex - 1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${_itemIndex + 1} / ${widget.items.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: kashideSecondaryText(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _current.title.trim().isEmpty
                                ? '無題'
                                : _current.title.trim(),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: kashidePrimaryText(context),
                            ),
                          ),
                          if (_current.artist.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              _current.artist.trim(),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: kashideSecondaryText(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '次の歌詞',
                      onPressed: _itemIndex >= widget.items.length - 1
                          ? null
                          : () => _selectItem(_itemIndex + 1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('背景'),
                    icon: Icon(Icons.photo_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('文字'),
                    icon: Icon(Icons.auto_awesome_outlined, size: 16),
                  ),
                ],
                selected: {_editingText},
                onSelectionChanged: (selection) =>
                    setState(() => _editingText = selection.first),
                style: _quietSegmentStyle(context),
              ),
              SizedBox(height: _isBatch ? 8 : 16),
              SizedBox(
                height: 132,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: _editingText
                      ? _ShareTextTools(
                          fontSize: _fontSize,
                          font: _font,
                          ink: _ink,
                          decor: _decor,
                          align: _align,
                          onFontSize: _setFontSize,
                          onFont: (font) => setState(() {
                            _font = font;
                            _saveCurrentLook();
                          }),
                          onInk: (ink) => setState(() {
                            _ink = ink;
                            _saveCurrentLook();
                          }),
                          onDecor: (decor) => setState(() {
                            _decor = decor;
                            _saveCurrentLook();
                          }),
                          onAlign: (align) => setState(() {
                            _align = align;
                            _saveCurrentLook();
                          }),
                        )
                      : Column(
                          children: [
                            _AspectPicker(
                              selected: _selectedAspectRatio,
                              onChanged: (ratio) {
                                if (ratio == _selectedAspectRatio) return;
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedAspectRatio = ratio;
                                  _saveCurrentLook();
                                });
                              },
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 64,
                              child: ListView.separated(
                                controller: _thumbController,
                                scrollDirection: Axis.horizontal,
                                itemCount: _backgrounds.length + 1,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return _ShareThumb(
                                      onTap: _uploadBackground,
                                      child: const Center(
                                        child: Icon(
                                          Icons.add_photo_alternate_outlined,
                                          color: mainColor,
                                          size: 22,
                                        ),
                                      ),
                                    );
                                  }
                                  final backgroundIndex = index - 1;
                                  final background =
                                      _backgrounds[backgroundIndex];
                                  return _ShareThumb(
                                    selected:
                                        backgroundIndex ==
                                        _selectedBackgroundIndex,
                                    onTap: () =>
                                        _selectBackground(backgroundIndex),
                                    child: background.filePath == null
                                        ? Image.asset(
                                            background.assetPath!,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.file(
                                            File(background.filePath!),
                                            fit: BoxFit.cover,
                                          ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              SizedBox(height: _isBatch ? 10 : 22),
              Row(
                key: _shareActionsKey,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sharing ? null : _saveImage,
                      icon: _busyAction == 'save'
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFFF3D0DC)
                                    : const Color(0xFF4A2A34),
                              ),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(
                        _busyAction == 'save' ? '保存しています…' : '保存',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFF3D0DC)
                            : const Color(0xFF4A2A34),
                        side: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFFF3D0DC)
                              : const Color(0xFF4A2A34),
                        ),
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: const StadiumBorder(),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.standard,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sharing ? null : _shareImage,
                      icon: _busyAction == 'share'
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF4A2A34),
                              ),
                            )
                          : const Icon(Icons.ios_share_rounded),
                      label: Text(
                        _busyAction == 'share' ? '準備しています…' : 'シェア',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF3D0DC),
                        foregroundColor: const Color(0xFF4A2A34),
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: const StadiumBorder(),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.standard,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AspectPicker extends StatelessWidget {
  const _AspectPicker({required this.selected, required this.onChanged});

  final _ShareAspectRatio selected;
  final ValueChanged<_ShareAspectRatio> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final ratio in _ShareAspectRatio.values) ...[
          if (ratio != _ShareAspectRatio.feed45) const SizedBox(width: 8),
          _AspectMark(
            ratio: ratio,
            selected: ratio == selected,
            onTap: () => onChanged(ratio),
          ),
        ],
      ],
    );
  }
}

class _AspectMark extends StatelessWidget {
  const _AspectMark({
    required this.ratio,
    required this.selected,
    required this.onTap,
  });

  final _ShareAspectRatio ratio;
  final bool selected;
  final VoidCallback onTap;

  static const _frameHeight = 46.0;

  @override
  Widget build(BuildContext context) {
    final idle = kashidePrimaryText(context);
    const selectedColor = Color(0xFFFFF1F5);
    final frameWidth = _frameHeight * ratio.value;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: frameWidth,
        height: _frameHeight,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? selectedColor : idle.withValues(alpha: 0.72),
            width: selected ? 1.8 : 1.2,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            ratio.label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 12,
              height: 1,
              fontWeight: FontWeight.w600,
              color: selected ? selectedColor : idle.withValues(alpha: 0.92),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareThumb extends StatelessWidget {
  const _ShareThumb({
    required this.child,
    required this.onTap,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 48,
        height: 64,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFFF6D5E0) : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: ColoredBox(
            color: kashideSecondaryText(context).withValues(alpha: 0.12),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ShareTextTools extends StatelessWidget {
  const _ShareTextTools({
    required this.fontSize,
    required this.font,
    required this.ink,
    required this.decor,
    required this.align,
    required this.onFontSize,
    required this.onFont,
    required this.onInk,
    required this.onDecor,
    required this.onAlign,
  });

  final double fontSize;
  final _ShareFont font;
  final _ShareInk ink;
  final _ShareDecor decor;
  final TextAlign align;
  final ValueChanged<double> onFontSize;
  final ValueChanged<_ShareFont> onFont;
  final ValueChanged<_ShareInk> onInk;
  final ValueChanged<_ShareDecor> onDecor;
  final ValueChanged<TextAlign> onAlign;

  @override
  Widget build(BuildContext context) {
    final secondary = kashideSecondaryText(context);
    return Column(
      children: [
        Row(
          children: [
            _RoundToolButton(
              icon: Icons.remove,
              tooltip: '文字を小さく',
              onTap: fontSize <= 10 ? null : () => onFontSize(fontSize - 2),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${fontSize.round()}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kashidePrimaryText(context),
                ),
              ),
            ),
            _RoundToolButton(
              icon: Icons.add,
              tooltip: '文字を大きく',
              onTap: fontSize >= 32 ? null : () => onFontSize(fontSize + 2),
            ),
            const Spacer(),
            _RoundToolButton(
              icon: Icons.format_align_left,
              tooltip: '左寄せ',
              selected: align == TextAlign.left,
              onTap: () => onAlign(TextAlign.left),
            ),
            const SizedBox(width: 8),
            _RoundToolButton(
              icon: Icons.format_align_center,
              tooltip: '中央',
              selected: align == TextAlign.center,
              onTap: () => onAlign(TextAlign.center),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final option in _ShareFont.values) ...[
              if (option != _ShareFont.mincho) const SizedBox(width: 8),
              Expanded(
                child: _LookChip(
                  selected: font == option,
                  onTap: () => onFont(option),
                  child: Text(
                    option.label,
                    style: TextStyle(
                      fontFamily: option.family,
                      fontFamilyFallback: option.fallback,
                      fontWeight: option.weight,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final option in _ShareDecor.values) ...[
              if (option != _ShareDecor.plain) const SizedBox(width: 8),
              Expanded(
                child: _LookChip(
                  selected: decor == option,
                  onTap: () => onDecor(option),
                  child: Text(switch (option) {
                    _ShareDecor.plain => 'なし',
                    _ShareDecor.plate => '下地',
                    _ShareDecor.frame => '枠',
                  }, style: const TextStyle(fontSize: 13)),
                ),
              ),
            ],
            const SizedBox(width: 12),
            for (final option in _ShareInk.values) ...[
              if (option != _ShareInk.white) const SizedBox(width: 6),
              _InkDot(
                color: option.color,
                selected: ink == option,
                borderColor: secondary,
                onTap: () => onInk(option),
                size: 16,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _RoundToolButton extends StatelessWidget {
  const _RoundToolButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        backgroundColor: selected
            ? const Color(0x33F3D0DC)
            : kashideSecondaryText(context).withValues(alpha: 0.14),
        foregroundColor: !enabled
            ? kashideSecondaryText(context).withValues(alpha: 0.35)
            : selected
            ? const Color(0xFFF6D5E0)
            : kashidePrimaryText(context),
        disabledBackgroundColor: kashideSecondaryText(
          context,
        ).withValues(alpha: 0.08),
      ),
    );
  }
}

class _LookChip extends StatelessWidget {
  const _LookChip({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final border = selected ? const Color(0x66F3D0DC) : Colors.transparent;
    return Material(
      color: selected
          ? const Color(0x2EF3D0DC)
          : kashideSecondaryText(context).withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Center(
            child: IconTheme(
              data: IconThemeData(
                color: selected
                    ? const Color(0xFFF6D5E0)
                    : kashidePrimaryText(context),
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: selected
                      ? const Color(0xFFF6D5E0)
                      : kashidePrimaryText(context),
                  fontWeight: FontWeight.w600,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InkDot extends StatelessWidget {
  const _InkDot({
    required this.color,
    required this.selected,
    required this.borderColor,
    required this.onTap,
    this.size = 28,
  });

  final Color color;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: selected
                ? const Color(0xFFF6D5E0)
                : borderColor.withValues(alpha: 0.45),
            width: selected ? 2 : 1,
          ),
        ),
      ),
    );
  }
}

class _LyricShareCard extends StatelessWidget {
  const _LyricShareCard({
    required this.data,
    required this.artworkUrlFuture,
    required this.background,
    required this.fontSize,
    required this.font,
    required this.ink,
    required this.decor,
    required this.align,
  });

  final LyricShareData data;
  final Future<String?> artworkUrlFuture;
  final _ShareBackground background;
  final double fontSize;
  final _ShareFont font;
  final _ShareInk ink;
  final _ShareDecor decor;
  final TextAlign align;

  TextStyle get _lyricStyle {
    final lightOnPhoto = ink != _ShareInk.black;
    final useShadow = decor == _ShareDecor.plain;
    return TextStyle(
      color: ink.color,
      fontFamily: font.family,
      fontFamilyFallback: font.fallback,
      fontSize: fontSize,
      height: 1.65,
      fontWeight: font.weight,
      shadows: useShadow
          ? [
              Shadow(
                color: lightOnPhoto
                    ? const Color(0x99000000)
                    : const Color(0xCCFFFFFF),
                offset: const Offset(0, 2),
                blurRadius: 6,
              ),
            ]
          : null,
    );
  }

  Widget _decoratedLyrics(String lyrics) {
    final text = Text(lyrics, textAlign: align, style: _lyricStyle);
    return switch (decor) {
      _ShareDecor.plain => text,
      _ShareDecor.plate => DecoratedBox(
        decoration: BoxDecoration(
          color: ink == _ShareInk.black
              ? const Color(0xF2FFFFFF)
              : const Color(0x8C000000),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: text,
        ),
      ),
      _ShareDecor.frame => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: ink.color.withValues(alpha: 0.9),
            width: 1.4,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: text,
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: background.filePath == null
              ? Image.asset(background.assetPath!, fit: BoxFit.cover)
              : Image.file(File(background.filePath!), fit: BoxFit.cover),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Color(0x14000000), Color(0x99000000)],
              stops: [0, 0.42, 1],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 14),
          child: Column(
            children: [
              Expanded(
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.center,
                    child: _decoratedLyrics(data.lyrics.trim()),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ArtworkThumbnail(artworkUrlFuture: artworkUrlFuture),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          data.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            shadows: [
                              Shadow(color: Color(0x99000000), blurRadius: 8),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            shadows: [
                              Shadow(color: Color(0x99000000), blurRadius: 8),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.asset(
                      'images/kashide_app_icon.png',
                      width: 16,
                      height: 16,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Kashide',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      shadows: [
                        Shadow(color: Color(0x99000000), blurRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArtworkThumbnail extends StatelessWidget {
  const _ArtworkThumbnail({required this.artworkUrlFuture});

  final Future<String?> artworkUrlFuture;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: artworkUrlFuture,
      builder: (context, snapshot) {
        final url = snapshot.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: SizedBox.square(
            dimension: 40,
            child: url == null || url.isEmpty
                ? Container(
                    color: Colors.white24,
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  )
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: Colors.white24,
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
