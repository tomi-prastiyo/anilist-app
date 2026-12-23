import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/mankai_bottom_sheet.dart';
import '../../data/anime_songs_repository.dart';

/// Shows the AniSongDB filter & sort modal bottom sheet and invokes [onApply]
/// when the user confirms their selections.
Future<void> showAnimeSongsFilterSheet({
  required BuildContext context,
  required String? initialSeason,
  required int? initialYear,
  required AnimeSongSort initialSort,
  required AniSongDbFilter initialFilter,
  required void Function({
    required String? season,
    required int? year,
    required AnimeSongSort sort,
    AniSongDbFilter? anisongFilter,
  }) onApply,
}) async {
  String? tempSeason = initialSeason;
  int? tempYear = initialYear;
  AnimeSongSort tempSort = initialSort;
  AniSongDbFilter tempFilter = initialFilter;
  final currentYear = DateTime.now().year + 1;
  final yearsList = [for (int y = currentYear; y >= 1940; y--) y];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          Widget buildSectionLabel(String title, [String? trailing]) {
            return Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Row(
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: context.appTextSecondary,
                    ),
                  ),
                  if (trailing != null) ...[
                    const Spacer(),
                    Text(
                      trailing,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.appAccent,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }

          Widget buildChoice({
            required String label,
            required bool selected,
            required VoidCallback onTap,
          }) {
            return ChoiceChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? context.appAccent : context.appTextSecondary,
                ),
              ),
              selected: selected,
              selectedColor: context.appAccent.withValues(alpha: 0.16),
              backgroundColor: context.appCard,
              side: BorderSide(
                color: selected ? context.appAccent : context.appBorder,
              ),
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onTap(),
            );
          }

          void toggleBroadcast(String key) {
            setSheetState(() {
              var nextNormal = tempFilter.includeNormal;
              var nextRebroad = tempFilter.includeRebroadcast;
              var nextDub = tempFilter.includeDub;
              if (key == 'normal') nextNormal = !nextNormal;
              if (key == 'rebroadcast') nextRebroad = !nextRebroad;
              if (key == 'dub') nextDub = !nextDub;
              if (!nextNormal && !nextRebroad && !nextDub) return;
              tempFilter = tempFilter.copyWith(
                includeNormal: nextNormal,
                includeRebroadcast: nextRebroad,
                includeDub: nextDub,
              );
            });
          }

          void toggleSetValue(
            Set<String> current,
            String value,
            void Function(Set<String> updated) apply,
          ) {
            setSheetState(() {
              final next = Set<String>.from(current);
              if (!next.add(value)) next.remove(value);
              apply(next);
            });
          }

          final diffRange = RangeValues(
            (tempFilter.minDifficulty ?? 0).toDouble(),
            (tempFilter.maxDifficulty ?? 100).toDouble(),
          );
          final lenRange = RangeValues(
            (tempFilter.minLengthSec ?? 0).toDouble(),
            (tempFilter.maxLengthSec ?? 300).toDouble(),
          );

          return MankaiBottomSheet(
            maxHeightFraction: 0.86,
            includeKeyboardInset: false,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 19, color: context.appAccent),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Filter & Sort Songs',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setSheetState(() {
                          tempSeason = null;
                          tempYear = null;
                          tempSort = AnimeSongSort.defaultOrder;
                          tempFilter = const AniSongDbFilter();
                        });
                      },
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          color: AppColors.statusDropped,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildSectionLabel('Sort By'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            buildChoice(
                              label: 'Default',
                              selected: tempSort == AnimeSongSort.defaultOrder,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.defaultOrder,
                              ),
                            ),
                            buildChoice(
                              label: 'Season & Year (Newest)',
                              selected: tempSort == AnimeSongSort.seasonYearDesc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.seasonYearDesc,
                              ),
                            ),
                            buildChoice(
                              label: 'Season & Year (Oldest)',
                              selected: tempSort == AnimeSongSort.seasonYearAsc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.seasonYearAsc,
                              ),
                            ),
                            buildChoice(
                              label: 'Anime Title (A-Z)',
                              selected: tempSort == AnimeSongSort.animeTitleAsc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.animeTitleAsc,
                              ),
                            ),
                            buildChoice(
                              label: 'Song Title (A-Z)',
                              selected: tempSort == AnimeSongSort.songTitleAsc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.songTitleAsc,
                              ),
                            ),
                            buildChoice(
                              label: 'Difficulty (Easiest)',
                              selected: tempSort == AnimeSongSort.difficultyDesc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.difficultyDesc,
                              ),
                            ),
                            buildChoice(
                              label: 'Difficulty (Hardest)',
                              selected: tempSort == AnimeSongSort.difficultyAsc,
                              onTap: () => setSheetState(
                                () => tempSort = AnimeSongSort.difficultyAsc,
                              ),
                            ),
                          ],
                        ),

                        buildSectionLabel('Season'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            buildChoice(
                              label: 'All',
                              selected: tempSeason == null,
                              onTap: () =>
                                  setSheetState(() => tempSeason = null),
                            ),
                            for (final entry in const [
                              ('WINTER', 'Winter'),
                              ('SPRING', 'Spring'),
                              ('SUMMER', 'Summer'),
                              ('FALL', 'Fall'),
                            ])
                              buildChoice(
                                label: entry.$2,
                                selected: tempSeason == entry.$1,
                                onTap: () =>
                                    setSheetState(() => tempSeason = entry.$1),
                              ),
                          ],
                        ),

                        buildSectionLabel('Year'),
                        DropdownButtonFormField<int?>(
                          key: ValueKey<int?>(tempYear),
                          initialValue: tempYear,
                          isDense: true,
                          dropdownColor: context.appSurface,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All Years'),
                            ),
                            for (final y in yearsList)
                              DropdownMenuItem<int?>(
                                value: y,
                                child: Text('$y'),
                              ),
                          ],
                          onChanged: (val) =>
                              setSheetState(() => tempYear = val),
                        ),

                        buildSectionLabel('Search In'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            buildChoice(
                              label: 'Anime',
                              selected: tempFilter.searchAnime,
                              onTap: () {
                                if (tempFilter.searchAnime &&
                                    !tempFilter.searchSong &&
                                    !tempFilter.searchArtist &&
                                    !tempFilter.searchComposer) {
                                  return;
                                }
                                setSheetState(
                                  () => tempFilter = tempFilter.copyWith(
                                    searchAnime: !tempFilter.searchAnime,
                                  ),
                                );
                              },
                            ),
                            buildChoice(
                              label: 'Song',
                              selected: tempFilter.searchSong,
                              onTap: () {
                                if (!tempFilter.searchAnime &&
                                    tempFilter.searchSong &&
                                    !tempFilter.searchArtist &&
                                    !tempFilter.searchComposer) {
                                  return;
                                }
                                setSheetState(
                                  () => tempFilter = tempFilter.copyWith(
                                    searchSong: !tempFilter.searchSong,
                                  ),
                                );
                              },
                            ),
                            buildChoice(
                              label: 'Artist',
                              selected: tempFilter.searchArtist,
                              onTap: () {
                                if (!tempFilter.searchAnime &&
                                    !tempFilter.searchSong &&
                                    tempFilter.searchArtist &&
                                    !tempFilter.searchComposer) {
                                  return;
                                }
                                setSheetState(
                                  () => tempFilter = tempFilter.copyWith(
                                    searchArtist: !tempFilter.searchArtist,
                                  ),
                                );
                              },
                            ),
                            buildChoice(
                              label: 'Composer',
                              selected: tempFilter.searchComposer,
                              onTap: () {
                                if (!tempFilter.searchAnime &&
                                    !tempFilter.searchSong &&
                                    !tempFilter.searchArtist &&
                                    tempFilter.searchComposer) {
                                  return;
                                }
                                setSheetState(
                                  () => tempFilter = tempFilter.copyWith(
                                    searchComposer: !tempFilter.searchComposer,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            buildChoice(
                              label: 'Partial Match',
                              selected: tempFilter.partialMatch,
                              onTap: () => setSheetState(
                                () => tempFilter = tempFilter.copyWith(
                                  partialMatch: !tempFilter.partialMatch,
                                ),
                              ),
                            ),
                            buildChoice(
                              label: 'Match Case',
                              selected: tempFilter.matchCase,
                              onTap: () => setSheetState(
                                () => tempFilter = tempFilter.copyWith(
                                  matchCase: !tempFilter.matchCase,
                                ),
                              ),
                            ),
                            buildChoice(
                              label: 'Ignore Duplicates',
                              selected: tempFilter.ignoreDuplicate,
                              onTap: () => setSheetState(
                                () => tempFilter = tempFilter.copyWith(
                                  ignoreDuplicate: !tempFilter.ignoreDuplicate,
                                ),
                              ),
                            ),
                          ],
                        ),

                        buildSectionLabel('Broadcast'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            buildChoice(
                              label: 'Normal',
                              selected: tempFilter.includeNormal,
                              onTap: () => toggleBroadcast('normal'),
                            ),
                            buildChoice(
                              label: 'Rebroadcast',
                              selected: tempFilter.includeRebroadcast,
                              onTap: () => toggleBroadcast('rebroadcast'),
                            ),
                            buildChoice(
                              label: 'Dub',
                              selected: tempFilter.includeDub,
                              onTap: () => toggleBroadcast('dub'),
                            ),
                          ],
                        ),

                        buildSectionLabel('Song Category'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final entry in const [
                              ('standard', 'Standard'),
                              ('character', 'Character'),
                              ('chanting', 'Chanting'),
                              ('instrumental', 'Instrumental'),
                              ('other', 'Other'),
                            ])
                              buildChoice(
                                label: entry.$2,
                                selected: tempFilter.songCategories
                                    .contains(entry.$1),
                                onTap: () => toggleSetValue(
                                  tempFilter.songCategories,
                                  entry.$1,
                                  (next) => tempFilter = tempFilter.copyWith(
                                    songCategories: next,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        buildSectionLabel('Anime Type'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final entry in const [
                              ('tv', 'TV'),
                              ('movie', 'Movie'),
                              ('ova', 'OVA'),
                              ('ona', 'ONA'),
                              ('special', 'Special'),
                            ])
                              buildChoice(
                                label: entry.$2,
                                selected:
                                    tempFilter.animeTypes.contains(entry.$1),
                                onTap: () => toggleSetValue(
                                  tempFilter.animeTypes,
                                  entry.$1,
                                  (next) => tempFilter =
                                      tempFilter.copyWith(animeTypes: next),
                                ),
                              ),
                          ],
                        ),

                        buildSectionLabel(
                          'AMQ Difficulty (%)',
                          tempFilter.hasDifficultyFilter
                              ? '${diffRange.start.round()}% – ${diffRange.end.round()}%'
                              : 'Any',
                        ),
                        RangeSlider(
                          values: diffRange,
                          min: 0,
                          max: 100,
                          divisions: 20,
                          activeColor: context.appAccent,
                          labels: RangeLabels(
                            '${diffRange.start.round()}%',
                            '${diffRange.end.round()}%',
                          ),
                          onChanged: (values) {
                            final start = values.start.round();
                            final end = values.end.round();
                            setSheetState(() {
                              if (start == 0 && end == 100) {
                                tempFilter = tempFilter.copyWith(
                                  clearDifficulty: true,
                                );
                              } else {
                                tempFilter = tempFilter.copyWith(
                                  minDifficulty: start,
                                  maxDifficulty: end,
                                );
                              }
                            });
                          },
                        ),

                        buildSectionLabel(
                          'Song Length (sec)',
                          tempFilter.hasLengthFilter
                              ? '${lenRange.start.round()}s – ${lenRange.end.round()}s'
                              : 'Any',
                        ),
                        RangeSlider(
                          values: lenRange,
                          min: 0,
                          max: 300,
                          divisions: 30,
                          activeColor: context.appAccent,
                          labels: RangeLabels(
                            '${lenRange.start.round()}s',
                            '${lenRange.end.round()}s',
                          ),
                          onChanged: (values) {
                            final start = values.start.round();
                            final end = values.end.round();
                            setSheetState(() {
                              if (start == 0 && end == 300) {
                                tempFilter = tempFilter.copyWith(
                                  clearLength: true,
                                );
                              } else {
                                tempFilter = tempFilter.copyWith(
                                  minLengthSec: start,
                                  maxLengthSec: end,
                                );
                              }
                            });
                          },
                        ),

                        buildSectionLabel('Media Availability'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final entry in const [
                              ('any', 'Any'),
                              ('audio', 'Has Audio'),
                              ('video', 'Has Video'),
                            ])
                              buildChoice(
                                label: entry.$2,
                                selected: tempFilter.mediaFilter == entry.$1,
                                onTap: () => setSheetState(
                                  () => tempFilter = tempFilter.copyWith(
                                    mediaFilter: entry.$1,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      onApply(
                        season: tempSeason,
                        year: tempYear,
                        sort: tempSort,
                        anisongFilter: tempFilter,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.appAccent,
                      foregroundColor:
                          AppColors.foregroundOn(context.appAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Apply Filter & Sort',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
