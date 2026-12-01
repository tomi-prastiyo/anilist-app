import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../shared/image/app_network_image.dart';
import '../../domain/oath_model.dart';

class _CertPalette {
  final Color parchmentTop;
  final Color parchmentBottom;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color watermarkColor;
  final Color goldPrimary;
  final Color goldLight;
  final Color goldDark;
  final Color ribbonLight;
  final Color ribbonDark;
  final Color rightGlow;

  const _CertPalette({
    required this.parchmentTop,
    required this.parchmentBottom,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.watermarkColor,
    required this.goldPrimary,
    required this.goldLight,
    required this.goldDark,
    required this.ribbonLight,
    required this.ribbonDark,
    required this.rightGlow,
  });

  static _CertPalette forStyle(OathRingStyle style) {
    switch (style) {
      case OathRingStyle.sakuraBlossom:
        return const _CertPalette(
          parchmentTop: Color(0xFFFFFBF9),
          parchmentBottom: Color(0xFFFBEBF1),
          inkPrimary: Color(0xFF3A2A2D),
          inkSecondary: Color(0xFF6B5359),
          watermarkColor: Color(0x16BE185D),
          goldPrimary: Color(0xFFD4A243),
          goldLight: Color(0xFFF6DF96),
          goldDark: Color(0xFF9E7223),
          ribbonLight: Color(0xFFDB2777),
          ribbonDark: Color(0xFF831843),
          rightGlow: Color(0xFFFDF2F8),
        );
      case OathRingStyle.shinjuGold:
        return const _CertPalette(
          parchmentTop: Color(0xFFFFFDF5),
          parchmentBottom: Color(0xFFF7EDD5),
          inkPrimary: Color(0xFF332A1F),
          inkSecondary: Color(0xFF665744),
          watermarkColor: Color(0x18B45309),
          goldPrimary: Color(0xFFD9A441),
          goldLight: Color(0xFFFDE68A),
          goldDark: Color(0xFF926619),
          ribbonLight: Color(0xFF1D4ED8),
          ribbonDark: Color(0xFF172554),
          rightGlow: Color(0xFFFEF9C3),
        );
      case OathRingStyle.twilightCrystal:
        return const _CertPalette(
          parchmentTop: Color(0xFFFAF8FF),
          parchmentBottom: Color(0xFFEDE6FA),
          inkPrimary: Color(0xFF2B223C),
          inkSecondary: Color(0xFF5D4D75),
          watermarkColor: Color(0x166D28D9),
          goldPrimary: Color(0xFFCFA04A),
          goldLight: Color(0xFFF5DFA0),
          goldDark: Color(0xFF8D6320),
          ribbonLight: Color(0xFF7C3AED),
          ribbonDark: Color(0xFF3B0764),
          rightGlow: Color(0xFFF3E8FF),
        );
    }
  }
}

/// Fixed 680x400 luxury landscape Certificate of Marriage widget styled cleanly
/// after ceremonial parchment & wax-seal stationery.
class MankaiOathCertificateCard extends StatelessWidget {
  static const double canvasWidth = 680.0;
  static const double canvasHeight = 400.0;
  static const double _splitTopX = 348.0;
  static const double _splitBottomX = 402.0;

  final CharacterOath oath;
  final String? userAvatarUrl;
  final String fallbackUserName;
  final int completedMediaEstimate;

  const MankaiOathCertificateCard({
    super.key,
    required this.oath,
    required this.userAvatarUrl,
    required this.fallbackUserName,
    required this.completedMediaEstimate,
  });

  TextStyle _scriptStyle({
    required double fontSize,
    required Color color,
    List<Shadow>? shadows,
  }) {
    try {
      return GoogleFonts.greatVibes(
        fontSize: fontSize,
        color: color,
        height: 1.05,
        shadows: shadows,
      ).copyWith(fontFamilyFallback: const ['serif']);
    } catch (_) {
      return TextStyle(
        fontFamily: 'serif',
        fontSize: fontSize - 4,
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.05,
        shadows: shadows,
      );
    }
  }

