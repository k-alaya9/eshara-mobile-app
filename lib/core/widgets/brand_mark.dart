import 'package:flutter/material.dart';

/// The logo's mark, from «Logo Final.pdf»: its colours and geometry in logo units (origin: the top of the mark, on its
/// vertical axis).
abstract final class BrandMark {
  static const teal = Color(0xFF2B899E);
  static const sky = Color(0xFF82CFE2);
  static const green = Color(0xFF39B54A);

  static const width = 264.1;
  static const height = 213.41;
  static const halfWidth = 132.05;
  static const apexes = [0.0, 57.81, 113.47];
  static const dotY = 193.64;
  static const dotRadius = 19.77;
  static const rightBar = Rect.fromLTRB(110.02, 40.39, halfWidth, 104.19);
  static const leftBar = Rect.fromLTRB(-halfWidth, 98.2, -110.02, 161.99);

  /// One chevron opened to [open] (0..1) around its spine: the left half, or the right one.
  static Path wing(double apex, double open, {required bool left}) {
    final x = halfWidth * open * (left ? -1 : 1);
    // The dark half tucks under the light one, as in the logo, so no seam shows on the spine.
    final spine = left ? 0.0 : -.6;
    return Path()
      ..moveTo(spine, apex)
      ..lineTo(x, apex + 40.39 * open)
      ..lineTo(x, apex + 24.06 + 39.81 * open)
      ..lineTo(spine, apex + 24.06)
      ..close();
  }

  /// The whole mark without the dot. Every outline turns the same way, so overlaps stay filled.
  static final Path outline = () {
    final path = Path();
    for (final apex in apexes) {
      path.addPolygon([
        Offset(-halfWidth, apex + 40.39),
        Offset(0, apex),
        Offset(halfWidth, apex + 40.39),
        Offset(halfWidth, apex + 63.87),
        Offset(0, apex + 24.06),
        Offset(-halfWidth, apex + 63.87),
      ], true);
    }
    for (final bar in [rightBar, leftBar]) {
      path.addPolygon([
        bar.topLeft,
        bar.topRight,
        bar.bottomRight,
        bar.bottomLeft,
      ], true);
    }
    return path;
  }();
}

/// Paints the finished mark, centred and as large as its canvas allows.
class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale =
        (size.width / BrandMark.width) < (size.height / BrandMark.height)
        ? size.width / BrandMark.width
        : size.height / BrandMark.height;
    canvas.save();
    canvas.translate(
      size.width / 2,
      (size.height - BrandMark.height * scale) / 2,
    );
    canvas.scale(scale);

    final teal = Paint()..color = BrandMark.teal;
    final sky = Paint()..color = BrandMark.sky;
    canvas.drawRect(BrandMark.rightBar, teal);
    canvas.drawRect(BrandMark.leftBar, sky);
    for (final apex in BrandMark.apexes) {
      canvas.drawPath(BrandMark.wing(apex, 1, left: false), teal);
      canvas.drawPath(BrandMark.wing(apex, 1, left: true), sky);
    }
    canvas.drawCircle(
      const Offset(0, BrandMark.dotY),
      BrandMark.dotRadius,
      Paint()..color = BrandMark.green,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) => false;
}
