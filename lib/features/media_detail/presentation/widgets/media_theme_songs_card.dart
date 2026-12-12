import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/widgets/in_app_video_dialog.dart';
import '../../data/theme_audio_service.dart';

class _ThemeTabMeta {
  final String keyName;
  final String label;
  final List<Map<String, dynamic>> items;
  final Color color;
  final String emptyMessage;

  const _ThemeTabMeta({
    required this.keyName,
    required this.label,
    required this.items,
    required this.color,
    required this.emptyMessage,
  });
}

class MediaThemeSongsCard extends StatefulWidget {
  final String animeTitle;
  final List<Map<String, dynamic>> openings;
  final List<Map<String, dynamic>> endings;
  final List<Map<String, dynamic>> insertSongs;
  final bool isLoading;

  const MediaThemeSongsCard({
    super.key,
    required this.animeTitle,
    required this.openings,
    required this.endings,
    this.insertSongs = const [],
    this.isLoading = false,
  });

  @override
  State<MediaThemeSongsCard> createState() => _MediaThemeSongsCardState();
}

class _MediaThemeSongsCardState extends State<MediaThemeSongsCard> {
  static const Color _opColor = Color(0xFF00B4D8);
  static const Color _edColor = Color(0xFFE040FB);
  static const Color _inColor = Color(0xFFFFB74D);

  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _syncDefaultTab();
  }

  @override
  void didUpdateWidget(covariant MediaThemeSongsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openings != widget.openings ||
        oldWidget.endings != widget.endings ||
        oldWidget.insertSongs != widget.insertSongs ||
        oldWidget.isLoading != widget.isLoading) {
      _syncDefaultTab();
    }
  }

  @override
  void dispose() {
    ThemeAudioService.instance.stop();
    super.dispose();
  }

  List<_ThemeTabMeta> _buildTabs() {
    return [
      _ThemeTabMeta(
        keyName: 'op',
        label: 'Openings (${widget.openings.length})',
        items: widget.openings,
        color: _opColor,
        emptyMessage: 'No opening themes found',
      ),
      _ThemeTabMeta(
        keyName: 'ed',
        label: 'Endings (${widget.endings.length})',
        items: widget.endings,
        color: _edColor,
        emptyMessage: 'No ending themes found',
      ),
      if (widget.insertSongs.isNotEmpty)
        _ThemeTabMeta(
          keyName: 'in',
          label: 'Inserts (${widget.insertSongs.length})',
          items: widget.insertSongs,
          color: _inColor,
          emptyMessage: 'No insert songs found',
        ),
    ];
  }

  void _syncDefaultTab() {
    final tabs = _buildTabs();
    if (_selectedTab >= tabs.length) {
      _selectedTab = 0;
    }
    if (tabs[_selectedTab].items.isEmpty) {
      final firstNonEmpty = tabs.indexWhere((t) => t.items.isNotEmpty);
      if (firstNonEmpty != -1) {
        _selectedTab = firstNonEmpty;
      }
    }
  }

  String _trackId(String tabKey, Map<String, dynamic> song) {
    final type = song['type'] as String? ?? tabKey;
    final name = song['name'] as String? ?? '';
    final artist = song['artist'] as String? ?? '';
    return '$tabKey:$type:$name:$artist';
  }

  List<String> _buildCdnUrlsFromRaw(String? rawAsset) {
    final asset = rawAsset?.trim() ?? '';
    if (asset.isEmpty) return const [];
    if (asset.startsWith('http://') || asset.startsWith('https://')) {
      return [asset];
    }
    return [
      'https://eudist.animemusicquiz.com/$asset',
      'https://naedist.animemusicquiz.com/$asset',
    ];
  }

  List<String> _extractAudioUrls(Map<String, dynamic> song) {
    final rawUrls = song['audioUrls'];
    if (rawUrls is List && rawUrls.isNotEmpty) {
      return rawUrls.whereType<String>().where((u) => u.isNotEmpty).toList();
    }
    return _buildCdnUrlsFromRaw(song['audio'] as String?);
  }

  List<String> _extractVideoUrls(Map<String, dynamic> song) {
    final rawUrls = song['videoUrls'];
    if (rawUrls is List && rawUrls.isNotEmpty) {
      return rawUrls.whereType<String>().where((u) => u.isNotEmpty).toList();
    }
    final hqUrls = _buildCdnUrlsFromRaw(song['hq'] as String?);
    if (hqUrls.isNotEmpty) return hqUrls;
    return _buildCdnUrlsFromRaw(song['mq'] as String?);
  }

  String _formatShortBadge(String type, String tabKey, Map<String, dynamic> song) {
    final explicit = song['shortBadge'] as String?;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final m = RegExp(r'\d+').firstMatch(type);
    final numStr = m != null ? ' ${m.group(0)}' : '';
    if (tabKey == 'op') return 'OP$numStr';
    if (tabKey == 'ed') return 'ED$numStr';
    return 'IN$numStr';
  }

  String? _formatDuration(dynamic songLength) {
    final sec = (songLength as num?)?.round();
    if (sec == null || sec <= 0) return null;
    final mins = sec ~/ 60;
    final rem = sec % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  (String, Map<String, dynamic>)? _findTrackById(String? trackId) {
    if (trackId == null) return null;
    for (final tab in _buildTabs()) {
      for (final song in tab.items) {
        if (_trackId(tab.keyName, song) == trackId) {
          return (tab.keyName, song);
        }
      }
    }
    return null;
  }

  Future<void> _togglePreview(String trackId, List<String> urls, ThemeAudioState audioState) async {
    HapticFeedback.lightImpact();
    if (audioState.trackId == trackId) {
      if (audioState.status == ThemeAudioStatus.playing) {
        await ThemeAudioService.instance.pause();
        return;
      }
      if (audioState.status == ThemeAudioStatus.paused) {
        await ThemeAudioService.instance.resume();
        return;
      }
      if (audioState.status == ThemeAudioStatus.loading) {
        await ThemeAudioService.instance.stop();
        return;
      }
    }
    await ThemeAudioService.instance.play(trackId, urls);
  }

  Future<void> _playVideoInApp(
    Map<String, dynamic> song,
    String badge,
    Color badgeColor,
  ) async {
    final videoUrls = _extractVideoUrls(song);
    if (videoUrls.isEmpty) return;
    await ThemeAudioService.instance.stop();
    if (!mounted) return;
    final name = song['name'] as String? ?? 'Unknown Title';
    InAppVideoDialog.show(
      context,
      url: videoUrls.first,
      fallbackUrl: videoUrls.length > 1 ? videoUrls[1] : null,
      isYoutube: false,
      accentColor: badgeColor,
      title: '$badge • $name',
    );
  }

  void _copySongInfo(String songName, String artist, String type) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: '$type: $songName by $artist'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied "$songName" to clipboard',
          style: TextStyle(color: context.appOnAccent, fontWeight: FontWeight.w600),
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: context.appAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSongs = widget.openings.length + widget.endings.length + widget.insertSongs.length;

    if (!widget.isLoading && totalSongs == 0) {
      return const SizedBox.shrink();
    }

    final tabs = _buildTabs();
    final safeIdx = _selectedTab.clamp(0, tabs.length - 1);
    final activeTab = tabs[safeIdx];
    final currentList = activeTab.items;

    return ValueListenableBuilder<ThemeAudioState>(
      valueListenable: ThemeAudioService.instance.state,
      builder: (context, audioState, _) {
        final activeTrack = _findTrackById(audioState.trackId);
        final showNowPlaying = activeTrack != null &&
            (audioState.status == ThemeAudioStatus.loading ||
                audioState.status == ThemeAudioStatus.playing ||
                audioState.status == ThemeAudioStatus.paused ||
                audioState.status == ThemeAudioStatus.error);

        return Container(
          decoration: BoxDecoration(
            color: context.appCard,
            borderRadius: AppSpacing.borderRadius16,
            border: Border.all(color: context.appBorder),
            boxShadow: [
              BoxShadow(
                color: context.isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, top: 14, bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE91E63), Color(0xFF9C27B0)],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.music_note_rounded, size: 16, color: Colors.white),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Theme Songs',
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: context.appTextPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.isLoading) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: context.isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$totalSongs track${totalSongs > 1 ? 's' : ''}',
                          style: TextStyle(
                            fontFamily: 'Overpass',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: context.appTextSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Dynamic Selector Tabs (Openings, Endings, + Inserts when available)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(
                  children: [
                    for (int i = 0; i < tabs.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedTab = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            decoration: BoxDecoration(
                              color: safeIdx == i
                                  ? tabs[i].color.withValues(alpha: 0.2)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: safeIdx == i
                                    ? tabs[i].color.withValues(alpha: 0.6)
                                    : context.appBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tabs[i].label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'Overpass',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: safeIdx == i
                                      ? tabs[i].color
                                      : context.appTextSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // In-app Audio Preview Bar
              if (showNowPlaying)
                _buildNowPlayingBar(
                  context,
                  activeTrack.$2,
                  audioState,
                  activeTab.color,
                ),

              const SizedBox(height: 6),

              // Content
              if (widget.isLoading)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: context.appAccent),
                    ),
                  ),
                )
              else if (currentList.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Center(
                    child: Text(
                      activeTab.emptyMessage,
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 12.5,
                        color: context.appTextMuted,
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 12, right: 12, top: 4, bottom: 12),
                  itemCount: currentList.length,
                  separatorBuilder: (context, index) => Divider(
                    color: context.appBorder,
                    height: 12,
                  ),
                  itemBuilder: (context, index) {
                    final song = currentList[index];
                    final type = song['type'] as String? ?? activeTab.keyName.toUpperCase();
                    final badge = _formatShortBadge(type, activeTab.keyName, song);
                    final name = song['name'] as String? ?? 'Unknown Title';
                    final artist = song['artist'] as String? ?? 'Unknown Artist';
                    final durationLabel = _formatDuration(song['songLength']);
                    final trackId = _trackId(activeTab.keyName, song);
                    final audioUrls = _extractAudioUrls(song);
                    final videoUrls = _extractVideoUrls(song);
                    final isThisTrack = audioState.trackId == trackId;
                    final isLoadingTrack =
                        isThisTrack && audioState.status == ThemeAudioStatus.loading;
                    final isPlayingTrack =
                        isThisTrack && audioState.status == ThemeAudioStatus.playing;
                    final badgeColor = activeTab.color;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          // Short Type Badge (OP 1, ED 2, IN)
                          Container(
                            constraints: const BoxConstraints(minWidth: 42),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontFamily: 'Overpass',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Title, Artist & Duration
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isPlayingTrack ? badgeColor : context.appTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  durationLabel != null ? '$artist • $durationLabel' : artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Overpass',
                                    fontSize: 11.5,
                                    color: context.appTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // In-App Audio Preview Button
                          if (audioUrls.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: IconButton(
                                icon: isLoadingTrack
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: badgeColor,
                                        ),
                                      )
                                    : Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isPlayingTrack
                                              ? badgeColor
                                              : badgeColor.withValues(alpha: 0.18),
                                          border: Border.all(
                                            color: badgeColor.withValues(alpha: 0.5),
                                          ),
                                        ),
                                        child: Icon(
                                          isPlayingTrack
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 16,
                                          color: isPlayingTrack ? const Color(0xFF160824) : badgeColor,
                                        ),
                                      ),
                                tooltip: isPlayingTrack ? 'Pause preview' : 'Play preview in app',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _togglePreview(trackId, audioUrls, audioState),
                              ),
                            ),

                          // In-App Video Player Button (AniSongDB WebM)
                          if (videoUrls.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.smart_display_rounded,
                                size: 21,
                                color: badgeColor,
                              ),
                              tooltip: 'Watch video in app',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _playVideoInApp(song, badge, badgeColor),
                            ),

                          // External Redirects & Track Options
                          SizedBox(
                            width: 32,
                            height: 32,
                            child: PopupMenuButton<String>(
                              icon: Icon(
                                Icons.more_vert_rounded,
                                size: 19,
                                color: context.appTextSecondary,
                              ),
                              tooltip: 'Open link & options',
                              padding: EdgeInsets.zero,
                              color: context.appSurface,
                              onSelected: (value) {
                                if (value == 'open_audio' && audioUrls.isNotEmpty) {
                                  launchExternalVideoOrWebUrl(audioUrls.first);
                                } else if (value == 'open_video' && videoUrls.isNotEmpty) {
                                  launchExternalVideoOrWebUrl(videoUrls.first);
                                } else if (value == 'copy') {
                                  _copySongInfo(name, artist, type);
                                }
                              },
                              itemBuilder: (_) => [
                                if (audioUrls.isNotEmpty)
                                  const PopupMenuItem<String>(
                                    value: 'open_audio',
                                    child: Row(
                                      children: [
                                        Icon(Icons.audiotrack_rounded, size: 17),
                                        SizedBox(width: 8),
                                        Text('Open Audio Link', style: TextStyle(fontSize: 12.5)),
                                      ],
                                    ),
                                  ),
                                if (videoUrls.isNotEmpty)
                                  const PopupMenuItem<String>(
                                    value: 'open_video',
                                    child: Row(
                                      children: [
                                        Icon(Icons.videocam_rounded, size: 17),
                                        SizedBox(width: 8),
                                        Text('Open Video Link', style: TextStyle(fontSize: 12.5)),
                                      ],
                                    ),
                                  ),
                                const PopupMenuItem<String>(
                                  value: 'copy',
                                  child: Row(
                                    children: [
                                      Icon(Icons.copy_rounded, size: 16),
                                      SizedBox(width: 8),
                                      Text('Copy Track Info', style: TextStyle(fontSize: 12.5)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNowPlayingBar(
    BuildContext context,
    Map<String, dynamic> song,
    ThemeAudioState audioState,
    Color tabColor,
  ) {
    final name = song['name'] as String? ?? 'Unknown Title';
    final artist = song['artist'] as String? ?? 'Unknown Artist';
    final audioUrls = _extractAudioUrls(song);
    final isLoading = audioState.status == ThemeAudioStatus.loading;
    final isPlaying = audioState.status == ThemeAudioStatus.playing;
    final isError = audioState.status == ThemeAudioStatus.error;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: tabColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tabColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.graphic_eq_rounded,
              size: 17,
              color: isError ? Colors.amberAccent : tabColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isError
                        ? 'Preview stream unavailable'
                        : (isLoading ? 'Buffering preview...' : name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextPrimary,
                    ),
                  ),
                  Text(
                    isError ? 'Tap link icon to open audio externally' : artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Overpass',
                      fontSize: 10.5,
                      color: context.appTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (audioUrls.isNotEmpty)
              IconButton(
                icon: Icon(Icons.open_in_new_rounded, size: 17, color: context.appTextSecondary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                tooltip: 'Open audio link',
                onPressed: () => launchExternalVideoOrWebUrl(audioUrls.first),
              ),
            if (!isError && !isLoading)
              IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 20,
                  color: tabColor,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                tooltip: isPlaying ? 'Pause' : 'Resume',
                onPressed: () {
                  if (isPlaying) {
                    ThemeAudioService.instance.pause();
                  } else {
                    ThemeAudioService.instance.resume();
                  }
                },
              ),
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: context.appTextSecondary),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              tooltip: 'Stop preview',
              onPressed: () => ThemeAudioService.instance.stop(),
            ),
          ],
        ),
      ),
    );
  }
}
