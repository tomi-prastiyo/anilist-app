import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/yuyuyu_assets.dart';

class _FloralPetal {
  final double xFraction;
  final double yOffset;
  final double size;
  final double speed;
  final double swayAmplitude;
  final double swayPhase;
  final double rotationSpeed;
  final double alpha;
  final Path path;

  _FloralPetal({
    required this.xFraction,
    required this.yOffset,
    required this.size,
    required this.speed,
    required this.swayAmplitude,
    required this.swayPhase,
    required this.rotationSpeed,
    required this.alpha,
    required YuYuYuParticleStyle style,
  }) : path = _buildPetalPath(size, style);

  static Path _buildPetalPath(double size, YuYuYuParticleStyle style) {
    switch (style) {
      case YuYuYuParticleStyle.sakura:
        return Path()
          ..moveTo(0, -size)
          ..quadraticBezierTo(size * 0.85, -size * 0.2, size * 0.45, size * 0.75)
          ..lineTo(0, size * 0.42)
          ..lineTo(-size * 0.45, size * 0.75)
          ..quadraticBezierTo(-size * 0.85, -size * 0.2, 0, -size)
          ..close();
      case YuYuYuParticleStyle.morningGlory:
        return Path()
          ..moveTo(0, size * 0.85)
          ..quadraticBezierTo(-size * 0.95, 0, -size * 0.48, -size * 0.72)
          ..quadraticBezierTo(0, -size * 0.95, size * 0.48, -size * 0.72)
          ..quadraticBezierTo(size * 0.95, 0, 0, size * 0.85)
          ..close();
      case YuYuYuParticleStyle.hibiscus:
        return Path()
          ..addOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: size * 1.18,
              height: size * 1.64,
            ),
          );
      case YuYuYuParticleStyle.bellflower:
        return Path()
          ..moveTo(0, -size)
          ..quadraticBezierTo(size * 0.72, -size * 0.15, 0, size * 0.95)
          ..quadraticBezierTo(-size * 0.72, -size * 0.15, 0, -size)
          ..close();
      case YuYuYuParticleStyle.iris:
        return Path()
          ..moveTo(0, -size * 1.15)
          ..quadraticBezierTo(size * 0.48, -size * 0.10, 0, size * 1.05)
          ..quadraticBezierTo(-size * 0.48, -size * 0.10, 0, -size * 1.15)
          ..close();
      case YuYuYuParticleStyle.rose:
        return Path()
          ..moveTo(0, -size * 0.92)
          ..cubicTo(
            size * 0.85,
            -size * 0.48,
            size * 0.76,
            size * 0.65,
            0,
            size * 0.95,
          )
          ..cubicTo(
            -size * 0.76,
            size * 0.65,
            -size * 0.85,
            -size * 0.48,
            0,
            -size * 0.92,
          )
          ..close();
      case YuYuYuParticleStyle.wisteria:
        return Path()
          ..moveTo(0, -size * 1.08)
          ..cubicTo(
            size * 0.45,
            -size * 0.35,
            size * 0.52,
            size * 0.55,
            0,
            size * 0.96,
          )
          ..cubicTo(
            -size * 0.52,
            size * 0.55,
            -size * 0.45,
            -size * 0.35,
            0,
            -size * 1.08,
          )
          ..close();
      case YuYuYuParticleStyle.leaf:
        return Path()
          ..moveTo(0, -size * 1.05)
          ..quadraticBezierTo(size * 0.72, -size * 0.25, size * 0.28, size * 0.68)
          ..lineTo(0, size * 0.95)
          ..lineTo(-size * 0.28, size * 0.68)
          ..quadraticBezierTo(-size * 0.72, -size * 0.25, 0, -size * 1.05)
          ..close();
      case YuYuYuParticleStyle.blossom:
        return Path()
          ..moveTo(0, -size * 0.95)
          ..cubicTo(
            size * 0.90,
            -size * 0.70,
            size * 0.90,
            size * 0.55,
            0,
            size * 0.82,
          )
          ..cubicTo(
            -size * 0.90,
            size * 0.55,
            -size * 0.90,
            -size * 0.70,
            0,
            -size * 0.95,
          )
          ..close();
    }
  }
}

/// Lightweight calm drifting floral petals overlay tailored to each YuYuYu heroine.
class SakuraPetalsOverlay extends StatefulWidget {
  final Color petalColor;
  final YuYuYuParticleStyle particleStyle;
  final int petalCount;

  const SakuraPetalsOverlay({
    super.key,
    this.petalColor = const Color(0xFFF472B6),
    this.particleStyle = YuYuYuParticleStyle.sakura,
    this.petalCount = 6,
  });

  @override
  State<SakuraPetalsOverlay> createState() => _SakuraPetalsOverlayState();
}

class _SakuraPetalsOverlayState extends State<SakuraPetalsOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_FloralPetal> _petals;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
    _petals = _generatePetals(widget.petalCount, widget.particleStyle);
  }

  @override
  void didUpdateWidget(covariant SakuraPetalsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleStyle != widget.particleStyle ||
        oldWidget.petalCount != widget.petalCount) {
      _petals = _generatePetals(widget.petalCount, widget.particleStyle);
    }
  }

  List<_FloralPetal> _generatePetals(int count, YuYuYuParticleStyle style) {
    final rng = math.Random(20800);
    return List.generate(count, (_) {
      return _FloralPetal(
        xFraction: rng.nextDouble(),
        yOffset: rng.nextDouble(),
        size: 5.0 + rng.nextDouble() * 4.0,
        speed: 0.65 + rng.nextDouble() * 0.50,
        swayAmplitude: 12.0 + rng.nextDouble() * 14.0,
        swayPhase: rng.nextDouble() * math.pi * 2,
        rotationSpeed: (rng.nextBool() ? 1 : -1) * (0.9 + rng.nextDouble() * 1.4),
        alpha: 0.10 + rng.nextDouble() * 0.12,
        style: style,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FloralPetalPainter(
            animation: _controller,
            petals: _petals,
            baseColor: widget.petalColor,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _FloralPetalPainter extends CustomPainter {
  final Animation<double> animation;
  final List<_FloralPetal> petals;
  final Color baseColor;
  final Paint _paint = Paint()..style = PaintingStyle.fill;

  _FloralPetalPainter({
    required this.animation,
    required this.petals,
    required this.baseColor,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final progress = animation.value;
    for (final p in petals) {
      final t = (progress * p.speed + p.yOffset) % 1.0;
      final y = t * (size.height + 40) - 20;
      final sway = math.sin(progress * math.pi * 2 * p.speed + p.swayPhase) * p.swayAmplitude;
      final x = p.xFraction * size.width + sway;
      final angle = progress * math.pi * 2 * p.rotationSpeed + p.swayPhase;

      _paint.color = baseColor.withValues(alpha: p.alpha);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawPath(p.path, _paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FloralPetalPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor || oldDelegate.petals != petals;
}
