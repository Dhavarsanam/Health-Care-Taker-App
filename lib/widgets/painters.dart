import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Animated circular progress with gradient stroke and glowing tip.
class RingProgress extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final List<Color> colors;
  final Widget? center;
  final Color track;
  const RingProgress({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 12,
    this.colors = const [Color(0xFF8B8CFF), Color(0xFF2DD4BF)],
    this.center,
    this.track = const Color(0x22FFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, stroke, colors, track),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final List<Color> colors;
  final Color track;
  _RingPainter(this.v, this.stroke, this.colors, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (v <= 0) return;
    final sweep = 2 * math.pi * v;
    final p = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: [colors.first, colors.last, colors.first],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, p);
    final tip = Offset(
      c.dx + r * math.cos(-math.pi / 2 + sweep),
      c.dy + r * math.sin(-math.pi / 2 + sweep),
    );
    canvas.drawCircle(
      tip,
      stroke * 0.9,
      Paint()
        ..color = colors.last.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(tip, stroke * 0.32, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.v != v;
}

/// Smooth animated line chart with gradient fill, optional second series.
class VitalChart extends StatelessWidget {
  final List<double> values;
  final List<double>? values2;
  final List<String> labels;
  final List<Color> colors;
  final double height;
  const VitalChart({
    super.key,
    required this.values,
    this.values2,
    required this.labels,
    required this.colors,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('No readings yet', style: T.sub)),
      );
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(Object.hashAll([...values, ...?values2])),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _ChartPainter(values, values2, labels, colors, t),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> a;
  final List<double>? b;
  final List<String> labels;
  final List<Color> colors;
  final double t;
  _ChartPainter(this.a, this.b, this.labels, this.colors, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 24.0, top = 12.0, right = 8.0;
    final w = size.width - left - right;
    final h = size.height - bottom - top;
    final all = [...a, ...?b];
    var minV = all.reduce(math.min);
    var maxV = all.reduce(math.max);
    final pad = (maxV - minV).abs() < 1 ? 5.0 : (maxV - minV) * 0.25;
    minV -= pad;
    maxV += pad;

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = top + h * i / 3;
      for (double x = left; x < left + w; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), grid);
      }
      final val = maxV - (maxV - minV) * i / 3;
      _text(
        canvas,
        val.toStringAsFixed(0),
        Offset(0, y - 7),
        AppColors.sub,
        10,
      );
    }

    Offset pt(int i, double v, int n) => Offset(
      left + (n == 1 ? w / 2 : w * i / (n - 1)),
      top + h * (1 - (v - minV) / (maxV - minV)),
    );

    void series(List<double> vals, Color c1, Color c2, bool fill) {
      final n = vals.length;
      final pts = [for (var i = 0; i < n; i++) pt(i, vals[i], n)];
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < n; i++) {
        final p0 = pts[i - 1], p1 = pts[i];
        final cx = (p0.dx + p1.dx) / 2;
        path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
      }
      // reveal clip
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, left + w * t + 6, size.height));
      if (fill) {
        final area = Path.from(path)
          ..lineTo(pts.last.dx, top + h)
          ..lineTo(pts.first.dx, top + h)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c1.withValues(alpha: 0.32), c2.withValues(alpha: 0.0)],
            ).createShader(Rect.fromLTWH(left, top, w, h)),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = c2.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [c1, c2],
          ).createShader(Rect.fromLTWH(left, top, w, h))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.2,
      );
      for (var i = 0; i < n; i++) {
        final last = i == n - 1;
        canvas.drawCircle(
          pts[i],
          last ? 6.5 : 4,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(pts[i], last ? 4 : 2.4, Paint()..color = c2);
      }
      canvas.restore();
    }

    series(a, colors.first, colors.last, true);
    if (b != null && b!.isNotEmpty) {
      series(
        b!,
        colors.last.withValues(alpha: 0.6),
        colors.first.withValues(alpha: 0.7),
        false,
      );
    }

    final n = labels.length;
    final step = (n / 6).ceil().clamp(1, 99);
    for (var i = 0; i < n; i += step) {
      final x = left + (n == 1 ? w / 2 : w * i / (n - 1));
      _text(
        canvas,
        labels[i],
        Offset(x - 12, size.height - 16),
        AppColors.sub,
        10,
      );
    }
  }

  void _text(Canvas c, String s, Offset o, Color color, double fs) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: fs,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter o) => o.t != t || o.a != a;
}

