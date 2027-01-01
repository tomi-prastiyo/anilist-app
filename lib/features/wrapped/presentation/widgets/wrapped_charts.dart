import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../data/wrapped_models.dart';

Color _wrappedSecondaryGold(BuildContext context) {
  if (context.isMadoka) return MadokaAssets.baroqueGold;
  if (context.isPrincessPrincipal) return PriPriAssets.antiqueBrass;
  return YuYuYuAssets.shinjuGold;
}

class WrappedDualLineChart extends StatelessWidget {
  final List<int> current;
  final List<int> previous;
  final Color accentColor;
  final String currentLabel;
  final String previousLabel;
  final double height;
  final double animationProgress;

  const WrappedDualLineChart({
    super.key,
    required this.current,
    required this.previous,
    required this.accentColor,
    required this.currentLabel,
    required this.previousLabel,
    this.height = 148,
    this.animationProgress = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Monthly Activity',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _LegendDot(color: Colors.white54, label: previousLabel),
            const SizedBox(width: 7),
            _LegendDot(color: accentColor, label: currentLabel),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: height,
          child: CustomPaint(
            painter: _DualLinePainter(
              current: current,
              previous: previous,
              accentColor: accentColor,
              secondaryColor: _wrappedSecondaryGold(context),
              progress: animationProgress.clamp(0.0, 1.0),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

class _DualLinePainter extends CustomPainter {
  final List<int> current;
  final List<int> previous;
  final Color accentColor;
  final Color secondaryColor;
  final double progress;

  _DualLinePainter({
    required this.current,
    required this.previous,
    required this.accentColor,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
    required this.progress,
  });

  static const _months = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 28.0;
    const rightPad = 10.0;
    const topPad = 12.0;
    const bottomPad = 20.0;

    final plotW = math.max(10.0, size.width - leftPad - rightPad);
    final plotH = math.max(10.0, size.height - topPad - bottomPad);

    int maxVal = 1;
    for (final v in current) {
      if (v > maxVal) maxVal = v;
    }
    for (final v in previous) {
      if (v > maxVal) maxVal = v;
    }

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;

    for (final frac in [0.0, 0.5, 1.0]) {
      final y = topPad + plotH * (1 - frac);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
      final labelVal = (maxVal * frac).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$labelVal',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 9.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 4, y - tp.height / 2));
    }

    Offset pointAt(int index, int value) {
      final x = leftPad + (index / 11.0) * plotW;
      final y = topPad + plotH * (1 - (value / maxVal).clamp(0.0, 1.0));
      return Offset(x, y);
    }

    // Helper to clip progressive line drawing smoothly left-to-right
    final clipWidth = leftPad + plotW * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, clipWidth + 6, size.height));

    // Previous year subtle line
    if (previous.length == 12 && previous.any((v) => v > 0)) {
      final prevPath = Path();
      final prevPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 12; i++) {
        final p = pointAt(i, previous[i]);
        if (i == 0) {
          prevPath.moveTo(p.dx, p.dy);
        } else {
          prevPath.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(prevPath, prevPaint);
      final prevDot = Paint()..color = Colors.white.withValues(alpha: 0.7);
      for (int i = 0; i < 12; i++) {
        canvas.drawCircle(pointAt(i, previous[i]), 2.2, prevDot);
      }
    }

    // Current period glowing area + Hero line
    final currPts = [for (int i = 0; i < 12; i++) pointAt(i, i < current.length ? current[i] : 0)];
    final areaPath = Path()..moveTo(currPts.first.dx, topPad + plotH);
    for (final p in currPts) {
      areaPath.lineTo(p.dx, p.dy);
    }
    areaPath.lineTo(currPts.last.dx, topPad + plotH);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28 * progress),
          accentColor.withValues(alpha: 0.02 * progress),
        ],
      ).createShader(Rect.fromLTWH(leftPad, topPad, plotW, plotH));
    canvas.drawPath(areaPath, areaPaint);

    final currPath = Path();
    for (int i = 0; i < currPts.length; i++) {
      if (i == 0) {
        currPath.moveTo(currPts[i].dx, currPts[i].dy);
      } else {
        currPath.lineTo(currPts[i].dx, currPts[i].dy);
      }
    }
    canvas.drawPath(
      currPath,
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    final dotFill = Paint()..color = accentColor;
    final dotStroke = Paint()
      ..color = secondaryColor
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 12; i++) {
      canvas.drawCircle(currPts[i], 3.0, dotFill);
      canvas.drawCircle(currPts[i], 3.0, dotStroke);
    }
    canvas.restore();

    for (int i = 0; i < 12; i++) {
      final mtp = TextPainter(
        text: TextSpan(
          text: _months[i],
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      mtp.paint(canvas, Offset(currPts[i].dx - mtp.width / 2, topPad + plotH + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _DualLinePainter oldDelegate) =>
      oldDelegate.current != current ||
      oldDelegate.previous != previous ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.progress != progress;
}

class WrappedGenreRadarChart extends StatelessWidget {
  final List<String> axes;
  final List<double> current;
  final List<double> previous;
  final Color accentColor;
  final String currentLabel;
  final String previousLabel;
  final double height;
  final double animationProgress;

  const WrappedGenreRadarChart({
    super.key,
    required this.axes,
    required this.current,
    required this.previous,
    required this.accentColor,
    required this.currentLabel,
    required this.previousLabel,
    this.height = 196,
    this.animationProgress = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final goldColor = _wrappedSecondaryGold(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Genre Stats Radar',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _LegendDot(color: goldColor, label: previousLabel),
            const SizedBox(width: 7),
            _LegendDot(color: accentColor, label: currentLabel),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          height: height,
          child: CustomPaint(
            painter: _RadarPainter(
              axes: axes,
              current: current,
              previous: previous,
              accentColor: accentColor,
              secondaryColor: goldColor,
              progress: animationProgress.clamp(0.0, 1.0),
            ),
          ),
        ),
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<String> axes;
  final List<double> current;
  final List<double> previous;
  final Color accentColor;
  final Color secondaryColor;
  final double progress;

  _RadarPainter({
    required this.axes,
    required this.current,
    required this.previous,
    required this.accentColor,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (axes.isEmpty) return;
    final n = axes.length;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.max(24.0, math.min(size.width, size.height) * 0.36);

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final scale in [0.33, 0.66, 1.0]) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i) / n;
        final p = Offset(
          center.dx + radius * scale * math.cos(angle),
          center.dy + radius * scale * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, ringPaint);
    }

    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / n;
      final outer = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(
        center,
        outer,
        Paint()..color = Colors.white.withValues(alpha: 0.10),
      );

      final lblPos = Offset(
        center.dx + (radius + 14) * math.cos(angle),
        center.dy + (radius + 14) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: axes[i],
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lblPos.dx - tp.width / 2, lblPos.dy - tp.height / 2));
    }

    Path buildDataPoly(List<double> vals) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final v = i < vals.length ? vals[i].clamp(0.0, 100.0) : 0.0;
        final frac = (v / 100.0).clamp(0.08, 1.0) * progress;
        final angle = -math.pi / 2 + (2 * math.pi * i) / n;
        final p = Offset(
          center.dx + radius * frac * math.cos(angle),
          center.dy + radius * frac * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      return path;
    }

    if (previous.any((v) => v > 0)) {
      final prevPoly = buildDataPoly(previous);
      canvas.drawPath(
        prevPoly,
        Paint()
          ..color = secondaryColor.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        prevPoly,
        Paint()
          ..color = secondaryColor.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    final currPoly = buildDataPoly(current);
    canvas.drawPath(
      currPoly,
      Paint()
        ..color = accentColor.withValues(alpha: 0.30)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      currPoly,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.current != current ||
      oldDelegate.previous != previous ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.progress != progress;
}

class WrappedScoreHistogram extends StatelessWidget {
  final List<int> bins;
  final Color accentColor;
  final double height;
  final double animationProgress;

  const WrappedScoreHistogram({
    super.key,
    required this.bins,
    required this.accentColor,
    this.height = 104,
    this.animationProgress = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final goldColor = _wrappedSecondaryGold(context);
    final maxVal = bins.isEmpty ? 1 : math.max(1, bins.reduce(math.max));
    final prog = animationProgress.clamp(0.0, 1.0);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(10, (i) {
          final count = i < bins.length ? bins[i] : 0;
          final targetFrac = count == 0 ? 0.08 : (count / maxVal).clamp(0.14, 1.0);
          final staggerStart = i * 0.045;
          final localProg = ((prog - staggerStart) / (1.0 - staggerStart)).clamp(0.0, 1.0);
          final frac = (targetFrac * Curves.easeOutBack.transform(localProg).clamp(0.0, 1.15))
              .clamp(0.02, 1.0);
          final isHigh = i >= 7;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (count > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$count',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  const SizedBox(height: 2),
                  Flexible(
                    child: FractionallySizedBox(
                      heightFactor: frac,
                      child: Container(
                        decoration: BoxDecoration(
                          color: count == 0
                              ? Colors.white.withValues(alpha: 0.12)
                              : (isHigh
                                  ? goldColor
                                  : accentColor.withValues(alpha: 0.85)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class WrappedFormatDonutChart extends StatelessWidget {
  final List<WrappedFormatSlice> slices;
  final Color accentColor;
  final double diameter;
  final double animationProgress;

  const WrappedFormatDonutChart({
    super.key,
    required this.slices,
    required this.accentColor,
    this.diameter = 78,
    this.animationProgress = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final goldColor = _wrappedSecondaryGold(context);
    final colors = [
      accentColor,
      goldColor,
      const Color(0xFF60A5FA),
      const Color(0xFF34D399),
    ];

    return Row(
      children: [
        SizedBox(
          width: diameter,
          height: diameter,
          child: CustomPaint(
            painter: _DonutPainter(
              slices: slices,
              palette: colors,
              progress: animationProgress.clamp(0.0, 1.0),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: List.generate(slices.length, (i) {
              final s = slices[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors[i % colors.length],
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        s.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      '${s.percent.round()}%',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: colors[i % colors.length],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<WrappedFormatSlice> slices;
  final List<Color> palette;
  final double progress;

  _DonutPainter({
    required this.slices,
    required this.palette,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.38;
    const strokeW = 10.0;

    if (slices.isEmpty) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (int i = 0; i < slices.length; i++) {
      final sweep = (slices[i].percent / 100.0) * 2 * math.pi * progress;
      if (sweep <= 0.005) continue;
      canvas.drawArc(
        rect,
        startAngle,
        math.max(0.03, sweep - 0.04 * progress),
        false,
        Paint()
          ..color = palette[i % palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
      startAngle += (slices[i].percent / 100.0) * 2 * math.pi * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.palette != palette ||
      oldDelegate.progress != progress;
}
