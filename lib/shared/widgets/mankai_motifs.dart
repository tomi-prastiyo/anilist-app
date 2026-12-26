import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/pripri_assets.dart';
import '../../core/constants/yuyuyu_assets.dart';
import '../../core/theme/theme_provider.dart';

/// Crisp 5-petal Mankai sakura crest with a Shinju-gold stamen center.
class MankaiBlossomGlyph extends StatelessWidget {
  final double size;
  final Color color;
  final Color centerColor;

  const MankaiBlossomGlyph({
    super.key,
    this.size = 14,
    required this.color,
    this.centerColor = YuYuYuAssets.shinjuGold,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _MankaiBlossomPainter(
            petalColor: color,
            centerColor: centerColor,
          ),
        ),
      ),
    );
  }
}

class _MankaiBlossomPainter extends CustomPainter {
  final Color petalColor;
  final Color centerColor;

  const _MankaiBlossomPainter({
    required this.petalColor,
    required this.centerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;
    final petalPaint = Paint()
      ..color = petalColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (var i = 0; i < 5; i++) {
      final angle = (i * 2 * math.pi / 5) - (math.pi / 2);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);

      final path = Path()
        ..moveTo(0, -radius * 0.14)
        ..cubicTo(
          radius * 0.44,
          -radius * 0.36,
          radius * 0.42,
          -radius * 0.88,
          radius * 0.14,
          -radius * 0.98,
        )
        ..lineTo(0, -radius * 0.80)
        ..lineTo(-radius * 0.14, -radius * 0.98)
        ..cubicTo(
          -radius * 0.42,
          -radius * 0.88,
          -radius * 0.44,
          -radius * 0.36,
          0,
          -radius * 0.14,
        )
        ..close();

      canvas.drawPath(path, petalPaint);
      canvas.restore();
    }

    final centerPaint = Paint()
      ..color = centerColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(center, radius * 0.22, centerPaint);
  }

  @override
  bool shouldRepaint(covariant _MankaiBlossomPainter oldDelegate) =>
      oldDelegate.petalColor != petalColor ||
      oldDelegate.centerColor != centerColor;
}

/// Crisp 8-tooth Victorian brass clockwork gear crest for Princess Principal mode.
class PriPriGearCrestGlyph extends StatelessWidget {
  final double size;
  final Color color;
  final Color gearColor;

  const PriPriGearCrestGlyph({
    super.key,
    this.size = 14,
    required this.color,
    this.gearColor = PriPriAssets.antiqueBrass,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PriPriGearPainter(
            gearColor: gearColor,
            coreColor: color,
          ),
        ),
      ),
    );
  }
}

class _PriPriGearPainter extends CustomPainter {
  final Color gearColor;
  final Color coreColor;

  const _PriPriGearPainter({
    required this.gearColor,
    required this.coreColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.48;
    final innerR = size.width * 0.36;
    const teeth = 8;
    final step = (2 * math.pi) / teeth;

    final path = Path();
    for (var i = 0; i < teeth; i++) {
      final a0 = i * step;
      final a1 = a0 + step * 0.20;
      final a2 = a0 + step * 0.45;
      final a3 = a0 + step * 0.65;
      final p0 = Offset(center.dx + math.cos(a0) * innerR, center.dy + math.sin(a0) * innerR);
      final p1 = Offset(center.dx + math.cos(a1) * outerR, center.dy + math.sin(a1) * outerR);
      final p2 = Offset(center.dx + math.cos(a2) * outerR, center.dy + math.sin(a2) * outerR);
      final p3 = Offset(center.dx + math.cos(a3) * innerR, center.dy + math.sin(a3) * innerR);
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

    final gearPaint = Paint()
      ..color = gearColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, gearPaint);

    final ringBg = Paint()
      ..color = PriPriAssets.albionBg
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(center, size.width * 0.24, ringBg);

    final corePaint = Paint()
      ..color = coreColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(center, size.width * 0.14, corePaint);
  }

  @override
  bool shouldRepaint(covariant _PriPriGearPainter oldDelegate) =>
      oldDelegate.gearColor != gearColor || oldDelegate.coreColor != coreColor;
}

/// Theme-aware emblem rendering a blossom in YuYuYu, brass gear in Princess
/// Principal, or [fallbackIcon] in System/Light/Dark modes.
class AnimeThemeGlyph extends StatelessWidget {
  final double size;
  final Color color;
  final IconData fallbackIcon;

  const AnimeThemeGlyph({
    super.key,
    required this.size,
    required this.color,
    required this.fallbackIcon,
  });