  TextStyle _serifVowStyle({
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.25,
  }) {
    try {
      return GoogleFonts.cormorantGaramond(
        fontSize: fontSize,
        fontStyle: FontStyle.italic,
        fontWeight: fontWeight,
        color: color,
        height: height,
      ).copyWith(fontFamilyFallback: const ['serif']);
    } catch (_) {
      return TextStyle(
        fontFamily: 'serif',
        fontSize: fontSize - 1,
        fontStyle: FontStyle.italic,
        fontWeight: fontWeight,
        color: color,
        height: height,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = oath.certificateStyle;
    final isRoyalArch = style == OathCertificateStyle.groomRoyal;
    final ring = oath.ringStyle;
    final palette = _CertPalette.forStyle(ring);
    final days = oath.daysTogether();
    final bond = OathState.computeBondLevel(
      daysTogether: days,
      sharedCompletedMedia: completedMediaEstimate,
    );
    final partnerName = (oath.partnerNickname?.trim().isNotEmpty == true)
        ? oath.partnerNickname!.trim()
        : fallbackUserName;
    final formattedDate = DateFormat('MMMM dd, yyyy').format(oath.marriedAt);
    final isAnniversary = oath.isAnniversaryToday();
    final isBirthday = oath.isCharacterBirthdayToday();
    final seriesPart = (oath.primaryMediaTitle != null &&
            oath.primaryMediaTitle!.isNotEmpty)
        ? ' • ${oath.primaryMediaTitle!}'
        : '';

    final vowLen = oath.vowMessage.trim().length;
    final double vowFontSize;
    final double coupletFontSize;
    if (vowLen <= 55) {
      vowFontSize = 15.5;
      coupletFontSize = 12.2;
    } else if (vowLen <= 95) {
      vowFontSize = 13.8;
      coupletFontSize = 11.6;
    } else {
      vowFontSize = 12.4;
      coupletFontSize = 11.0;
    }

    final BorderRadius outerPortraitRadius = isRoyalArch
        ? const BorderRadius.vertical(
            top: Radius.circular(98),
            bottom: Radius.circular(28),
          )
        : BorderRadius.circular(110);
    final BorderRadius innerPortraitRadius = isRoyalArch
        ? const BorderRadius.vertical(
            top: Radius.circular(94),
            bottom: Radius.circular(24),
          )
        : BorderRadius.circular(106);

    final Widget portraitContent = ColoredBox(
      color: Colors.white,
      child: oath.characterImageUrl != null && oath.characterImageUrl!.isNotEmpty
          ? AppNetworkImage(
              imageUrl: oath.characterImageUrl,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.22),
              borderRadius: BorderRadius.zero,
            )
          : Padding(
              padding: const EdgeInsets.all(28),
              child: Image.asset(
                'assets/images/mankai_logo.png',
                fit: BoxFit.contain,
              ),
            ),
    );

    return SizedBox(
      width: canvasWidth,
      height: canvasHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Layer 1: Right Luminous Pastel Silk & Bridal Oval Cameo Medallion
            Positioned(
              left: 334,
              top: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.parchmentTop,
                      palette.rightGlow,
                      ring.primaryColor.withValues(alpha: 0.24),
                      palette.ribbonDark.withValues(alpha: 0.28),
                    ],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _RightFloralBackdropPainter(
                        palette: palette,
                        style: style,
                      ),
                    ),
                    // Graceful Portrait Frame (Oval Cameo or Aristocratic Royal Arch: x: 440..636, y: 24..274)
                    Positioned(
                      left: 106,
                      top: 24,
                      width: 196,
                      height: 250,
                      child: Container(
                        padding: const EdgeInsets.all(4.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.rectangle,
                          borderRadius: outerPortraitRadius,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              palette.goldLight,
                              palette.goldPrimary,
                              palette.goldDark,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ring.primaryColor.withValues(alpha: 0.25),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: palette.parchmentTop,
                            borderRadius: innerPortraitRadius,
                            border: Border.all(
                              color: palette.goldPrimary.withValues(alpha: 0.55),
                              width: 1.0,
                            ),
                          ),
                          child: isRoyalArch
                              ? ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(91),
                                    bottom: Radius.circular(21),
                                  ),
                                  child: portraitContent,
                                )
                              : ClipOval(child: portraitContent),
                        ),
                      ),
                    ),
                    // Delicate golden laurel wreath & style clasp along cameo/arch rim
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _CameoWreathPainter(
                          palette: palette,
                          style: style,
                          cameoRect: const Rect.fromLTWH(106, 24, 196, 250),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom-Right Milestone Pill Bar (cleanly seated below cameo wreath)
            Positioned(
              left: 408,
              right: 16,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.ribbonDark.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.goldPrimary.withValues(alpha: 0.72),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MilestoneRow(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: palette.goldLight,
                      badgeText: 'Completed',
                      badgeColor: const Color(0xFF4ADE80),
                      label: 'Bond Lv.${bond.level} • ${bond.title}',
                    ),
                    const SizedBox(height: 5),
                    _MilestoneRow(
                      icon: ring.icon,
                      iconColor: ring.primaryColor,
                      badgeText: 'Day $days',
                      badgeColor: palette.goldLight,
                      label: '1 ${ring.displayName} Ring',
                    ),
                  ],
                ),
              ),
            ),

            // Layer 2: Left Ivory Parchment Stationery (diagonally clipped)
            ClipPath(
              clipper: _LeftParchmentClipper(_splitTopX, _splitBottomX),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.parchmentTop,
                      palette.parchmentBottom,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    // Subtle centered style watermark + inner border + corner flourishes
                    CustomPaint(
                      size: const Size(canvasWidth, canvasHeight),
                      painter: _ParchmentBackdropPainter(
                        palette: palette,
                        style: style,
                      ),
                    ),

                    // Formal stationery typography kept cleanly inside x = 22..338
                    Positioned(
                      left: 22,
                      top: 20,
                      width: 316,
                      bottom: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 8),
                          // Top micro-header
                          Text(
                            isAnniversary
                                ? '★  HAPPY ANNIVERSARY  ★'
                                : (isBirthday
                                    ? '★  HAPPY BIRTHDAY OATH  ★'
                                    : 'MANKAI SACRED OATH'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: palette.goldDark,
                            ),
                          ),
                          const SizedBox(height: 2),

                          // Calligraphic Certificate Title
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Certificate of Marriage',
                              style: _scriptStyle(
                                fontSize: 34,
                                color: palette.inkPrimary,
                                shadows: [
                                  Shadow(
                                    color: palette.goldPrimary.withValues(alpha: 0.45),
                                    offset: const Offset(0.8, 1.2),
                                    blurRadius: 1.5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Centered Adaptive Vow (up to 140 chars) & Ceremonial Couplet
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: 308,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '“${oath.vowMessage}”',
                                        textAlign: TextAlign.center,
                                        maxLines: 6,
                                        softWrap: true,
                                        overflow: TextOverflow.ellipsis,
                                        style: _serifVowStyle(
                                          fontSize: vowFontSize,
                                          color: palette.inkPrimary,
                                          fontWeight: FontWeight.w700,
                                          height: vowLen > 95 ? 1.18 : 1.24,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 0.8,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Colors.transparent,
                                                  palette.goldPrimary.withValues(alpha: 0.75),
                                                ],
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 6),
                                            child: Text(
                                              '✦',
                                              style: TextStyle(
                                                fontSize: 8,
                                                color: palette.goldPrimary,
                                                height: 1.0,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 36,
                                            height: 0.8,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  palette.goldPrimary.withValues(alpha: 0.75),
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        'From this day forth,\nour hearts and memories bloom together.',
                                        textAlign: TextAlign.center,
                                        style: _serifVowStyle(
                                          fontSize: coupletFontSize,
                                          color: palette.inkSecondary,
                                          fontWeight: FontWeight.w600,
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Official Date
                          Text(
                            formattedDate,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Signature Row 1: PARTNER
                          _SignatureLineRow(
                            tag: 'PARTNER',
                            name: partnerName,
                            avatarUrl: userAvatarUrl,
                            palette: palette,
                          ),
                          const SizedBox(height: 7),

                          // Signature Row 2: Role-aware (BRIDE / GROOM / BELOVED)
                          _SignatureLineRow(
                            tag: style.roleTag,
                            name: oath.characterName,
                            nativeName: oath.characterNativeName,
                            palette: palette,
                          ),
                          const SizedBox(height: 8),

                          // Bottom Certificate Serial & Primary Series
                          Text(
                            '*No. ${oath.certificateNumber}$seriesPart',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Overpass',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: palette.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Layer 3: Diagonal Satin Ribbon/Sash, Motif Accent, Wax Seal & 4-Corner Golden Filigree
            IgnorePointer(
              child: CustomPaint(
                size: const Size(canvasWidth, canvasHeight),
                painter: _RibbonAndFiligreePainter(
                  palette: palette,
                  style: style,
                  splitTopX: _splitTopX,
                  splitBottomX: _splitBottomX,
                ),
              ),
            ),

            // Crisp icon & inscription inside the Golden Wax Seal at (372, 178)
            Positioned(
              left: 344,
              top: 150,
              width: 56,
              height: 56,
              child: IgnorePointer(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      ring.icon,
                      size: 16,
                      color: const Color(0xFF5D3D08),
                    ),
                    const SizedBox(height: 1),
                    const Text(
                      'VOWS',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                        color: Color(0xFF5D3D08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeftParchmentClipper extends CustomClipper<Path> {
  final double topX;
  final double bottomX;

  const _LeftParchmentClipper(this.topX, this.bottomX);

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(topX, 0)
      ..lineTo(bottomX, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _LeftParchmentClipper oldClipper) =>
      oldClipper.topX != topX || oldClipper.bottomX != bottomX;
}

class _SignatureLineRow extends StatelessWidget {
  final String tag;
  final String name;
  final String? nativeName;
  final String? avatarUrl;
  final _CertPalette palette;

  const _SignatureLineRow({
    required this.tag,
    required this.name,
    this.nativeName,
    this.avatarUrl,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Ornamental framed tag box
        Container(
          width: 82,
          padding: const EdgeInsets.symmetric(vertical: 3.5),
          decoration: BoxDecoration(
            color: palette.goldLight.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: palette.goldPrimary, width: 1.1),
          ),
          alignment: Alignment.center,
          child: Text(
            tag,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: palette.goldDark,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (avatarUrl != null && avatarUrl!.isNotEmpty) ...[
                    ClipOval(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: AppNetworkImage(
                          imageUrl: avatarUrl,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                  if (nativeName != null && nativeName!.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '($nativeName)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Container(
                height: 1.1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      palette.goldPrimary.withValues(alpha: 0.15),
                      palette.goldPrimary.withValues(alpha: 0.85),
                      palette.goldPrimary.withValues(alpha: 0.15),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String badgeText;
  final Color badgeColor;
  final String label;

  const _MilestoneRow({
    required this.icon,
    required this.iconColor,
    required this.badgeText,
    required this.badgeColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: iconColor),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: badgeColor.withValues(alpha: 0.7),
              width: 0.8,
            ),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontFamily: 'Overpass',
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: badgeColor,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Overpass',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _RightFloralBackdropPainter extends CustomPainter {
  final _CertPalette palette;
  final OathCertificateStyle style;

  const _RightFloralBackdropPainter({
    required this.palette,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Soft luminous radial glow centered behind the portrait cameo/arch
    final centerGlow = Offset(size.width * 0.58, size.height * 0.37);
    canvas.drawCircle(
      centerGlow,
      142,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.72),
            palette.goldLight.withValues(alpha: 0.22),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: centerGlow, radius: 142)),
    );

    if (style == OathCertificateStyle.brideFloral) {
      // Delicate translucent floating 5-petal sakura silhouettes
      final petalPaint = Paint()
        ..color = palette.ribbonLight.withValues(alpha: 0.11)
        ..style = PaintingStyle.fill;
      for (final item in [
        (center: Offset(size.width * 0.24, size.height * 0.16), scale: 0.28, rot: 0.2),
        (center: Offset(size.width * 0.88, size.height * 0.20), scale: 0.24, rot: -0.4),
        (center: Offset(size.width * 0.20, size.height * 0.66), scale: 0.22, rot: 0.6),
        (center: Offset(size.width * 0.89, size.height * 0.70), scale: 0.26, rot: -0.2),
      ]) {
        canvas.save();
        canvas.translate(item.center.dx, item.center.dy);
        canvas.rotate(item.rot);
        canvas.scale(item.scale);
        for (var i = 0; i < 5; i++) {
          canvas.save();
          canvas.rotate(-math.pi / 2 + i * math.pi * 2 / 5);
          final p = Path()
            ..moveTo(0, -10)
            ..cubicTo(-30, -44, -38, -94, -9, -104)
            ..lineTo(0, -88)
            ..lineTo(9, -104)
            ..cubicTo(38, -94, 30, -44, 0, -10)
            ..close();
          canvas.drawPath(p, petalPaint);
          canvas.restore();
        }
        canvas.restore();
      }
    } else if (style == OathCertificateStyle.groomRoyal) {
      // Subtle royal diamond lattice & heraldic lozenge accents
      final latticePaint = Paint()
        ..color = palette.goldDark.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      for (var row = -1; row < 6; row++) {
        for (var col = 0; col < 5; col++) {
          final dx = size.width * (0.18 + col * 0.19) + (row.isOdd ? 18 : 0);
          final dy = size.height * (0.10 + row * 0.17);
          final d = Path()
            ..moveTo(dx, dy - 16)
            ..lineTo(dx + 13, dy)
            ..lineTo(dx, dy + 16)
            ..lineTo(dx - 13, dy)
            ..close();
          canvas.drawPath(d, latticePaint);
        }
      }
      final crestFill = Paint()
        ..color = palette.goldPrimary.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill;
      for (final center in [
        Offset(size.width * 0.23, size.height * 0.17),
        Offset(size.width * 0.89, size.height * 0.22),
        Offset(size.width * 0.22, size.height * 0.66),
        Offset(size.width * 0.89, size.height * 0.70),
      ]) {
        final lozenge = Path()
          ..moveTo(center.dx, center.dy - 14)
          ..lineTo(center.dx + 10, center.dy)
          ..lineTo(center.dx, center.dy + 14)
          ..lineTo(center.dx - 10, center.dy)
          ..close();
        canvas.drawPath(lozenge, crestFill);
      }
    } else {
      // Celestial constellation orbits & crescent starlight motifs
      final orbitPaint = Paint()
        ..color = palette.goldPrimary.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(centerGlow, 120, orbitPaint);
      canvas.drawCircle(
        centerGlow,
        152,
        orbitPaint..color = palette.ribbonLight.withValues(alpha: 0.12),
      );
      final crescentFill = Paint()
        ..color = palette.goldPrimary.withValues(alpha: 0.16)
        ..style = PaintingStyle.fill;
      for (final pt in [
        Offset(size.width * 0.23, size.height * 0.17),
        Offset(size.width * 0.89, size.height * 0.21),
      ]) {
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: pt, radius: 13)),
          Path()..addOval(Rect.fromCircle(center: pt.translate(5, -3), radius: 11)),
        );
        canvas.drawPath(moon, crescentFill);
      }
    }

    // Fine 4-point golden stardust sparkles
    final sparklePaint = Paint()..color = palette.goldPrimary.withValues(alpha: 0.7);
    for (final pt in [
      Offset(size.width * 0.26, size.height * 0.31),
      Offset(size.width * 0.87, size.height * 0.44),
      Offset(size.width * 0.29, size.height * 0.54),
      Offset(size.width * 0.86, size.height * 0.60),
    ]) {
      final star = Path()
        ..moveTo(pt.dx, pt.dy - 5)
        ..quadraticBezierTo(pt.dx, pt.dy, pt.dx + 5, pt.dy)
        ..quadraticBezierTo(pt.dx, pt.dy, pt.dx, pt.dy + 5)
        ..quadraticBezierTo(pt.dx, pt.dy, pt.dx - 5, pt.dy)
        ..quadraticBezierTo(pt.dx, pt.dy, pt.dx, pt.dy - 5)
        ..close();
      canvas.drawPath(star, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RightFloralBackdropPainter oldDelegate) =>
      oldDelegate.palette.ribbonLight != palette.ribbonLight ||
      oldDelegate.style != style;
}

class _CameoWreathPainter extends CustomPainter {
  final _CertPalette palette;
  final OathCertificateStyle style;
  final Rect cameoRect;

  const _CameoWreathPainter({
    required this.palette,
    required this.style,
    required this.cameoRect,
  });

  void _drawLeafPair(Canvas canvas, Offset pos, double tangent, Paint leafFill, Paint leafStroke) {
    for (final side in [-0.45, 0.45]) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(tangent + side);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(6, -3.5, 11, 0)
        ..quadraticBezierTo(6, 3.5, 0, 0)
        ..close();
      canvas.drawPath(leaf, leafFill);
      canvas.drawPath(leaf, leafStroke);
      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = cameoRect.center.dx;
    final cy = cameoRect.center.dy;
    final rx = cameoRect.width / 2 + 5;
    final ry = cameoRect.height / 2 + 5;

    final stemPaint = Paint()
      ..color = palette.goldPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final leafFill = Paint()
      ..color = palette.goldLight
      ..style = PaintingStyle.fill;
    final leafStroke = Paint()
      ..color = palette.goldDark.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    if (style == OathCertificateStyle.groomRoyal) {
      // Tailored laurel sprays framing lower Royal Arch perimeter (rCorner = 33)
      const rCorner = 33.0;
      for (final dir in [-1.0, 1.0]) {
        final cornerCenterX = dir > 0
            ? cameoRect.right - 28.0
            : cameoRect.left + 28.0;
        final cornerCenterY = cameoRect.bottom - 28.0;
        final stemPath = Path()
          ..moveTo(cx + dir * 16, cameoRect.bottom + 5)
          ..lineTo(cornerCenterX, cameoRect.bottom + 5);
        for (var i = 1; i <= 8; i++) {
          final a = (math.pi / 2) - dir * (i / 8) * (math.pi / 2);
          stemPath.lineTo(
            cornerCenterX + math.cos(a) * rCorner,
            cornerCenterY + math.sin(a) * rCorner,
          );
        }
        stemPath.lineTo(
          dir > 0 ? cameoRect.right + 5 : cameoRect.left - 5,
          cornerCenterY - 46,
        );
        canvas.drawPath(stemPath, stemPaint);

        final samples = <(Offset, double)>[
          (Offset(cx + dir * 34, cameoRect.bottom + 5), dir > 0 ? 0.0 : math.pi),
          (Offset(cx + dir * 56, cameoRect.bottom + 5), dir > 0 ? 0.0 : math.pi),
          (
            Offset(
              cornerCenterX + math.cos(math.pi / 2 - dir * 0.55) * rCorner,
              cornerCenterY + math.sin(math.pi / 2 - dir * 0.55) * rCorner,
            ),
            dir > 0 ? -0.55 : math.pi + 0.55,
          ),
          (
            Offset(
              cornerCenterX + math.cos(math.pi / 2 - dir * 1.15) * rCorner,
              cornerCenterY + math.sin(math.pi / 2 - dir * 1.15) * rCorner,
            ),
            dir > 0 ? -1.15 : math.pi + 1.15,
          ),
          (
            Offset(dir > 0 ? cameoRect.right + 5 : cameoRect.left - 5, cornerCenterY - 22),
            -math.pi / 2,
          ),
          (
            Offset(dir > 0 ? cameoRect.right + 5 : cameoRect.left - 5, cornerCenterY - 44),
            -math.pi / 2,
          ),
        ];
        for (final s in samples) {
          _drawLeafPair(canvas, s.$1, s.$2, leafFill, leafStroke);
        }
      }

      // Royal diamond crest & miniature crown clasp at bottom center
      final apex = Offset(cx, cameoRect.bottom + 4);
      final crown = Path()
        ..moveTo(apex.dx - 9, apex.dy - 5)
        ..lineTo(apex.dx - 6, apex.dy - 11)
        ..lineTo(apex.dx - 2.5, apex.dy - 7)
        ..lineTo(apex.dx, apex.dy - 13)
        ..lineTo(apex.dx + 2.5, apex.dy - 7)
        ..lineTo(apex.dx + 6, apex.dy - 11)
        ..lineTo(apex.dx + 9, apex.dy - 5)
        ..close();
      canvas.drawPath(crown, Paint()..color = palette.goldLight);
      canvas.drawPath(crown, leafStroke);

      final diamond = Path()
        ..moveTo(apex.dx, apex.dy - 6)
        ..lineTo(apex.dx + 9, apex.dy + 2)
        ..lineTo(apex.dx, apex.dy + 11)
        ..lineTo(apex.dx - 9, apex.dy + 2)
        ..close();
      canvas.drawPath(diamond, Paint()..color = palette.ribbonLight);
      canvas.drawPath(
        diamond,
        Paint()
          ..color = palette.goldLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      return;
    }

    // Symmetric left and right golden laurel arcs hugging lower oval rim
    for (final dir in [-1.0, 1.0]) {
      final arcPath = Path();
      const steps = 16;
      for (var i = 0; i <= steps; i++) {
        // Angle from bottom apex (pi/2) curving up sides (~70 deg)
        final theta = (math.pi / 2) + dir * (0.14 + (i / steps) * 1.02);
        final pt = Offset(cx + math.cos(theta) * rx, cy + math.sin(theta) * ry);
        if (i == 0) {
          arcPath.moveTo(pt.dx, pt.dy);
        } else {
          arcPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(arcPath, stemPaint);

      // Pairs of delicate leaves along the branch
      for (final t in [0.28, 0.50, 0.72, 0.94, 1.12]) {
        final theta = (math.pi / 2) + dir * t;
        final pos = Offset(cx + math.cos(theta) * rx, cy + math.sin(theta) * ry);
        final tangent = theta + (dir > 0 ? math.pi / 2 : -math.pi / 2);
        _drawLeafPair(canvas, pos, tangent, leafFill, leafStroke);
      }
    }

    final apex = Offset(cx, cameoRect.bottom + 4);
    if (style == OathCertificateStyle.brideFloral) {
      // Miniature 5-petal sakura blossom jewel at bottom apex of the oval cameo
      final flowerPaint = Paint()
        ..color = palette.ribbonLight
        ..style = PaintingStyle.fill;
      final petalBorder = Paint()
        ..color = palette.goldLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      for (var i = 0; i < 5; i++) {
        canvas.save();
        canvas.translate(apex.dx, apex.dy);
        canvas.rotate(-math.pi / 2 + i * math.pi * 2 / 5);
        final p = Path()
          ..moveTo(0, -1.5)
          ..cubicTo(-4.5, -5.5, -5.5, -11.5, -1.2, -12.5)
          ..lineTo(0, -10.5)
          ..lineTo(1.2, -12.5)
          ..cubicTo(5.5, -11.5, 4.5, -5.5, 0, -1.5)
          ..close();
        canvas.drawPath(p, flowerPaint);
        canvas.drawPath(p, petalBorder);
        canvas.restore();
      }
      canvas.drawCircle(apex, 3.2, Paint()..color = palette.goldLight);
    } else {
      // Radiant 4-point diamond starlight gem clasp with halo ring
      canvas.drawCircle(
        apex,
        10.5,
        Paint()
          ..color = palette.goldPrimary.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      final star = Path()
        ..moveTo(apex.dx, apex.dy - 12)
        ..quadraticBezierTo(apex.dx + 2.5, apex.dy - 2.5, apex.dx + 12, apex.dy)
        ..quadraticBezierTo(apex.dx + 2.5, apex.dy + 2.5, apex.dx, apex.dy + 12)
        ..quadraticBezierTo(apex.dx - 2.5, apex.dy + 2.5, apex.dx - 12, apex.dy)
        ..quadraticBezierTo(apex.dx - 2.5, apex.dy - 2.5, apex.dx, apex.dy - 12)
        ..close();
      canvas.drawPath(star, Paint()..color = palette.ribbonLight);
      canvas.drawPath(
        star,
        Paint()
          ..color = palette.goldLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.drawCircle(apex, 2.8, Paint()..color = palette.goldLight);
    }
  }

  @override
  bool shouldRepaint(covariant _CameoWreathPainter oldDelegate) =>
      oldDelegate.palette.ribbonLight != palette.ribbonLight ||
      oldDelegate.style != style;
}

class _ParchmentBackdropPainter extends CustomPainter {
  final _CertPalette palette;
  final OathCertificateStyle style;

  const _ParchmentBackdropPainter({
    required this.palette,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wmPaint = Paint()
      ..color = palette.watermarkColor
      ..style = PaintingStyle.fill;
    const cx = 180.0;
    const cy = 198.0;

    if (style == OathCertificateStyle.brideFloral) {
      // Subtle centered 5-petal Mankai sakura watermark on parchment
      for (var i = 0; i < 5; i++) {
        final angle = -math.pi / 2 + (i * math.pi * 2 / 5);
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(angle);
        final petal = Path()
          ..moveTo(0, -10)
          ..cubicTo(-34, -46, -42, -102, -10, -112)
          ..lineTo(0, -96)
          ..lineTo(10, -112)
          ..cubicTo(42, -102, 34, -46, 0, -10)
          ..close();
        canvas.drawPath(petal, wmPaint);
        canvas.restore();
      }
    } else if (style == OathCertificateStyle.groomRoyal) {
      // Subtle heraldic 8-point royal crest & shield watermark
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(i * math.pi / 4);
        final r = i.isEven ? 96.0 : 62.0;
        final spike = Path()
          ..moveTo(0, -12)
          ..lineTo(-10, -r * 0.52)
          ..lineTo(0, -r)
          ..lineTo(10, -r * 0.52)
          ..close();
        canvas.drawPath(spike, wmPaint);
        canvas.restore();
      }
      canvas.drawCircle(
        const Offset(cx, cy),
        46,
        Paint()
          ..color = palette.watermarkColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    } else {
      // Subtle celestial starlight & concentric halo watermark
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(i * math.pi / 4);
        final r = i.isEven ? 98.0 : 58.0;
        final ray = Path()
          ..moveTo(0, -8)
          ..quadraticBezierTo(-8, -r * 0.45, 0, -r)
          ..quadraticBezierTo(8, -r * 0.45, 0, -8)
          ..close();
        canvas.drawPath(ray, wmPaint);
        canvas.restore();
      }
      final ringPaint = Paint()
        ..color = palette.watermarkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawCircle(const Offset(cx, cy), 56, ringPaint);
      canvas.drawCircle(const Offset(cx, cy), 82, ringPaint..strokeWidth = 1.4);
    }

    // Subtle inner hairline frame
    final framePaint = Paint()
      ..color = palette.goldPrimary.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(9, 9, size.width - 18, size.height - 18),
        const Radius.circular(9),
      ),
      framePaint,
    );

    // Top center decorative flourish above "Certificate of Marriage"
    final flourishPaint = Paint()
      ..color = palette.goldPrimary.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    const fx = 180.0;
    const fy = 17.0;
    final leftArc = Path()
      ..moveTo(fx - 8, fy)
      ..quadraticBezierTo(fx - 26, fy - 6, fx - 44, fy + 2);
    final rightArc = Path()
      ..moveTo(fx + 8, fy)
      ..quadraticBezierTo(fx + 26, fy - 6, fx + 44, fy + 2);
    canvas.drawPath(leftArc, flourishPaint);
    canvas.drawPath(rightArc, flourishPaint);
    canvas.drawCircle(
      const Offset(fx, fy - 1),
      2.4,
      Paint()..color = palette.goldPrimary,
    );
  }

  @override
  bool shouldRepaint(covariant _ParchmentBackdropPainter oldDelegate) =>
      oldDelegate.palette.ribbonLight != palette.ribbonLight ||
      oldDelegate.style != style;
}

class _RibbonAndFiligreePainter extends CustomPainter {
  final _CertPalette palette;
  final OathCertificateStyle style;
  final double splitTopX;
  final double splitBottomX;

  const _RibbonAndFiligreePainter({
    required this.palette,
    required this.style,
    required this.splitTopX,
    required this.splitBottomX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final top = Offset(splitTopX, 0);
    final bottom = Offset(splitBottomX, size.height);
    final halfW = style == OathCertificateStyle.groomRoyal ? 12.5 : 11.0;

    // 1. Diagonal Satin Ribbon / Ceremonial Sash with drop shadow
    final ribbonPath = Path()
      ..moveTo(top.dx - halfW, top.dy - 4)
      ..lineTo(top.dx + halfW, top.dy - 4)
      ..lineTo(bottom.dx + halfW, bottom.dy + 4)
      ..lineTo(bottom.dx - halfW, bottom.dy + 4)
      ..close();

    canvas.drawShadow(ribbonPath, Colors.black.withValues(alpha: 0.6), 8, false);
    canvas.drawPath(
      ribbonPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            palette.ribbonDark,
            palette.ribbonLight,
            palette.ribbonDark,
          ],
        ).createShader(Rect.fromLTWH(splitTopX - 15, 0, 80, size.height)),
    );

    // Thin gold piping along both ribbon edges
    final edgePaint = Paint()
      ..color = palette.goldLight.withValues(alpha: 0.72)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(top.dx - (halfW - 2), 0),
      Offset(bottom.dx - (halfW - 2), size.height),
      edgePaint,
    );
    canvas.drawLine(
      Offset(top.dx + (halfW - 2), 0),
      Offset(bottom.dx + (halfW - 2), size.height),
      edgePaint,
    );
    if (style == OathCertificateStyle.groomRoyal) {
      // Double inner gold sash piping for formal ceremonial sash look
      final innerPipe = Paint()
        ..color = palette.goldLight.withValues(alpha: 0.36)
        ..strokeWidth = 0.7
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(top.dx - 7, 0), Offset(bottom.dx - 7, size.height), innerPipe);
      canvas.drawLine(Offset(top.dx + 7, 0), Offset(bottom.dx + 7, size.height), innerPipe);
    }

    // 2. Style-specific Accent & Twin Ribbon Tails around (372, 178)
    const bowCenter = Offset(372, 178);
    final bowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.ribbonLight, palette.ribbonDark],
      ).createShader(Rect.fromCenter(center: bowCenter, width: 110, height: 110));

    if (style == OathCertificateStyle.brideFloral) {
      // Twin V-notched ribbon tails hanging downward
      final leftTail = Path()
        ..moveTo(bowCenter.dx - 8, bowCenter.dy + 8)
        ..lineTo(bowCenter.dx - 38, bowCenter.dy + 78)
        ..lineTo(bowCenter.dx - 24, bowCenter.dy + 68)
        ..lineTo(bowCenter.dx - 15, bowCenter.dy + 84)
        ..lineTo(bowCenter.dx - 2, bowCenter.dy + 12)
        ..close();
      final rightTail = Path()
        ..moveTo(bowCenter.dx + 8, bowCenter.dy + 8)
        ..lineTo(bowCenter.dx + 44, bowCenter.dy + 76)
        ..lineTo(bowCenter.dx + 28, bowCenter.dy + 66)
        ..lineTo(bowCenter.dx + 21, bowCenter.dy + 82)
        ..lineTo(bowCenter.dx + 2, bowCenter.dy + 12)
        ..close();
      canvas.drawShadow(leftTail, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawShadow(rightTail, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawPath(leftTail, bowPaint);
      canvas.drawPath(rightTail, bowPaint);

      // Left & Right Bow Loops (only on Bride • Floral)
      final leftLoop = Path()
        ..moveTo(bowCenter.dx - 4, bowCenter.dy - 4)
        ..cubicTo(
          bowCenter.dx - 52,
          bowCenter.dy - 34,
          bowCenter.dx - 56,
          bowCenter.dy + 28,
          bowCenter.dx - 4,
          bowCenter.dy + 6,
        )
        ..close();
      final rightLoop = Path()
        ..moveTo(bowCenter.dx + 4, bowCenter.dy - 4)
        ..cubicTo(
          bowCenter.dx + 52,
          bowCenter.dy - 34,
          bowCenter.dx + 56,
          bowCenter.dy + 28,
          bowCenter.dx + 4,
          bowCenter.dy + 6,
        )
        ..close();
      canvas.drawShadow(leftLoop, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawShadow(rightLoop, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawPath(leftLoop, bowPaint);
      canvas.drawPath(rightLoop, bowPaint);
      canvas.drawPath(leftLoop, edgePaint);
      canvas.drawPath(rightLoop, edgePaint);
    } else if (style == OathCertificateStyle.groomRoyal) {
      // Groom • Royal: Clean twin heraldic sash streamers + tailored gold collar (NO butterfly bow loops)
      final leftStreamer = Path()
        ..moveTo(bowCenter.dx - 11, bowCenter.dy + 10)
        ..lineTo(bowCenter.dx - 24, bowCenter.dy + 76)
        ..lineTo(bowCenter.dx - 12, bowCenter.dy + 66)
        ..lineTo(bowCenter.dx - 2, bowCenter.dy + 80)
        ..lineTo(bowCenter.dx - 1, bowCenter.dy + 14)
        ..close();
      final rightStreamer = Path()
        ..moveTo(bowCenter.dx + 11, bowCenter.dy + 10)
        ..lineTo(bowCenter.dx + 28, bowCenter.dy + 74)
        ..lineTo(bowCenter.dx + 16, bowCenter.dy + 64)
        ..lineTo(bowCenter.dx + 7, bowCenter.dy + 78)
        ..lineTo(bowCenter.dx + 3, bowCenter.dy + 14)
        ..close();
      canvas.drawShadow(leftStreamer, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawShadow(rightStreamer, Colors.black.withValues(alpha: 0.55), 5, false);
      canvas.drawPath(leftStreamer, bowPaint);
      canvas.drawPath(rightStreamer, bowPaint);
      canvas.drawPath(leftStreamer, edgePaint);
      canvas.drawPath(rightStreamer, edgePaint);

      // Tailored horizontal ceremonial clasp bar behind seal
      final claspBar = Path()
        ..moveTo(bowCenter.dx - 34, bowCenter.dy - 7)
        ..lineTo(bowCenter.dx + 34, bowCenter.dy - 7)
        ..lineTo(bowCenter.dx + 29, bowCenter.dy + 7)
        ..lineTo(bowCenter.dx - 29, bowCenter.dy + 7)
        ..close();
      canvas.drawShadow(claspBar, Colors.black.withValues(alpha: 0.45), 4, false);
      canvas.drawPath(claspBar, bowPaint);
      canvas.drawPath(claspBar, edgePaint);
    } else {
      // Beloved • Celestial: Graceful slim twin ribbon streamers (NO fluffy bow loops)
      final leftTail = Path()
        ..moveTo(bowCenter.dx - 8, bowCenter.dy + 10)
        ..lineTo(bowCenter.dx - 27, bowCenter.dy + 76)
        ..lineTo(bowCenter.dx - 15, bowCenter.dy + 68)
        ..lineTo(bowCenter.dx - 6, bowCenter.dy + 82)
        ..lineTo(bowCenter.dx - 1, bowCenter.dy + 14)
        ..close();
      final rightTail = Path()
        ..moveTo(bowCenter.dx + 8, bowCenter.dy + 10)
        ..lineTo(bowCenter.dx + 31, bowCenter.dy + 75)
        ..lineTo(bowCenter.dx + 19, bowCenter.dy + 67)
        ..lineTo(bowCenter.dx + 11, bowCenter.dy + 81)
        ..lineTo(bowCenter.dx + 2, bowCenter.dy + 14)
        ..close();
      canvas.drawShadow(leftTail, Colors.black.withValues(alpha: 0.5), 5, false);
      canvas.drawShadow(rightTail, Colors.black.withValues(alpha: 0.5), 5, false);
      canvas.drawPath(leftTail, bowPaint);
      canvas.drawPath(rightTail, bowPaint);
      canvas.drawPath(leftTail, edgePaint);
      canvas.drawPath(rightTail, edgePaint);
    }

    // 3. Embossed Scalloped Golden Wax Seal at bowCenter
    final sealPath = Path();
    const lobes = 12;
    const outerR = 27.5;
    const innerR = 24.5;
    for (var i = 0; i < lobes * 2; i++) {
      final a = (i * math.pi) / lobes;
      final r = i.isEven ? outerR : innerR;
      final pt = Offset(
        bowCenter.dx + math.cos(a) * r,
        bowCenter.dy + math.sin(a) * r,
      );
      if (i == 0) {
        sealPath.moveTo(pt.dx, pt.dy);
      } else {
        sealPath.lineTo(pt.dx, pt.dy);
      }
    }
    sealPath.close();

    canvas.drawShadow(sealPath, Colors.black.withValues(alpha: 0.65), 7, false);
    canvas.drawPath(
      sealPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.goldLight, palette.goldPrimary, palette.goldDark],
        ).createShader(Rect.fromCircle(center: bowCenter, radius: outerR)),
    );
    canvas.drawCircle(
      bowCenter,
      20.5,
      Paint()
        ..color = palette.goldDark.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // 4. Outer Card Gold Frame & 4-Corner Botanical Filigree Scrolls
    final outerFrame = Paint()
      ..color = palette.goldPrimary.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
        const Radius.circular(13),
      ),
      outerFrame,
    );

    _drawCornerFiligree(canvas, const Offset(8, 8), 1, 1);
    _drawCornerFiligree(canvas, Offset(size.width - 8, 8), -1, 1);
    _drawCornerFiligree(canvas, Offset(8, size.height - 8), 1, -1);
    _drawCornerFiligree(canvas, Offset(size.width - 8, size.height - 8), -1, -1);
  }

  void _drawCornerFiligree(Canvas canvas, Offset origin, double sx, double sy) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = palette.goldPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;

    final mainScroll = Path()
      ..moveTo(0, 44)
      ..cubicTo(4, 14, 14, 4, 44, 0);
    final innerCurl = Path()
      ..moveTo(8, 32)
      ..cubicTo(10, 16, 16, 10, 32, 8)
      ..cubicTo(24, 14, 22, 22, 16, 20);
    final secondaryWave = Path()
      ..moveTo(0, 26)
      ..quadraticBezierTo(10, 22, 18, 12)
      ..quadraticBezierTo(22, 6, 26, 0);

    canvas.drawPath(mainScroll, stroke);
    canvas.drawPath(innerCurl, stroke..strokeWidth = 1.3);
    canvas.drawPath(secondaryWave, stroke..strokeWidth = 1.1);

    final leafFill = Paint()..color = palette.goldLight.withValues(alpha: 0.9);
    canvas.drawCircle(const Offset(5, 5), 2.8, leafFill);
    canvas.drawCircle(const Offset(42, 3), 1.8, leafFill);
    canvas.drawCircle(const Offset(3, 42), 1.8, leafFill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RibbonAndFiligreePainter oldDelegate) =>
      oldDelegate.palette.ribbonLight != palette.ribbonLight ||
      oldDelegate.style != style;
}
