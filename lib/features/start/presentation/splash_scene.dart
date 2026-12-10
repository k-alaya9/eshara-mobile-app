import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/widgets/brand_mark.dart';
import 'splash_logo_glyphs.dart';

/// The logo's colours and the night background of the launch (the native launch screens use the same night).
abstract final class SplashPalette {
  static const night = Color(0xFF071A21);
  static const deep = Color(0xFF0C3440);
  static const teal = BrandMark.teal;
  static const sky = BrandMark.sky;
  static const green = BrandMark.green;
}

/// Where the logo sits on the screen. [compact] (0..1) moves it up to leave room for an offline or error message.
class SplashLayout {
  factory SplashLayout.of(Size size, EdgeInsets padding, double compact) {
    final markWidth = math.min(
      (size.width * .54).clamp(120.0, 250.0),
      size.height * .26,
    );
    final full = markWidth / _markWidth;
    final scale = ui.lerpDouble(full, full * .74, compact)!;
    final fullHeight = _lockupHeight * full + _namesGap + namesHeight;
    final centred = (size.height - fullHeight) / 2 - size.height * .03;
    final top = ui.lerpDouble(centred, padding.top + 20, compact)!;
    return SplashLayout._(scale, Offset(size.width / 2, top));
  }

  const SplashLayout._(this.scale, this.origin);

  static const namesHeight = 64.0;
  static const _namesGap = 18.0;
  static const _markWidth = 264.1;
  static const _lockupHeight = 298.3;

  /// Screen pixels per logo unit.
  final double scale;

  /// The top of the mark, on its axis.
  final Offset origin;

  /// The top of the product name under the logo.
  double get namesTop => origin.dy + _lockupHeight * scale + _namesGap;

  /// The top of the message area.
  double get panelTop => namesTop + namesHeight;

  Offset get dotCentre => origin + Offset(0, BrandMark.dotY * scale);
}

/// The logo's geometry, in logo units (origin: the top of the mark, on its axis).
abstract final class _Mark {
  static const halfWidth = BrandMark.halfWidth;

  /// The middle of the ribbon: the logo is one continuous «S», and the light runs along it.
  static final ui.PathMetric ribbon =
      (Path()..addPolygon(const [
            Offset(-halfWidth, 52.13),
            Offset(0, 12.03),
            Offset(121, 48.77),
            Offset(121, 106.58),
            Offset(0, 69.84),
            Offset(-121, 106.58),
            Offset(-121, 162.24),
            Offset(0, 125.5),
            Offset(halfWidth, 165.6),
          ], false))
          .computeMetrics()
          .first;

  static final words = signalWordGlyphs.map(_parse).toList(growable: false);
  static final tagline = signalTaglineGlyphs
      .map(_parse)
      .toList(growable: false);

  static Path _parse(String data) {
    final path = Path();
    final tokens = data.split(' ');
    double at(int i) => double.parse(tokens[i]);
    for (var i = 0; i < tokens.length;) {
      switch (tokens[i]) {
        case 'M':
          path.moveTo(at(i + 1), at(i + 2));
          i += 3;
        case 'L':
          path.lineTo(at(i + 1), at(i + 2));
          i += 3;
        case 'C':
          path.cubicTo(
            at(i + 1),
            at(i + 2),
            at(i + 3),
            at(i + 4),
            at(i + 5),
            at(i + 6),
          );
          i += 7;
        default:
          path.close();
          i += 1;
      }
    }
    return path;
  }
}

/// The launch film, drawn in one painter.
///
/// [intro]: the green dot of the native launch screen drops into place and fires the three chevrons; the ribbon joins
/// them into the «S», light runs along it, and the wordmark rises. [idle] loops the dot's signal while the session is
/// restored. [exit]: the chevrons fly off and the dot bursts open onto the app.
class SplashScene extends CustomPainter {
  SplashScene({
    required this.intro,
    required this.idle,
    required this.exit,
    required this.compact,
    required this.padding,
    required this.appBackground,
  }) : super(repaint: Listenable.merge([intro, idle, exit, compact]));

