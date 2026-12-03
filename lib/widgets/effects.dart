import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Slowly drifting aurora blobs behind every screen.
class AuroraBackground extends StatefulWidget {
  final Widget child;
  final List<Color>? colors;
  const AuroraBackground({super.key, required this.child, this.colors});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _AuroraPainter(
                _c,
                widget.colors ??
                    const [
                      AppColors.primary,
                      AppColors.teal,
                      AppColors.violet,
                      AppColors.sky,
                    ],
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final Animation<double> a;
  final List<Color> colors;
  _AuroraPainter(this.a, this.colors) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.bg);
    final t = a.value * 2 * math.pi;
    final spots = [
      [0.10, 0.06, 0.55, 0.0],
      [0.95, 0.18, 0.50, 1.7],
      [0.15, 0.62, 0.45, 3.1],
      [0.90, 0.88, 0.55, 4.4],
    ];
    for (var i = 0; i < spots.length; i++) {
      final s = spots[i];
      final c = Offset(
        size.width * (s[0] + 0.12 * math.sin(t + s[3])),
        size.height * (s[1] + 0.06 * math.cos(t * 1.3 + s[3])),
      );
      final r = size.width * s[2];
      final color = colors[i % colors.length];
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => false;
}

/// Frosted glass panel.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double opacity;
  final bool blur;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.opacity = 0.7,
    this.blur = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(
              alpha: opacity + 0.15 > 1 ? 1 : opacity + 0.15,
            ),
            Colors.white.withValues(alpha: opacity),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.2,
        ),
      ),
      child: child,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: softShadow(AppColors.primary, 0.08),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: content,
              )
            : content,
      ),
    );
  }
}

/// Interactive 3D tilt with moving glare. Uses raw pointer events so it never
/// steals scroll gestures from parent lists.
class Tilt3D extends StatefulWidget {
  final Widget child;
  final double maxAngle;
  final double radius;
  final VoidCallback? onTap;
  final bool glare;
  const Tilt3D({
    super.key,
    required this.child,
    this.maxAngle = 0.22,
    this.radius = 26,
    this.onTap,
    this.glare = true,
  });

  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> with SingleTickerProviderStateMixin {
  Offset _tilt = Offset.zero;
  Offset _from = Offset.zero;
  bool _down = false;
  late final AnimationController _back;

  @override
  void initState() {
    super.initState();
    // Created eagerly: a lazy controller would be first built inside
    // dispose() for cards that were never touched, which asserts.
    _back = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addListener(() {
        if (!mounted) return;
        final v = Curves.elasticOut.transform(_back.value);
        setState(() => _tilt = Offset.lerp(_from, Offset.zero, v)!);
      });
  }

  void _update(Offset local) {
    final size = context.size;
    if (size == null || size.isEmpty) return;
    final dx = ((local.dx / size.width) - 0.5) * 2;
    final dy = ((local.dy / size.height) - 0.5) * 2;
    _back.stop();
    setState(() => _tilt = Offset(dx.clamp(-1, 1), dy.clamp(-1, 1)));
  }

  void _release() {
    _down = false;
    _from = _tilt;
    _back.forward(from: 0);
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0016)
      ..rotateX(-_tilt.dy * widget.maxAngle)
      ..rotateY(_tilt.dx * widget.maxAngle);
    final scale = _down ? 0.97 : 1.0;
    return Listener(
      onPointerDown: (e) {
        _down = true;
        _update(e.localPosition);
      },
      onPointerMove: (e) => _update(e.localPosition),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: GestureDetector(
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 160),
          child: Transform(
            alignment: Alignment.center,
            transform: m,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                widget.child,
                if (widget.glare)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(widget.radius),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(-1 - _tilt.dx, -1 - _tilt.dy),
                              end: Alignment(1 - _tilt.dx, 1 - _tilt.dy),
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white.withValues(
                                  alpha: _tilt.distance * 0.18,
                                ),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              stops: const [0.2, 0.5, 0.8],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Springy press-to-shrink wrapper.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.95,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Staggered fade + slide entrance.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int delay;
  final Offset offset;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = 0,
    this.offset = const Offset(0, 0.12),
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween(begin: widget.offset, end: Offset.zero).animate(_a),
        child: widget.child,
      ),
    );
  }
}

/// 3D flip card: tap to see the back side.
class FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  const FlipCard({super.key, required this.front, required this.back});

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> {
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        setState(() => _flipped = !_flipped);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _flipped ? math.pi : 0),
        duration: const Duration(milliseconds: 750),
        curve: Curves.easeInOutBack,
        builder: (context, angle, _) {
          final showBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: widget.back,
                  )
                : widget.front,
          );
        },
      ),
    );
  }
}

/// Animated number counter.
class CountUp extends StatelessWidget {
  final double value;
  final TextStyle style;
  final int decimals;
  final String suffix;
  const CountUp({
    super.key,
    required this.value,
    required this.style,
    this.decimals = 0,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) =>
          Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
    );
  }
}

/// Moving shimmer highlight over text/widgets.
class Shimmer extends StatefulWidget {
  final Widget child;
  const Shimmer({super.key, required this.child});
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment(-2 + _c.value * 4, 0),
          end: Alignment(-1 + _c.value * 4, 0),
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.65),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(r),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Route with a depth (scale + fade + slide) transition.
class DepthRoute<R> extends PageRouteBuilder<R> {
  DepthRoute(Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) {
          final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: c,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(c),
              child: ScaleTransition(
                scale: Tween(begin: 0.94, end: 1.0).animate(c),
                child: child,
              ),
            ),
          );
        },
      );
}

/// Soft fade under the transparent status bar so scrolled content never
/// collides with the clock and system icons.
extension StatusBarScrim on Widget {
  Widget withStatusBarScrim(
    BuildContext context, {
    Color color = AppColors.bg,
  }) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        Positioned.fill(child: this),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top + 18,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.96),
                    color.withValues(alpha: 0.85),
                    color.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.7, 1],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