/// Tiny sparkline for cards.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  const Sparkline({super.key, required this.values, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SparkPainter(values, color),
    size: const Size(double.infinity, 34),
  );
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  _SparkPainter(this.v, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final minV = v.reduce(math.min), maxV = v.reduce(math.max);
    final range = (maxV - minV).abs() < 0.001 ? 1 : maxV - minV;
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = size.width * i / (v.length - 1);
      final y = size.height * (1 - (v[i] - minV) / range) * 0.85 + 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter o) => o.v != v;
}

/// Extruded, rotating, beating 3D heart.
class Heart3D extends StatefulWidget {
  final double size;
  const Heart3D({super.key, this.size = 120});
  @override
  State<Heart3D> createState() => _Heart3DState();
}

class _Heart3DState extends State<Heart3D> with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    _beat.dispose();
    super.dispose();
  }

  double _beatScale(double t) {
    // lub-dub
    double pulse(double x, double c, double w) =>
        math.exp(-math.pow((x - c) / w, 2).toDouble());
    return 1 + 0.10 * pulse(t, 0.12, 0.06) + 0.06 * pulse(t, 0.32, 0.06);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_spin, _beat]),
      builder: (_, _) {
        final angle = math.sin(_spin.value * 2 * math.pi) * 0.65;
        final s = _beatScale(_beat.value);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateY(angle)
            ..scaleByDouble(s, s, s, 1),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(painter: _HeartPainter(angle)),
          ),
        );
      },
    );
  }
}

Path heartPath(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(w * 0.5, h * 0.28)
    ..cubicTo(w * 0.2, h * -0.02, w * -0.22, h * 0.42, w * 0.5, h * 0.92)
    ..cubicTo(w * 1.22, h * 0.42, w * 0.8, h * -0.02, w * 0.5, h * 0.28)
    ..close();
}

class _HeartPainter extends CustomPainter {
  final double angle;
  _HeartPainter(this.angle);

  @override
  void paint(Canvas canvas, Size size) {
    final path = heartPath(size);
    // soft floor shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 1.02),
        width: size.width * 0.55,
        height: size.height * 0.08,
      ),
      Paint()
        ..color = const Color(0xFFE11D48).withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // extrusion layers
    const depth = 12;
    for (var i = depth; i > 0; i--) {
      canvas.save();
      canvas.translate(-math.sin(angle) * i * 1.1, i * 0.35);
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF881337),
            const Color(0xFFBE123C),
            1 - i / depth,
          )!,
      );
      canvas.restore();
    }
    // front face
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF8FA3), Color(0xFFF43F5E), Color(0xFFBE123C)],
        ).createShader(rect),
    );
    // specular highlight moving with rotation
    canvas.save();
    canvas.clipPath(path);
    final hl = Offset(size.width * (0.32 - angle * 0.25), size.height * 0.3);
    canvas.drawCircle(
      hl,
      size.width * 0.28,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.75),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: hl, radius: size.width * 0.28)),
    );
    // ECG line across the heart
    final ecg = Path()
      ..moveTo(0, size.height * 0.52)
      ..lineTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.38, size.height * 0.38)
      ..lineTo(size.width * 0.47, size.height * 0.68)
      ..lineTo(size.width * 0.55, size.height * 0.30)
      ..lineTo(size.width * 0.62, size.height * 0.52)
      ..lineTo(size.width, size.height * 0.52);
    canvas.drawPath(
      ecg,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.03
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeartPainter o) => o.angle != angle;
}

/// Expanding ripple rings (used behind SOS button).
class PulseRings extends StatefulWidget {
  final Color color;
  final double size;
  final bool active;
  const PulseRings({
    super.key,
    required this.color,
    this.size = 260,
    this.active = true,
  });
  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _RingsPainter(_c, widget.color, widget.active ? 1.0 : 0.6),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  final Animation<double> a;
  final Color color;
  final double speed;
  _RingsPainter(this.a, this.color, this.speed) : super(repaint: a);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final t = (a.value + i / 3) % 1;
      final r = size.width * 0.28 + size.width * 0.22 * t;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = color.withValues(alpha: (1 - t) * 0.35 * speed)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