  final Animation<double> intro;
  final Animation<double> idle;
  final Animation<double> exit;
  final Animation<double> compact;
  final EdgeInsets padding;

  /// What the dot opens onto: the background of the next screen.
  final Color appBackground;

  /// The size of the dot on the native launch screens.
  static const _nativeDotRadius = 13.0;

  /// When the dot fires each chevron, bottom first.
  static const _launches = [.20, .28, .36];

  /// Each signal wave leaving the dot: when it starts, on the intro's clock.
  static const _waves = [.20, .28, .36, .80];
  static const _waveLength = .34;

  static double _span(
    double t,
    double from,
    double to, [
    Curve curve = Curves.linear,
  ]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final t = intro.value;
    final out = exit.value;
    final layout = SplashLayout.of(size, padding, compact.value);
    final reach = size.longestSide * .85;

    final dropped = _span(t, .06, .20, Curves.easeInOutCubic);
    final dotCentre = Offset.lerp(
      size.center(Offset.zero),
      layout.dotCentre,
      dropped,
    )!;
    final rings = _ringRadii(t, reach);

    _background(canvas, size, layout, t);
    _grid(canvas, size, dotCentre, rings);
    _rings(canvas, dotCentre, rings);

    canvas.save();
    canvas.translate(layout.origin.dx, layout.origin.dy);
    canvas.scale(layout.scale);
    _mark(canvas, t, out, size.height / layout.scale);
    _comet(canvas, t, out);
    _shine(canvas, t, out);
    _wordmark(canvas, t, out);
    canvas.restore();

    _dot(canvas, dotCentre, layout, t, dropped);
    _burst(canvas, size, dotCentre, layout, out);
  }

  /// The wave fronts on screen, each with its strength (radius, strength).
  List<(double, double)> _ringRadii(double t, double reach) {
    final fronts = <(double, double)>[];
    for (final start in _waves) {
      final age = (t - start) / _waveLength;
      if (age > 0 && age < 1) {
        fronts.add((
          Curves.easeOutCubic.transform(age) * reach,
          math.pow(1 - age, 1.6).toDouble(),
        ));
      }
    }
    if (t >= 1 && idle.value > 0) {
      for (final phase in [idle.value, (idle.value + .5) % 1]) {
        fronts.add((
          Curves.easeOut.transform(phase) * reach * .55,
          (1 - phase) * .55,
        ));
      }
    }
    return fronts;
  }