  @override
  Widget build(BuildContext context) {
    if (context.isYuYuYu) {
      return MankaiBlossomGlyph(size: size, color: color);
    }
    if (context.isPrincessPrincipal) {
      return PriPriGearCrestGlyph(size: size, color: color);
    }
    return Icon(fallbackIcon, size: size, color: color);
  }
}

/// Reusable section header displaying a theme emblem + metallic filigree divider
/// in anime themes, or a crisp minimal dot indicator in Light/Dark mode.
class MankaiSectionHeader extends StatelessWidget {
  final String title;
  final Color dotColor;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? actionColor;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const MankaiSectionHeader({
    super.key,
    required this.title,
    required this.dotColor,
    this.actionLabel,
    this.onAction,
    this.actionColor,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.p16),
  });

  @override
  Widget build(BuildContext context) {
    final isAnimeTheme = context.isAnimeTheme;
    final resolvedActionColor = actionColor ?? context.appAccent;

    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (context.isYuYuYu)
            MankaiBlossomGlyph(size: 13, color: context.appAccent)
          else if (context.isPrincessPrincipal)
            PriPriGearCrestGlyph(size: 13, color: context.appAccent)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            ),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: context.appTextPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: isAnimeTheme ? 0.7 : 0.6,
            ),
          ),
          if (isAnimeTheme)
            Expanded(
              child: Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.appSecondaryAccent.withValues(alpha: 0.38),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          if (trailing != null)
            trailing!
          else if (actionLabel != null && onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  actionLabel!,
                  style: TextStyle(
                    color: resolvedActionColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Delicate 1px metallic (Shinju Gold / Antique Brass) & accent hairline divider.
class MankaiGoldHairline extends StatelessWidget {
  final double opacity;

  const MankaiGoldHairline({super.key, this.opacity = 1.0});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            context.appSecondaryAccent.withValues(alpha: 0.35 * opacity),
            context.appAccent.withValues(alpha: 0.25 * opacity),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

/// Subtle non-blocking top-right Victorian clockwork reticle & gaslamp glow.
class PriPriClockworkBackdrop extends StatelessWidget {
  final Color accentColor;

  const PriPriClockworkBackdrop({super.key, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PriPriClockworkPainter(accentColor: accentColor),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _PriPriClockworkPainter extends CustomPainter {
  final Color accentColor;

  const _PriPriClockworkPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.94, size.height * 0.08);
    final auraRadius = size.width * 0.72;

    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.07),
          PriPriAssets.antiqueBrass.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: auraRadius));
    canvas.drawCircle(center, auraRadius, auraPaint);

    final brassPaint = Paint()
      ..color = PriPriAssets.antiqueBrass.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;

    const r1 = 68.0;
    const r2 = 96.0;
    const r3 = 122.0;
    canvas.drawCircle(center, r1, brassPaint);
    canvas.drawCircle(center, r2, brassPaint);
    canvas.drawCircle(center, r3, brassPaint);

    for (var i = 0; i < 12; i++) {
      final angle = i * (2 * math.pi / 12);
      final inner = i.isEven ? r1 - 5 : r2 - 4;
      final outer = i.isEven ? r2 + 4 : r3 + 8;
      canvas.drawLine(
        Offset(center.dx + math.cos(angle) * inner, center.dy + math.sin(angle) * inner),
        Offset(center.dx + math.cos(angle) * outer, center.dy + math.sin(angle) * outer),
        brassPaint,
      );
    }

    // Secondary interlocking gear ring tucked lower-left of the primary reticle.
    final subCenter = Offset(center.dx - 88, center.dy + 64);
    final accentRing = Paint()
      ..color = accentColor.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;
    canvas.drawCircle(subCenter, 34, accentRing);
    canvas.drawCircle(subCenter, 44, accentRing);
    for (var i = 0; i < 8; i++) {
      final angle = i * (2 * math.pi / 8);
      canvas.drawLine(
        Offset(subCenter.dx + math.cos(angle) * 34, subCenter.dy + math.sin(angle) * 34),
        Offset(subCenter.dx + math.cos(angle) * 44, subCenter.dy + math.sin(angle) * 44),
        accentRing,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PriPriClockworkPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

/// Subtle non-blocking radial Jukai twilight glow + sacred Hero Terminal halo ring.
class MankaiJukaiBackdrop extends StatelessWidget {
  final Color accentColor;

  const MankaiJukaiBackdrop({super.key, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _JukaiTerminalPainter(accentColor: accentColor),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _JukaiTerminalPainter extends CustomPainter {
  final Color accentColor;

  const _JukaiTerminalPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final haloCenter = Offset(size.width * 0.92, size.height * 0.10);
    final auraRadius = size.width * 0.72;

    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.08),
          YuYuYuAssets.jukaiGlow.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: haloCenter, radius: auraRadius));

    canvas.drawCircle(haloCenter, auraRadius, auraPaint);

    final ringPaint = Paint()
      ..color = YuYuYuAssets.shinjuGold.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;

    const innerRadius = 92.0;
    const outerRadius = 114.0;
    canvas.drawCircle(haloCenter, innerRadius, ringPaint);
    canvas.drawCircle(haloCenter, outerRadius, ringPaint);

    for (var i = 0; i < 5; i++) {
      final angle = (i * 2 * math.pi / 5) - (math.pi / 2);
      final p1 = Offset(
        haloCenter.dx + math.cos(angle) * innerRadius,
        haloCenter.dy + math.sin(angle) * innerRadius,
      );
      final p2 = Offset(
        haloCenter.dx + math.cos(angle) * (outerRadius + 10),
        haloCenter.dy + math.sin(angle) * (outerRadius + 10),
      );
      canvas.drawLine(p1, p2, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _JukaiTerminalPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

/// Reusable offline official WebP backdrop with optional readability scrim.
class MankaiBackdropImage extends StatelessWidget {
  final String assetPath;
  final Alignment alignment;
  final int cacheWidth;
  final List<Color>? scrimColors;
  final List<double>? scrimStops;
  final double opacity;

  const MankaiBackdropImage({
    super.key,
    required this.assetPath,
    this.alignment = Alignment.center,
    this.cacheWidth = 960,
    this.scrimColors,
    this.scrimStops,
    this.opacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      assetPath,
      fit: BoxFit.cover,
      alignment: alignment,
      cacheWidth: cacheWidth,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) =>
          ColoredBox(color: context.appCard),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        opacity < 1.0 ? Opacity(opacity: opacity, child: image) : image,
        if (scrimColors != null)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: scrimColors!,
                stops: scrimStops,
              ),
            ),
          ),
      ],
    );
  }
}

/// Centered feathered official Hero Form artwork rendered strictly BEHIND cards & text.
class MankaiAmbientWallpaper extends StatelessWidget {
  static const double ambientOpacity = 0.20;

  final YuYuYuHeroine heroine;

  const MankaiAmbientWallpaper({
    super.key,
    required this.heroine,
  });

  @override
  Widget build(BuildContext context) {
    final backdrop = YuYuYuAssets.backdropFor(heroine);
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: Center(
            key: ValueKey('${backdrop.assetPath}_${backdrop.alignment}'),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: 1.0,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const RadialGradient(
                    center: Alignment.center,
                    radius: 0.54,
                    colors: [
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.38, 0.92],
                  ).createShader(bounds),
                  child: MankaiBackdropImage(
                    assetPath: backdrop.assetPath,
                    alignment: backdrop.alignment,
                    cacheWidth: 720,
                    opacity: ambientOpacity,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centered feathered 16:9 Princess Principal hero backdrop rendered strictly BEHIND cards & text.
class PriPriAmbientWallpaper extends StatelessWidget {
  final PriPriAgent agent;

  const PriPriAmbientWallpaper({
    super.key,
    required this.agent,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: Center(
            key: ValueKey(agent.heroBackdropAsset),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: 1.0,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const RadialGradient(
                    center: Alignment.center,
                    radius: 0.54,
                    colors: [
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.38, 0.92],
                  ).createShader(bounds),
                  child: MankaiBackdropImage(
                    assetPath: agent.heroBackdropAsset,
                    alignment: const Alignment(0.15, -0.35),
                    cacheWidth: 720,
                    opacity: MankaiAmbientWallpaper.ambientOpacity,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps a screen's Scaffold body so Soft Ambient Wallpaper renders strictly behind content.
class MankaiAmbientScaffoldBody extends ConsumerWidget {
  final Widget child;

  const MankaiAmbientScaffoldBody({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!context.isAnimeTheme) return child;
    final enabled = ref.watch(
      yuyuyuVisualSettingsProvider.select((s) => s.ambientWallpaper),
    );
    if (!enabled) return child;

    final Widget wallpaper;
    if (context.isPrincessPrincipal) {
      final agent = ref.watch(pripriAgentProvider);
      wallpaper = PriPriAmbientWallpaper(agent: agent);
    } else {
      final heroine = ref.watch(yuyuyuHeroineProvider);
      wallpaper = MankaiAmbientWallpaper(heroine: heroine);
    }
    return Stack(
      children: [
        Positioned.fill(child: wallpaper),
        child,
      ],
    );
  }
}
