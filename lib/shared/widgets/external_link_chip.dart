import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class ExternalLinkChip extends StatelessWidget {
  final String site;
  final String url;
  final String? iconUrl;
  final String? colorHex;
  final String? type;
  final String? language;
  final VoidCallback? onTap;

  const ExternalLinkChip({
    super.key,
    required this.site,
    required this.url,
    this.iconUrl,
    this.colorHex,
    this.type,
    this.language,
    this.onTap,
  });

  static Color? parseHexColor(String? hex) {
    final trimmed = hex?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final clean = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      return val != null ? Color(val) : null;
    }
    if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      return val != null ? Color(val) : null;
    }
    return null;
  }

  static Color resolveBrandColor(
    String site,
    String? colorHex,
    Color fallbackAccent,
  ) {
    final parsed = parseHexColor(colorHex);
    if (parsed != null) return parsed;
    final lower = site.toLowerCase();
    if (lower.contains('anilist')) return const Color(0xFF02A9FF);
    if (lower.contains('myanimelist')) return const Color(0xFF2E51A2);
    if (lower.contains('youtube')) return const Color(0xFFFF0000);
    if (lower.contains('crunchyroll')) return const Color(0xFFF88B24);
    if (lower.contains('netflix')) return const Color(0xFFE50914);
    if (lower.contains('bilibili')) return const Color(0xFF00A1D6);
    if (lower.contains('twitter') || lower == 'x') return const Color(0xFF1D1D1F);
    if (lower.contains('instagram')) return const Color(0xFFE1306C);
    if (lower.contains('tiktok')) return const Color(0xFF111111);
    if (lower.contains('hulu')) return const Color(0xFF1CE783);
    if (lower.contains('amazon') || lower.contains('prime')) {
      return const Color(0xFFFF9900);
    }
    if (lower.contains('disney')) return const Color(0xFF113CCF);
    if (lower.contains('discord')) return const Color(0xFF5865F2);
    if (lower.contains('reddit')) return const Color(0xFFFF4500);
    if (lower.contains('manga plus')) return const Color(0xFFDC0914);
    if (lower.contains('viz')) return const Color(0xFFE51937);
    if (lower.contains('bookwalker')) return const Color(0xFF00A0E9);
    if (lower.contains('wikipedia')) return const Color(0xFF54595D);
    return fallbackAccent;
  }

  static String? shortLanguageBadge(String? language) {
    final l = language?.trim().toLowerCase() ?? '';
    if (l.isEmpty) return null;
    switch (l) {
      case 'japanese':
        return 'JP';
      case 'english':
        return 'EN';
      case 'korean':
        return 'KR';
      case 'chinese':
        return 'ZH';
      case 'indonesian':
        return 'ID';
      case 'spanish':
        return 'ES';
      case 'french':
        return 'FR';
      case 'german':
        return 'DE';
      default:
        return l.length >= 2 ? l.substring(0, 2).toUpperCase() : null;
    }
  }

  Widget _buildFallbackGlyph(Color brandColor) {
    final lower = site.toLowerCase();
    final fg = brandColor.computeLuminance() > 0.6 ? Colors.black : Colors.white;
    if (lower == 'anilist' || lower.contains('anilist')) {
      return Text(
        'AL',
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: fg,
          letterSpacing: -0.4,
        ),
      );
    }
    if (lower.contains('myanimelist')) {
      return Text(
        'MAL',
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: 7.5,
          fontWeight: FontWeight.w900,
          color: fg,
          letterSpacing: -0.5,
        ),
      );
    }
    IconData iconData = Icons.open_in_new_rounded;
    final upperType = type?.toUpperCase() ?? '';
    if (lower.contains('official') || lower.contains('website') || lower.contains('wikipedia')) {
      iconData = Icons.language_rounded;
    } else if (lower.contains('twitter') || lower == 'x' || lower.contains('tiktok') || lower.contains('instagram') || upperType == 'SOCIAL') {
      iconData = Icons.alternate_email_rounded;
    } else if (lower.contains('manga') || lower.contains('viz') || lower.contains('book') || lower.contains('comic')) {
      iconData = Icons.menu_book_rounded;
    } else if (upperType == 'STREAMING' || lower.contains('youtube') || lower.contains('netflix') || lower.contains('crunchyroll') || lower.contains('bilibili')) {
      iconData = Icons.play_arrow_rounded;
    } else if (upperType == 'INFO') {
      iconData = Icons.public_rounded;
    }
    return Icon(iconData, size: 13, color: fg);
  }

  @override
  Widget build(BuildContext context) {
    final brandColor = resolveBrandColor(site, colorHex, context.appAccent);
    final langTag = shortLanguageBadge(language);
    final hasRemoteIcon = iconUrl != null && iconUrl!.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: url.isNotEmpty ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 6, 10, 6),
          decoration: BoxDecoration(
            color: context.appCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: brandColor.withValues(alpha: 0.38),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: brandColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: hasRemoteIcon
                    ? Padding(
                        padding: const EdgeInsets.all(3),
                        child: CachedNetworkImage(
                          imageUrl: iconUrl!,
                          width: 14,
                          height: 14,
                          fit: BoxFit.contain,
                          errorWidget: (_, _, _) => _buildFallbackGlyph(brandColor),
                        ),
                      )
                    : _buildFallbackGlyph(brandColor),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  site,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.appTextPrimary,
                  ),
                ),
              ),
              if (langTag != null) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: brandColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    langTag,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: context.appTextSecondary,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_outward_rounded,
                size: 12,
                color: context.appTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
