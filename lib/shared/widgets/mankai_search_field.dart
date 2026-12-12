import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/yuyuyu_assets.dart';

/// Canonical recessed search input used across Search, Media Lists,
/// MAL Catalog, MAL Sync Center, Anime Songs, and filter sheets.
class MankaiSearchField extends StatelessWidget {
  final Key? fieldKey;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool? hasText;
  final bool autofocus;
  final bool compact;
  final IconData prefixIcon;
  final Color? accentColor;
  final TextInputAction textInputAction;

  const MankaiSearchField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.hasText,
    this.autofocus = false,
    this.compact = false,
    this.prefixIcon = Icons.search_rounded,
    this.accentColor,
    this.textInputAction = TextInputAction.search,
  });

  @override
  Widget build(BuildContext context) {
    final showClear = hasText ?? controller.text.isNotEmpty;
    final prefixColor = accentColor ?? context.appAccent;

    return Container(
      height: compact ? 38 : 42,
      decoration: BoxDecoration(
        color: context.appInputSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: context.isYuYuYu
              ? YuYuYuAssets.shinjuGold.withValues(alpha: 0.30)
              : context.appBorder,
        ),
      ),
      child: TextField(
        key: fieldKey,
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: compact ? 12.5 : 13,
          color: context.appTextPrimary,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: 'Overpass',
            fontSize: compact ? 12 : 13,
            color: context.appTextMuted,
          ),
          prefixIcon: Icon(
            prefixIcon,
            size: compact ? 16 : 18,
            color: prefixColor,
          ),
          suffixIcon: showClear
              ? IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: compact ? 15 : 16,
                    color: context.appTextSecondary,
                  ),
                  onPressed: () {
                    if (onClear != null) {
                      onClear!();
                    } else {
                      controller.clear();
                      onChanged?.call('');
                    }
                  },
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.symmetric(vertical: compact ? 9 : 10),
        ),
      ),
    );
  }
}
