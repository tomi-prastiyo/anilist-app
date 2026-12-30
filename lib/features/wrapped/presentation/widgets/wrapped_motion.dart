import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/madoka_assets.dart';
import '../../../../core/constants/pripri_assets.dart';
import '../../../../core/constants/yuyuyu_assets.dart';
import '../../../../shared/image/app_network_image.dart';

/// Full-bleed YT Music Glass Film stage background featuring softly drifting
/// anime/manga artwork, duotone/editorial scrim, and floating sakura petals.
class YtmGlassFilmStage extends StatelessWidget {
  final Animation<double> ambient;
  final String? artworkUrl;
  final String fallbackAsset;
  final Color accentColor;
  final Color secondaryColor;
  final Color? bgColor;
  final bool isPriPri;
  final AnimeThemeStyle? themeStyle;
  final bool snap;
  final Widget child;

  const YtmGlassFilmStage({
    super.key,
    required this.ambient,
    this.artworkUrl,
    required this.fallbackAsset,
    required this.accentColor,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
    this.bgColor,
    this.isPriPri = false,
    this.themeStyle,
    this.snap = false,
    required this.child,
  });

  AnimeThemeStyle get _effectiveStyle =>
      themeStyle ??
      (isPriPri ? AnimeThemeStyle.princessPrincipal : AnimeThemeStyle.yuyuyu);

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = _effectiveStyle;
    final usesCoverFallback = effectiveStyle != AnimeThemeStyle.yuyuyu;
    final defaultBg = switch (effectiveStyle) {
      AnimeThemeStyle.madoka => MadokaAssets.kaitenBg,
      AnimeThemeStyle.princessPrincipal => PriPriAssets.albionBg,
      _ => YuYuYuAssets.twilightBg,
    };
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        // Drifting Blurred Artwork Layer pinned cleanly to card bounds
        Positioned.fill(
          child: AnimatedBuilder(
            animation: ambient,
            builder: (context, _) {
              final t = snap ? 0.25 : ambient.value;
              final angle = t * 2 * math.pi;
              final dx = math.sin(angle) * 7.0;
              final dy = math.cos(angle) * 6.0;
              final scale = 1.12 + math.sin(angle * 0.5).abs() * 0.04;
              final hasArtwork = artworkUrl != null && artworkUrl!.isNotEmpty;
              final sigma = hasArtwork ? 5.5 : 6.5;

              return ClipRect(
                child: Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.scale(
                    scale: scale,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                      child: Opacity(
                        opacity: 0.62,
                        child: hasArtwork
                            ? AppNetworkImage(
                                imageUrl: artworkUrl!,
                                fit: BoxFit.cover,
                                borderRadius: BorderRadius.zero,
                              )
                            : Image.asset(
                                fallbackAsset,
                                fit: usesCoverFallback
                                    ? BoxFit.cover
                                    : BoxFit.contain,
                                alignment: usesCoverFallback
                                    ? const Alignment(0.15, -0.35)
                                    : Alignment.center,
                              ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Duotone Luminous Glow + Deep Cinema Vignette
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.65, -0.75),
                radius: 1.45,
                colors: [
                  accentColor.withValues(alpha: 0.28),
                  secondaryColor.withValues(alpha: 0.12),
                  (bgColor ?? defaultBg).withValues(alpha: 0.62),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.42),
                  Colors.black.withValues(alpha: 0.18),
                  Colors.black.withValues(alpha: 0.68),
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
          ),
        ),
        // Subtle Ambient Sakura Petals & Sparkles
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: ambient,
              builder: (context, _) => CustomPaint(
                painter: _SakuraFilmPainter(
                  progress: snap ? 0.35 : ambient.value,
                  accentColor: accentColor,
                  secondaryColor: secondaryColor,
                  isPriPri: isPriPri,
                  themeStyle: effectiveStyle,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SakuraFilmPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color secondaryColor;
  final bool isPriPri;
  final AnimeThemeStyle themeStyle;

  const _SakuraFilmPainter({
    required this.progress,
    required this.accentColor,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
    this.isPriPri = false,
    this.themeStyle = AnimeThemeStyle.yuyuyu,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final petalPaint = Paint()..style = PaintingStyle.fill;
    final effectiveStyle = themeStyle != AnimeThemeStyle.yuyuyu
        ? themeStyle
        : (isPriPri
            ? AnimeThemeStyle.princessPrincipal
            : AnimeThemeStyle.yuyuyu);
    for (int i = 0; i < 9; i++) {
      final seed = i * 0.137;
      final yNorm = (progress + seed) % 1.0;
      final xNorm = ((i * 0.19) + math.sin((yNorm * 2 + i) * math.pi) * 0.05) % 1.0;
      final cx = xNorm * size.width;
      final cy = yNorm * (size.height + 24) - 12;
      final isGold = i % 3 == 0;
      petalPaint.color = (isGold ? secondaryColor : accentColor)
          .withValues(alpha: isGold ? 0.24 : 0.20);

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(progress * 2 * math.pi * (i.isEven ? 1 : -1) + i);
      if (effectiveStyle == AnimeThemeStyle.madoka) {
        if (isGold) {
          final star = Path()
            ..moveTo(0, -3.6)
            ..lineTo(1.2, -1.2)
            ..lineTo(3.6, 0)
            ..lineTo(1.2, 1.2)
            ..lineTo(0, 3.6)
            ..lineTo(-1.2, 1.2)
            ..lineTo(-3.6, 0)
            ..lineTo(-1.2, -1.2)
            ..close();
          canvas.drawPath(star, petalPaint);
        } else {
          final gem = Path()
            ..moveTo(0, -4.0)
            ..lineTo(2.6, 0)
            ..lineTo(0, 4.0)
            ..lineTo(-2.6, 0)
            ..close();
          canvas.drawPath(gem, petalPaint);
        }
      } else if (effectiveStyle == AnimeThemeStyle.princessPrincipal) {
        if (isGold) {
          canvas.drawRect(const Rect.fromLTWH(-2.4, -2.4, 4.8, 4.8), petalPaint);
        } else {
          canvas.drawCircle(Offset.zero, 2.5, petalPaint);
        }
      } else if (isGold) {
        canvas.drawCircle(Offset.zero, 2.2, petalPaint);
      } else {
        canvas.drawOval(const Rect.fromLTWH(-4, -2.2, 8, 4.4), petalPaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SakuraFilmPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.isPriPri != isPriPri ||
      oldDelegate.themeStyle != themeStyle;
}

/// Translucent frosted pill/surface styled for YT Music Glass Film.
class YtmGlassSurface extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double fillAlpha;

  const YtmGlassSurface({
    super.key,
    required this.child,
    this.borderColor = Colors.white,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 20,
    this.fillAlpha = 0.10,
  });

  @override
  Widget build(BuildContext context) {
    final baseCard = context.isMadoka
        ? MadokaAssets.kaitenCard
        : (context.isPrincessPrincipal
            ? PriPriAssets.albionCard
            : YuYuYuAssets.twilightCard);
    final frostedFill =
        Color.lerp(baseCard, Colors.white, fillAlpha)!.withValues(alpha: 0.62);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: frostedFill,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.34),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Choreographs a 2-phase YT Music / Spotify story moment:
/// Phase 1 displays [hookText] centered briefly as suspense, then dissolves
/// smoothly into Phase 2 [climaxChild]. When [snap] is true (PNG export), renders
/// [climaxChild] directly at full clarity.
class YtmTwoPhaseReveal extends StatelessWidget {
  final Animation<double> animation;
  final String hookText;
  final Widget climaxChild;
  final bool snap;

  const YtmTwoPhaseReveal({
    super.key,
    required this.animation,
    required this.hookText,
    required this.climaxChild,
    this.snap = false,
  });

  @override
  Widget build(BuildContext context) {
    if (snap) return climaxChild;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final v = animation.value;
        // Phase 1 hook: visible 0.0 -> 0.42
        final hookIn = Curves.easeOut.transform((v / 0.14).clamp(0.0, 1.0));
        final hookOut = 1.0 - Curves.easeIn.transform(((v - 0.30) / 0.14).clamp(0.0, 1.0));
        final hookOpacity = (hookIn * hookOut).clamp(0.0, 1.0);
        final hookY = (1.0 - hookIn) * 16.0 - ((v - 0.30).clamp(0.0, 0.14) / 0.14) * 18.0;

        // Phase 2 climax: rises 0.32 -> 0.65
        final climaxT = Curves.easeOutCubic.transform(((v - 0.32) / 0.32).clamp(0.0, 1.0));
        final climaxScale = 0.94 + 0.06 * climaxT;
        final climaxY = (1.0 - climaxT) * 20.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: climaxT,
              child: Transform.translate(
                offset: Offset(0, climaxY),
                child: Transform.scale(
                  scale: climaxScale,
                  child: climaxChild,
                ),
              ),
            ),
            if (hookOpacity > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Opacity(
                        opacity: hookOpacity,
                        child: Transform.translate(
                          offset: Offset(0, hookY),
                          child: Text(
                            hookText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              height: 1.18,
                              color: Colors.white,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Interval-driven slide/scale/fade entrance for elements inside a chapter.
class WrappedStaggerItem extends StatelessWidget {
  final Animation<double> animation;
  final double start;
  final double end;
  final Offset beginOffset;
  final double beginScale;
  final bool snap;
  final Widget child;

  const WrappedStaggerItem({
    super.key,
    required this.animation,
    required this.start,
    required this.end,
    this.beginOffset = const Offset(0, 14),
    this.beginScale = 0.96,
    this.snap = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (snap) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, ch) {
        final raw = ((animation.value - start) / math.max(0.01, end - start)).clamp(0.0, 1.0);
        final t = Curves.easeOutCubic.transform(raw);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(beginOffset.dx * (1.0 - t), beginOffset.dy * (1.0 - t)),
            child: Transform.scale(
              scale: beginScale + (1.0 - beginScale) * t,
              child: ch,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Rolling numeric counter synchronized to [animation].
class WrappedCountUpText extends StatelessWidget {
  final Animation<double> animation;
  final num value;
  final int decimals;
  final String prefix;
  final String suffix;
  final double start;
  final double end;
  final bool snap;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign? textAlign;

  const WrappedCountUpText({
    super.key,
    required this.animation,
    required this.value,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.start = 0.34,
    this.end = 0.88,
    this.snap = false,
    this.style,
    this.maxLines,
    this.textAlign,
  });

  String _format(double numVal) {
    if (decimals > 0) {
      return '$prefix${numVal.toStringAsFixed(decimals)}$suffix';
    }
    final intVal = numVal.round();
    final str = intVal.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );
    return '$prefix$str$suffix';
  }

  @override
  Widget build(BuildContext context) {
    if (snap) {
      return Text(
        _format(value.toDouble()),
        maxLines: maxLines,
        textAlign: textAlign,
        style: style,
      );
    }
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final raw = ((animation.value - start) / math.max(0.01, end - start)).clamp(0.0, 1.0);
        final t = Curves.easeOutCubic.transform(raw);
        return Text(
          _format(value.toDouble() * t),
          maxLines: maxLines,
          textAlign: textAlign,
          style: style,
        );
      },
    );
  }
}

/// Animated circular progress gauge for Active Calendar & Milestones.
class WrappedCircularGauge extends StatelessWidget {
  final double progress;
  final double animationProgress;
  final Color accentColor;
  final double size;
  final Widget centerChild;

  const WrappedCircularGauge({
    super.key,
    required this.progress,
    required this.animationProgress,
    required this.accentColor,
    this.size = 158,
    required this.centerChild,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _CircularGaugePainter(
              fraction: (progress * animationProgress).clamp(0.0, 1.0),
              accentColor: accentColor,
              secondaryColor: context.isMadoka
                  ? MadokaAssets.baroqueGold
                  : (context.isPrincessPrincipal
                      ? PriPriAssets.antiqueBrass
                      : YuYuYuAssets.shinjuGold),
            ),
          ),
          centerChild,
        ],
      ),
    );
  }
}

class _CircularGaugePainter extends CustomPainter {
  final double fraction;
  final Color accentColor;
  final Color secondaryColor;

  const _CircularGaugePainter({
    required this.fraction,
    required this.accentColor,
    this.secondaryColor = YuYuYuAssets.shinjuGold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 16) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );

    if (fraction > 0.005) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        fraction * 2 * math.pi,
        false,
        Paint()
          ..shader = SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: 1.5 * math.pi,
            colors: [accentColor, secondaryColor],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.secondaryColor != secondaryColor;
}

/// Subtle sweeping diagonal golden shimmer for the Finale Bento Poster & #1 Crown.
class WrappedGoldShimmer extends StatelessWidget {
  final Animation<double> ambient;
  final Color shimmerColor;
  final BorderRadius borderRadius;
  final bool snap;
  final Widget child;

  const WrappedGoldShimmer({
    super.key,
    required this.ambient,
    required this.shimmerColor,
    required this.borderRadius,
    this.snap = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (snap) return child;
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: ambient,
                builder: (context, _) {
                  final pos = -1.4 + ambient.value * 2.8;
                  return FractionallySizedBox(
                    alignment: Alignment(pos, 0),
                    widthFactor: 0.38,
                    heightFactor: 1.4,
                    child: Transform.rotate(
                      angle: 0.25,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              shimmerColor.withValues(alpha: 0.11),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3-bar dancing equalizer indicator synced to [ambient] while audio plays.
class WrappedSoundtrackEqualizer extends StatelessWidget {
  final Animation<double> ambient;
  final bool isPlaying;
  final Color color;

  const WrappedSoundtrackEqualizer({
    super.key,
    required this.ambient,
    required this.isPlaying,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ambient,
      builder: (context, _) {
        final t = ambient.value * 2 * math.pi;
        return SizedBox(
          width: 14,
          height: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(3, (i) {
              final h = isPlaying
                  ? 4.0 + (math.sin(t * 6 + i * 1.9).abs() * 7.5)
                  : 4.0 + i * 1.5;
              return Container(
                width: 2.8,
                height: h,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
