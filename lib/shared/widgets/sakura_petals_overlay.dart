import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/madoka_assets.dart';
import '../../core/constants/pripri_assets.dart';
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
    PriPriParticleStyle? pripriStyle,
    MadokaParticleStyle? madokaStyle,
  }) : path = madokaStyle != null
            ? _buildMadokaPath(size, madokaStyle)
            : (pripriStyle != null
                ? _buildPriPriPath(size, pripriStyle)
                : _buildPetalPath(size, style));

  static Path _buildMadokaPath(double size, MadokaParticleStyle style) {
    switch (style) {
      case MadokaParticleStyle.soulGemShard:
        return Path()
          ..moveTo(0, -size * 1.25)
          ..lineTo(size * 0.72, -size * 0.08)
          ..lineTo(0, size * 1.22)
          ..lineTo(-size * 0.68, size * 0.06)
          ..close();
      case MadokaParticleStyle.blackFeather:
        return Path()
          ..moveTo(0, -size * 1.45)
          ..cubicTo(
            size * 0.56,
            -size * 0.52,
            size * 0.36,
            size * 0.65,
            0,
            size * 1.25,
          )
          ..cubicTo(
            -size * 0.16,
            size * 0.55,
            -size * 0.42,
            -size * 0.46,
            0,
            -size * 1.45,
          )
          ..close();
      case MadokaParticleStyle.crimsonRibbon:
        return Path()
          ..moveTo(-size * 1.15, -size * 0.45)
          ..cubicTo(
            -size * 0.35,
            -size * 0.95,
            size * 0.35,
            size * 0.25,
            size * 1.15,
            -size * 0.18,
          )
          ..lineTo(size * 0.95, size * 0.35)
          ..cubicTo(
            size * 0.25,
            size * 0.75,
            -size * 0.40,
            -size * 0.40,
            -size * 1.05,
            size * 0.12,
          )
          ..close();
      case MadokaParticleStyle.baroqueStar:
        final path = Path();
        const points = 4;
        final outerR = size * 1.22;
        final innerR = size * 0.34;
        for (var i = 0; i < points * 2; i++) {
          final angle = (i * math.pi / points) - (math.pi / 2);
          final r = i.isEven ? outerR : innerR;
          final pt = Offset(math.cos(angle) * r, math.sin(angle) * r);
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        return path;
    }
  }

  static Path _buildPriPriPath(double size, PriPriParticleStyle style) {
    switch (style) {
      case PriPriParticleStyle.cBallOrb:
        return Path()
          ..addOval(
            Rect.fromCircle(center: Offset.zero, radius: size * 0.68),
          );
      case PriPriParticleStyle.whiteFeather:
        return Path()
          ..moveTo(0, -size * 1.35)
          ..cubicTo(
            size * 0.52,
            -size * 0.55,
            size * 0.42,
            size * 0.52,
            0,
            size * 1.15,
          )
          ..cubicTo(
            -size * 0.24,
            size * 0.65,
            -size * 0.44,
            -size * 0.48,
            0,
            -size * 1.35,
          )
          ..close();
      case PriPriParticleStyle.brassGear:
        final path = Path();
        const teeth = 6;
        final outerR = size * 0.96;
        final innerR = size * 0.66;
        final step = (2 * math.pi) / teeth;
        for (var i = 0; i < teeth; i++) {
          final a0 = i * step;
          final a1 = a0 + step * 0.22;
          final a2 = a0 + step * 0.48;
          final a3 = a0 + step * 0.70;
          final p0 = Offset(math.cos(a0) * innerR, math.sin(a0) * innerR);
          final p1 = Offset(math.cos(a1) * outerR, math.sin(a1) * outerR);
          final p2 = Offset(math.cos(a2) * outerR, math.sin(a2) * outerR);
          final p3 = Offset(math.cos(a3) * innerR, math.sin(a3) * innerR);
          if (i == 0) {
            path.moveTo(p0.dx, p0.dy);
          } else {
            path.lineTo(p0.dx, p0.dy);
          }
          path.lineTo(p1.dx, p1.dy);
          path.lineTo(p2.dx, p2.dy);
          path.lineTo(p3.dx, p3.dy);
        }
        path.close();
        path.addOval(
          Rect.fromCircle(center: Offset.zero, radius: size * 0.30),
        );
        path.fillType = PathFillType.evenOdd;
        return path;
      case PriPriParticleStyle.camelliaLeaf:
        return Path()
          ..moveTo(0, -size * 1.12)
          ..quadraticBezierTo(size * 0.68, -size * 0.16, 0, size * 1.06)
          ..quadraticBezierTo(-size * 0.68, -size * 0.16, 0, -size * 1.12)
          ..close();
    }
  }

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

/// Lightweight calm drifting petals or steampunk motifs tailored to the active theme.
class SakuraPetalsOverlay extends StatefulWidget {
  final Color petalColor;
  final YuYuYuParticleStyle particleStyle;
  final PriPriParticleStyle? pripriParticleStyle;
  final MadokaParticleStyle? madokaParticleStyle;
  final int petalCount;

  const SakuraPetalsOverlay({
    super.key,
    this.petalColor = const Color(0xFFF472B6),
    this.particleStyle = YuYuYuParticleStyle.sakura,
    this.pripriParticleStyle,
    this.madokaParticleStyle,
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
    _petals = _generatePetals(
      widget.petalCount,
      widget.particleStyle,
      widget.pripriParticleStyle,
      widget.madokaParticleStyle,
    );
  }

  @override
  void didUpdateWidget(covariant SakuraPetalsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleStyle != widget.particleStyle ||
        oldWidget.pripriParticleStyle != widget.pripriParticleStyle ||
        oldWidget.madokaParticleStyle != widget.madokaParticleStyle ||
        oldWidget.petalCount != widget.petalCount) {
      _petals = _generatePetals(
        widget.petalCount,
        widget.particleStyle,
        widget.pripriParticleStyle,
        widget.madokaParticleStyle,
      );
    }
  }

  List<_FloralPetal> _generatePetals(
    int count,
    YuYuYuParticleStyle style,
    PriPriParticleStyle? pripriStyle,
    MadokaParticleStyle? madokaStyle,
  ) {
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
        pripriStyle: pripriStyle,
        madokaStyle: madokaStyle,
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
