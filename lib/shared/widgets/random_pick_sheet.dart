import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/animations/app_motion.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/text_util.dart';
import '../../features/media_detail/presentation/media_detail_screen.dart';
import '../image/app_network_image.dart';

/// Fun random recommendation sheet ("Spin to Watch") picking from a list of media
/// maps or fetching randomized catalog batches via [onFetchMore].
class RandomPickSheet extends StatefulWidget {
  final List<Map<String, dynamic>> mediaList;
  final Future<List<Map<String, dynamic>>> Function()? onFetchMore;
  final String titlePreference;
  final String contextTitle;

  const RandomPickSheet({
    super.key,
    required this.mediaList,
    this.onFetchMore,
    required this.titlePreference,
    required this.contextTitle,
  });

  static void show(
    BuildContext context, {
    required List<Map<String, dynamic>> mediaList,
    Future<List<Map<String, dynamic>>> Function()? onFetchMore,
    String titlePreference = 'ROMAJI',
    String contextTitle = 'Random Pick',
  }) {
    if (mediaList.isEmpty && onFetchMore == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No titles available to pick from.')),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => RandomPickSheet(
        mediaList: mediaList,
        onFetchMore: onFetchMore,
        titlePreference: titlePreference,
        contextTitle: contextTitle,
      ),
    );
  }

  @override
  State<RandomPickSheet> createState() => _RandomPickSheetState();
}

class _RandomPickSheetState extends State<RandomPickSheet> {
  final _rng = Random();
  final List<Map<String, dynamic>> _pool = [];
  final Set<int> _seenIds = {};
  int? _pickedIndex;
  int _spinCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _pool.addAll(widget.mediaList);
    if (_pool.isNotEmpty) {
      _pickedIndex = _pickNextIndex();
    } else if (widget.onFetchMore != null) {
      _fetchAndSpin();
    }
  }

  int _pickNextIndex() {
    if (_pool.isEmpty) return 0;
    final unseen = <int>[];
    for (var i = 0; i < _pool.length; i++) {
      final id = _pool[i]['id'] as int?;
      if (id == null || !_seenIds.contains(id)) {
        unseen.add(i);
      }
    }
    if (unseen.isEmpty) {
      _seenIds.clear();
      return _rng.nextInt(_pool.length);
    }
    final chosen = unseen[_rng.nextInt(unseen.length)];
    final id = _pool[chosen]['id'] as int?;
    if (id != null) _seenIds.add(id);
    return chosen;
  }

  Future<void> _fetchAndSpin() async {
    if (_isLoading || widget.onFetchMore == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final batch = await widget.onFetchMore!();
      if (!mounted) return;
      if (batch.isNotEmpty) {
        final existingIds = _pool.map((e) => e['id']).toSet();
        for (final item in batch) {
          final id = item['id'];
          if (id == null || !existingIds.contains(id)) {
            _pool.add(item);
            if (id != null) existingIds.add(id);
          }
        }
      }
      if (_pool.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No matching titles found for this filter.';
        });
        return;
      }
      setState(() {
        _pickedIndex = _pickNextIndex();
        _spinCount++;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load random pick: $e';
      });
    }
  }

  Future<void> _spinAgain() async {
    if (_isLoading) return;
    HapticFeedback.lightImpact();
    final remainingUnseen = _pool
        .where((e) => e['id'] != null && !_seenIds.contains(e['id']))
        .length;

    // Fetch a fresh random catalog page when pool runs low on discovery mode
    if (widget.onFetchMore != null && (remainingUnseen <= 2 || _pool.isEmpty)) {
      await _fetchAndSpin();
      return;
    }

    if (_pool.length <= 1 && widget.onFetchMore == null) return;
    var next = _pickNextIndex();
    if (_pool.length > 1 && next == _pickedIndex) {
      next = (next + 1) % _pool.length;
    }
    setState(() {
      _pickedIndex = next;
      _spinCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.appAccent;
    final fgOnAccent =
        accent.computeLuminance() > 0.55 ? Colors.black : Colors.white;
    final media =
        (_pickedIndex != null && _pickedIndex! < _pool.length) ? _pool[_pickedIndex!] : null;
    final id = media?['id'] as int?;
    final title = media != null
        ? TextUtil.getPreferredTitle(media['title'], preference: widget.titlePreference)
        : '';
    final cover = media != null
        ? ((media['coverImage']?['extraLarge'] ??
            media['coverImage']?['large'] ??
            media['coverImage']?['medium']) as String?)
        : null;
    final format =
        media != null ? TextUtil.formatMediaFormat(media['format'] as String?) : '';
    final year = media?['startDate']?['year'] as int? ?? media?['seasonYear'] as int?;
    final episodes = media?['episodes'] as int?;
    final chapters = media?['chapters'] as int?;
    final lengthLabel = episodes != null
        ? '$episodes eps'
        : (chapters != null ? '$chapters ch' : null);
    final avgScore = media?['averageScore'] as int?;
    final genres = (media?['genres'] as List?)?.cast<String>() ?? const [];
    final canSpin = !_isLoading && (_pool.length > 1 || widget.onFetchMore != null);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: context.appBorder),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.appBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.casino_rounded, color: accent, size: 18),
                const SizedBox(width: 6),
                Text(
                  widget.contextTitle,
                  style: AppTypography.style(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_isLoading && media == null)
              SizedBox(
                height: 250,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: accent, strokeWidth: 2.5),
                      const SizedBox(height: 12),
                      Text(
                        'Rolling a random title...',
                        style: AppTypography.style(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.appTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (_errorMessage != null && media == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(Icons.casino_outlined, size: 42, color: context.appTextMuted),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTypography.style(
                        fontSize: 12.5,
                        color: context.appTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _fetchAndSpin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: fgOnAccent,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (media != null)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutBack,
                child: Column(
                  key: ValueKey('${id}_$_spinCount'),
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.22),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12.5),
                        child: AppNetworkImage(
                          imageUrl: cover,
                          width: 136,
                          height: 196,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.style(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: context.appTextPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (format.isNotEmpty) _metaChip(context, format),
                        if (year != null) _metaChip(context, '$year'),
                        if (lengthLabel != null) _metaChip(context, lengthLabel),
                        if (avgScore != null && avgScore > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF46C07B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '★ $avgScore%',
                              style: AppTypography.style(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF46C07B),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (genres.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        genres.take(3).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.style(
                          fontSize: 11.5,
                          color: context.appTextMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canSpin ? _spinAgain : null,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: context.appBorder),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _isLoading
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2, color: accent),
                          )
                        : Icon(Icons.refresh_rounded, size: 18, color: context.appTextPrimary),
                    label: Text(
                      _isLoading ? 'Spinning...' : 'Spin Again',
                      style: AppTypography.style(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: context.appTextPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (id == null || _isLoading)
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            Navigator.of(context).push(
                              AppPageRoute(page: MediaDetailScreen(mediaId: id)),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: fgOnAccent,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: Icon(Icons.open_in_new_rounded, size: 17, color: fgOnAccent),
                    label: Text(
                      'View Details',
                      style: AppTypography.style(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: fgOnAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.appInputSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.appBorder),
      ),
      child: Text(
        label,
        style: AppTypography.style(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: context.appTextSecondary,
        ),
      ),
    );
  }
}
