import 'package:flutter/foundation.dart';

/// チュートリアル中にカード全体へ縦スライドのデモを載せるとき用。
class SwipeDeckTutorialCue extends ChangeNotifier {
  double _dragDy = 0;
  var _disposed = false;

  double get dragDy => _dragDy;

  set dragDy(double value) {
    if (_disposed || _dragDy == value) return;
    _dragDy = value;
    notifyListeners();
  }

  void reset({bool notify = true}) {
    if (_disposed || _dragDy == 0) return;
    _dragDy = 0;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
