import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilist_app/core/constants/app_colors.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/shared/badges/format_chip.dart';
import 'package:anilist_app/shared/feedback/error_view.dart';

void main() {
  group('AppColors & AppTheme Wave 1 consistency', () {
    test('foregroundOn picks crisp contrast over bright and dark colors', () {
      expect(AppColors.foregroundOn(const Color(0xFFFBBF24)), Colors.black);
      expect(AppColors.foregroundOn(const Color(0xFFFACC15)), Colors.black);
      expect(AppColors.foregroundOn(AppColors.brandNavy), Colors.white);
      expect(AppColors.foregroundOn(YuYuYuAssets.twilightSurface), Colors.white);
    });

    testWidgets(
      'Light, Dark, and YuYuYu themes share consistent component radii and floating SnackBarTheme',
      (tester) async {
        final themes = [
          AppTheme.lightTheme,
          AppTheme.darkTheme,
          AppTheme.yuyuyuTheme(),
        ];

        for (final theme in themes) {
          expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);

          final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;
          expect(cardShape.borderRadius, BorderRadius.circular(10));

          final inputBorder = theme.inputDecorationTheme.border as OutlineInputBorder;
          expect(inputBorder.borderRadius, BorderRadius.circular(8));

          final chipShape = theme.chipTheme.shape as RoundedRectangleBorder;
          expect(chipShape.borderRadius, BorderRadius.circular(6));

          final sheetShape = theme.bottomSheetTheme.shape as RoundedRectangleBorder;
          expect(
            sheetShape.borderRadius,
            const BorderRadius.vertical(top: Radius.circular(24)),
          );
        }
      },
    );
  });

  group('Shared FormatChip & ErrorView theme adaptation', () {
    testWidgets('FormatChip adapts to theme unless overImage is true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                FormatChip(format: 'TV_SHORT'),
                FormatChip(format: 'MOVIE', overImage: true),
              ],
            ),
          ),
        ),
      );

      final containers = tester.widgetList<Container>(find.byType(Container)).toList();
      final standardBox = containers[0].decoration as BoxDecoration;
      final overlayBox = containers[1].decoration as BoxDecoration;

      expect(standardBox.color, isNot(AppColors.darkCard.withValues(alpha: 0.9)));
      expect(standardBox.color, AppColors.brandBlue.withValues(alpha: 0.14));
      expect(overlayBox.color, Colors.black.withValues(alpha: 0.78));
    });

    testWidgets('ErrorView adapts text and button contrast to YuYuYu Fuu theme', (tester) async {
      final fuu = YuYuYuAssets.heroines.firstWhere((h) => h.id == 'fuu');
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.yuyuyuTheme(fuu),
          home: Scaffold(
            body: ErrorView(
              message: 'Network error',
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      final msgText = tester.widget<Text>(find.text('Network error'));
      expect(msgText.style?.color, YuYuYuAssets.blossomTextSecondary);

      final buttonFinder = find.byWidgetPredicate((w) => w is ElevatedButton);
      final button = tester.widget<ElevatedButton>(buttonFinder);
      final bg = button.style?.backgroundColor?.resolve({});
      final fg = button.style?.foregroundColor?.resolve({});

      expect(bg, fuu.accentColor);
      expect(fg, Colors.black);

      await tester.tap(buttonFinder);
      expect(retried, isTrue);
    });
  });
}
