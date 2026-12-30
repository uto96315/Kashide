import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// 背景の明るさから、歌詞用の黒オーバーレイ濃度を決める。
///
/// 明るい空は 62% まで暗くし、夜景はほとんど補正しない。
double cardScrimAlpha(double luminance) {
  const night = 0.18;
  const day = 0.52;
  final t = ((luminance - night) / (day - night)).clamp(0.0, 1.0);
  return 0.62 * t;
}

class CardImageLuminance {
  static final _cache = <String, Future<double>>{};

  static Future<double> ofAsset(String asset) {
    return _cache.putIfAbsent(asset, () => _sample(asset));
  }

  static Future<double> _sample(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: 32,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (bytes == null || bytes.lengthInBytes < 4) return 0.5;
      final pixels = bytes.buffer.asUint8List();
      final width = image.width;
      final height = image.height;
      if (width <= 0 || height <= 0) return 0.5;
      var sum = 0.0;
      var weightSum = 0.0;
      for (var y = 0; y < height; y++) {
        // 歌詞は写真の上側に乗る。下の暗い地面で平均が下がらないようにする。
        final weight = y < height * 0.62 ? 1.0 : 0.3;
        for (var x = 0; x < width; x++) {
          final i = (y * width + x) * 4;
          if (i + 2 >= pixels.length) break;
          final r = pixels[i] / 255;
          final g = pixels[i + 1] / 255;
          final b = pixels[i + 2] / 255;
          sum += (0.2126 * r + 0.7152 * g + 0.0722 * b) * weight;
          weightSum += weight;
        }
      }
      if (weightSum == 0) return 0.5;
      return sum / weightSum;
    } finally {
      image.dispose();
    }
  }
}
