import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';

/// Standard 40×4 rounded drag handle rendered at the top of modal bottom sheets.
class MankaiSheetHandle extends StatelessWidget {
  final Color? color;

  const MankaiSheetHandle({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: color ?? context.appBorder,
          borderRadius: AppSpacing.borderRadiusFull,
        ),
      ),
    );
  }
}

/// Canonical container shell for Mankai modal bottom sheets:
/// 24px top radius, 40×4 drag handle, [context.appSurface] fill,
/// [SafeArea] protection against gesture bars, and optional keyboard inset padding.
class MankaiBottomSheet extends StatelessWidget {
  final Widget child;
  final double? maxHeightFraction;
  final double? heightFraction;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? topBorderColor;
  final Color? handleColor;
  final bool showDragHandle;
  final double handleTopSpacing;
  final double handleBottomSpacing;
  final bool includeKeyboardInset;
  final bool safeAreaBottom;

  const MankaiBottomSheet({
    super.key,
    required this.child,
    this.maxHeightFraction,
    this.heightFraction,
    this.padding = EdgeInsets.zero,
    this.backgroundColor,
    this.topBorderColor,
    this.handleColor,
    this.showDragHandle = true,
    this.handleTopSpacing = 12,
    this.handleBottomSpacing = 12,
    this.includeKeyboardInset = true,
    this.safeAreaBottom = true,
  });

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final bottomInset =
        includeKeyboardInset ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

    final constraints = (heightFraction == null && maxHeightFraction != null)
        ? BoxConstraints(maxHeight: screenH * maxHeightFraction!)
        : null;

    final innerContent = SafeArea(
      top: false,
      bottom: safeAreaBottom,
      child: Padding(
        padding: padding,
        child: showDragHandle
            ? Column(
                mainAxisSize:
                    heightFraction != null ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  SizedBox(height: handleTopSpacing),
                  MankaiSheetHandle(color: handleColor),
                  SizedBox(height: handleBottomSpacing),
                  if (heightFraction != null)
                    Expanded(child: child)
                  else
                    Flexible(child: child),
                ],
              )
            : child,
      ),
    );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: heightFraction != null ? screenH * heightFraction! : null,
        constraints: constraints,
        decoration: BoxDecoration(
          color: backgroundColor ?? context.appSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.r24),
          ),
          border: topBorderColor != null
              ? Border(top: BorderSide(color: topBorderColor!))
              : null,
        ),
        child: innerContent,
      ),
    );
  }
}
