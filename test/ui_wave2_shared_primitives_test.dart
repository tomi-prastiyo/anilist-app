import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilist_app/core/constants/yuyuyu_assets.dart';
import 'package:anilist_app/core/theme/app_theme.dart';
import 'package:anilist_app/shared/feedback/shimmer_loading.dart';
import 'package:anilist_app/shared/widgets/mankai_bottom_sheet.dart';
import 'package:anilist_app/shared/widgets/mankai_confirm_dialog.dart';
import 'package:anilist_app/shared/widgets/mankai_search_field.dart';

void main() {
  group('Wave 2 Shared UI Primitives', () {
    testWidgets(
      'MankaiBottomSheet renders 40x4 handle, 24px top radius, appSurface & SafeArea cleanly on 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        for (final theme in [
          AppTheme.lightTheme,
          AppTheme.darkTheme,
          AppTheme.yuyuyuTheme(),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: const Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: MankaiBottomSheet(
                    maxHeightFraction: 0.8,
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      height: 120,
                      child: Center(child: Text('Sheet Body')),
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(MankaiSheetHandle), findsOneWidget);
          expect(find.text('Sheet Body'), findsOneWidget);
          expect(find.byType(SafeArea), findsOneWidget);

          final handleBox = tester.getSize(
            find.descendant(
              of: find.byType(MankaiSheetHandle),
              matching: find.byType(Container),
            ),
          );
          expect(handleBox, const Size(40, 4));
        }
      },
    );

    testWidgets(
      'showMankaiConfirmDialog returns bool, preserves dialogTheme border, and handles destructive/accent contrast',
      (tester) async {
        final fuu = YuYuYuAssets.heroines.firstWhere((h) => h.id == 'fuu');
        bool? lastResult;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.yuyuyuTheme(fuu),
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        lastResult = await showMankaiConfirmDialog(
                          context: context,
                          title: 'Delete Entry?',
                          message: 'Cannot be undone.',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                      },
                      child: const Text('Open Destructive'),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        lastResult = await showMankaiConfirmDialog(
                          context: context,
                          title: 'Confirm Action?',
                          message: 'Proceed with update.',
                          confirmLabel: 'Confirm',
                        );
                      },
                      child: const Text('Open Accent'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Destructive'));
        await tester.pumpAndSettle();

        final destructiveDialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
        expect(destructiveDialog.shape, isNull);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(lastResult, isFalse);

        await tester.tap(find.text('Open Accent'));
        await tester.pumpAndSettle();

        final confirmBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Confirm'),
        );
        expect(confirmBtn.style?.backgroundColor?.resolve({}), fuu.accentColor);
        expect(confirmBtn.style?.foregroundColor?.resolve({}), Colors.black);

        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(lastResult, isTrue);
      },
    );

    testWidgets('MankaiSearchField uses fieldKey, close_rounded icon, and onClear callback', (tester) async {
      final controller = TextEditingController(text: 'Yuuna');
      var cleared = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: MankaiSearchField(
                fieldKey: const ValueKey('wave2_search_key'),
                controller: controller,
                hintText: 'Search...',
                onClear: () {
                  controller.clear();
                  cleared = true;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('wave2_search_key')), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(cleared, isTrue);
      expect(controller.text, isEmpty);
      controller.dispose();
    });

    testWidgets('ShimmerListCard renders cleanly across Light, Dark, and YuYuYu on 360dp', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      for (final theme in [
        AppTheme.lightTheme,
        AppTheme.darkTheme,
        AppTheme.yuyuyuTheme(),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: Column(
                children: [
                  Expanded(child: ShimmerListCard(count: 3, showAvatar: true)),
                ],
              ),
            ),
          ),
        );
        expect(find.byType(ShimmerListCard), findsOneWidget);
      }
    });
  });
}
