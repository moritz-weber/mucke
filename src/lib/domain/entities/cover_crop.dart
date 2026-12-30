import 'dart:math';
import 'dart:ui';

/// A rectangular image selection, normalized to the source image bounds.
class CoverCrop {
  const CoverCrop({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  })  : assert(left >= 0 && left < right && right <= 1),
        assert(top >= 0 && top < bottom && bottom <= 1);

  factory CoverCrop.fromRect(Rect rect) {
    final left = min(rect.left, rect.right).clamp(0.0, 1.0);
    final right = max(rect.left, rect.right).clamp(0.0, 1.0);
    final top = min(rect.top, rect.bottom).clamp(0.0, 1.0);
    final bottom = max(rect.top, rect.bottom).clamp(0.0, 1.0);
    return CoverCrop(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
    );
  }

  factory CoverCrop.fromList(List<double> values) {
    assert(values.length == 4);
    return CoverCrop.fromRect(Rect.fromLTRB(values[0], values[1], values[2], values[3]));
  }

  final double left;
  final double top;
  final double right;
  final double bottom;

  Rect toRect() => Rect.fromLTRB(left, top, right, bottom);

  List<double> toList() => [left, top, right, bottom];

  static const CoverCrop full = CoverCrop(
    left: 0,
    top: 0,
    right: 1,
    bottom: 1,
  );
}
