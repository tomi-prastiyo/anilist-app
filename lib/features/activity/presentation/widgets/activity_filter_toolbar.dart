import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';

/// Shared compact filter (`All`, `List`, `Status`) and `+ Post` toolbar used by
/// both [HomeActivityFeed] and [ActivityScreen].
class ActivityFilterToolbar extends StatelessWidget {
  final String? selectedType; // null, 'MEDIA_LIST', 'TEXT'
  final Color accentColor;
  final bool canPost;
  final ValueChanged<String?> onSelectType;
  final VoidCallback? onPostTap;

  const ActivityFilterToolbar({
    super.key,
    required this.selectedType,
    required this.accentColor,
    required this.onSelectType,
    this.canPost = false,
    this.onPostTap,
  });

  static const _filters = [
    (label: 'All', value: null, icon: Icons.dynamic_feed_rounded),
    (label: 'List', value: 'MEDIA_LIST', icon: Icons.playlist_add_check_rounded),
    (label: 'Status', value: 'TEXT', icon: Icons.chat_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final fgOnAccent =
        accentColor.computeLuminance() > 0.55 ? Colors.black : Colors.white;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _filters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  _buildFilterChip(
                    context,
                    label: _filters[i].label,
                    icon: _filters[i].icon,
                    selected: selectedType == _filters[i].value,
                    fgOnAccent: fgOnAccent,
                    onTap: () {
                      if (selectedType != _filters[i].value) {
                        HapticFeedback.selectionClick();
                        onSelectType(_filters[i].value);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        if (canPost && onPostTap != null) ...[
          const SizedBox(width: 8),
          Material(
            color: accentColor,
            borderRadius: BorderRadius.circular(9),
            elevation: 0,
            child: InkWell(
              key: const ValueKey('activity_post_button'),
              borderRadius: BorderRadius.circular(9),
              onTap: () {
                HapticFeedback.lightImpact();
                onPostTap!();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14.5, color: fgOnAccent),
                    const SizedBox(width: 3),
                    Text(
                      'Post',
                      style: TextStyle(
                        fontFamily: 'Overpass',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: fgOnAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required Color fgOnAccent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.18)
              : context.appInputSurface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? accentColor : context.appBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13.5,
              color: selected ? accentColor : context.appTextSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Overpass',
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? accentColor : context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