  void _background(Canvas canvas, Size size, SplashLayout layout, double t) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = SplashPalette.night);
    final bloom = _span(t, .16, .72, Curves.easeOut);
    if (bloom == 0) return;
    final breath = t >= 1 ? math.sin(idle.value * math.pi * 2) * .08 : 0.0;
    final centre = layout.origin + Offset(0, 96 * layout.scale);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          centre,
          size.longestSide * (.46 + breath * .4),
          [
            SplashPalette.deep.withValues(alpha: bloom),
            SplashPalette.deep.withValues(alpha: bloom * .35),
            SplashPalette.night.withValues(alpha: 0),
          ],
          const [0, .45, 1],
        ),
    );
  }

  /// A faint field of points, like a network seen from far above; each signal wave lights it as it passes.
  void _grid(
    Canvas canvas,
    Size size,
    Offset source,
    List<(double, double)> rings,
  ) {
    const gap = 30.0;
    final resting = _span(intro.value, .14, .5) * .1;
    final paint = Paint();
    final columns = (size.width / gap).ceil();
    final rows = (size.height / gap).ceil();
    final offsetX = (size.width - (columns - 1) * gap) / 2;
    final offsetY = (size.height - (rows - 1) * gap) / 2;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < columns; x++) {
        final point = Offset(offsetX + x * gap, offsetY + y * gap);
        final distance = (point - source).distance;
        var lit = 0.0;
        for (final (radius, strength) in rings) {
          final d = (distance - radius) / 46;
          if (d.abs() < 3) lit = math.max(lit, math.exp(-d * d) * strength);
        }
        final alpha = resting + lit * .85;
        if (alpha < .01) continue;
        paint.color = Color.lerp(
          SplashPalette.teal,
          SplashPalette.sky,
          lit,
        )!.withValues(alpha: alpha.clamp(0.0, 1.0));
        canvas.drawCircle(point, 1 + lit * 1.3, paint);
      }
    }
  }

  void _rings(Canvas canvas, Offset centre, List<(double, double)> rings) {
    final paint = Paint()..style = PaintingStyle.stroke;
    for (final (radius, strength) in rings) {
      paint
        ..strokeWidth = 1 + strength * 1.6
        ..color = SplashPalette.sky.withValues(alpha: strength * .4);
      canvas.drawCircle(centre, radius, paint);
    }
  }

  void _mark(Canvas canvas, double t, double out, double screenHeight) {
    final tealPaint = Paint()..color = SplashPalette.teal;
    final skyPaint = Paint()..color = SplashPalette.sky;
    final charge = math.sin(_span(t, .74, .98) * math.pi);

    if (charge > 0) {
      canvas.drawPath(
        BrandMark.outline,
        Paint()
          ..color = SplashPalette.sky.withValues(alpha: charge * .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
    }

    // On the way out the ribbon leaves from the top down, each piece just after the one above it.
    double away(double delay) =>
        -screenHeight * _span(out, delay, .45 + delay, Curves.easeInCubic);

    canvas.saveLayer(
      null,
      Paint()..color = Colors.white.withValues(alpha: 1 - _span(out, .25, .6)),
    );

    // The ribbon's two uprights close the chevrons into the «S», one after the other.
    final right = _span(t, .50, .62, Curves.easeInOutCubic);
    final left = _span(t, .58, .70, Curves.easeInOutCubic);
    canvas.save();
    canvas.translate(0, away(.05));
    if (right > 0) {
      final bar = BrandMark.rightBar;
      canvas.drawRect(
        Rect.fromLTRB(
          bar.left,
          bar.top,
          bar.right,
          bar.top + bar.height * right,
        ),
        tealPaint,
      );
    }
    canvas.restore();
    canvas.save();
    canvas.translate(0, away(.15));
    if (left > 0) {
      final bar = BrandMark.leftBar;
      canvas.drawRect(
        Rect.fromLTRB(
          bar.left,
          bar.top,
          bar.right,
          bar.top + bar.height * left,
        ),
        skyPaint,
      );
    }
    canvas.restore();

    for (var i = 0; i < 3; i++) {
      // Index 0 is the top chevron; the bottom one (index 2) is fired first.
      final start = _launches[2 - i];
      final raw = _span(t, start, start + .2);
      if (raw == 0) continue;
      final flight = Curves.easeOutBack.transform(raw);
      final open = Curves.easeOutQuart.transform(_span(raw, .1, 1));
      final apex = BrandMark.apexes[i];
      final y = ui.lerpDouble(BrandMark.dotY - 12, apex, flight)! - apex;
      canvas.save();
      canvas.translate(0, y + away(i * .1));
      canvas.drawPath(BrandMark.wing(apex, open, left: false), tealPaint);
      canvas.drawPath(BrandMark.wing(apex, open, left: true), skyPaint);
      canvas.restore();
    }
    canvas.restore();

    if (charge > 0 && out == 0) {
      canvas.drawPath(
        BrandMark.outline,
        Paint()..color = Colors.white.withValues(alpha: charge * .28),
      );
    }
  }

  /// A point of light running the whole length of the «S».
  void _comet(Canvas canvas, double t, double out) {
    final run = _span(t, .60, .84, Curves.easeInOutSine);
    if (run == 0 || run == 1 || out > 0) return;
    const tail = 190.0;
    const pieces = 12;
    final metric = _Mark.ribbon;
    final head = run * (metric.length + tail);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 15
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    for (var i = 0; i < pieces; i++) {
      final from = head - tail * (1 - i / pieces);
      final to = head - tail * (1 - (i + 1) / pieces);
      if (to <= 0 || from >= metric.length) continue;
      final piece = metric.extractPath(
        math.max(from, 0),
        math.min(to, metric.length),
      );
      final strength = (i + 1) / pieces;
      canvas.drawPath(
        piece,
        glow..color = SplashPalette.sky.withValues(alpha: strength * .6),
      );
      canvas.drawPath(
        piece,
        core..color = Colors.white.withValues(alpha: strength * strength),
      );
    }
  }

  /// One slanted band of light across the finished mark.
  void _shine(Canvas canvas, double t, double out) {
    final sweep = _span(t, .82, .98, Curves.easeInOut);
    if (sweep == 0 || sweep == 1 || out > 0) return;
    final x = ui.lerpDouble(-230, 230, sweep)!;
    canvas.save();
    canvas.clipPath(BrandMark.outline);
    canvas.translate(x, 90);
    canvas.rotate(.42);
    const band = Rect.fromLTRB(-42, -240, 42, 240);
    canvas.drawRect(
      band,
      Paint()
        ..shader = ui.Gradient.linear(
          band.centerLeft,
          band.centerRight,
          [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .75),
            Colors.white.withValues(alpha: 0),
          ],
          const [0, .5, 1],
        ),
    );
    canvas.restore();
  }

  void _wordmark(Canvas canvas, double t, double out) {
    final fade = 1 - _span(out, 0, .3);
    if (fade == 0) return;

    const wordTop = 232.0;
    const wordBottom = 302.0;
    final letter = Paint();
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(-300, wordTop, 300, wordBottom));
    for (var i = 0; i < _Mark.words.length; i++) {
      final start = .64 + i * .028;
      final raw = _span(t, start, start + .17);
      if (raw == 0) continue;
      letter.color = Colors.white.withValues(alpha: _span(raw, 0, .5) * fade);
      canvas.save();
      canvas.translate(0, (1 - Curves.easeOutBack.transform(raw)) * 66);
      canvas.drawPath(_Mark.words[i], letter);
      canvas.restore();
    }
    canvas.restore();

    for (var i = 0; i < _Mark.tagline.length; i++) {
      final start = .80 + i * .006;
      final raw = _span(t, start, start + .1, Curves.easeOutCubic);
      if (raw == 0) continue;
      final glyph = _Mark.tagline[i];
      // The letters close in on their final spacing from a wider one.
      final centre = glyph.getBounds().center.dx;
      letter.color = SplashPalette.sky.withValues(alpha: raw * fade);
      canvas.save();
      canvas.translate(centre * (1 - raw) * .22, 0);
      canvas.drawPath(glyph, letter);
      canvas.restore();
    }
  }

  void _dot(
    Canvas canvas,
    Offset centre,
    SplashLayout layout,
    double t,
    double dropped,
  ) {
    final finalRadius = BrandMark.dotRadius * layout.scale;
    var radius = ui.lerpDouble(_nativeDotRadius, finalRadius, dropped)!;

    // A breath in before it drops, then a kick each time it fires a chevron.
    radius *= 1 + math.sin(_span(t, 0, .07) * math.pi) * .3;
    for (final start in _launches) {
      radius *=
          1 + math.sin(_span(t, start - .012, start + .05) * math.pi) * .26;
    }
    if (t >= 1) radius *= 1 + math.sin(idle.value * math.pi * 2) * .06;

    canvas.drawCircle(
      centre,
      radius * 2.1,
      Paint()
        ..shader = ui.Gradient.radial(centre, radius * 2.1, [
          SplashPalette.green.withValues(alpha: .5),
          SplashPalette.green.withValues(alpha: 0),
        ]),
    );
    canvas.drawCircle(centre, radius, Paint()..color = SplashPalette.green);
  }

  /// The dot opens until it fills the screen with the next screen's background.
  void _burst(
    Canvas canvas,
    Size size,
    Offset centre,
    SplashLayout layout,
    double out,
  ) {
    final open = _span(out, .3, 1, Curves.easeInCubic);
    if (open == 0) return;
    final radius = ui.lerpDouble(
      BrandMark.dotRadius * layout.scale,
      size.longestSide * 1.25,
      open,
    )!;
    final colour = Color.lerp(
      SplashPalette.green,
      appBackground,
      _span(open, 0, .3),
    )!;
    canvas.drawCircle(centre, radius, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(SplashScene old) =>
      old.padding != padding || old.appBackground != appBackground;
}
