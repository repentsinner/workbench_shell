import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/workbench_hover.dart';
import 'package:workbench_shell/src/workbench_surface_treatment.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

void main() {
  group('WorkbenchStatusBar', () {
    testWidgets('draws no top border under the Modern UI treatment', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithTheme(const WorkbenchStatusBar()));

      // `floatingPanels.css` hides the classic `status-border-top` rule under
      // the floating-panels treatment, so the bar meets the band above it
      // without a hairline (§spec:modern-ui-surfaces).
      final decoration =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.byType(Row),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.border, isNull);
      expect(decoration.color, isNotNull);
    });

    testWidgets('draws the top border again with the treatment off', (
      tester,
    ) async {
      // Base VS Code rules the bar off from the band above it with
      // `statusBar.border`; the treatment hides that rule, not the token
      // (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: [testWorkbenchTheme]),
          home: const Scaffold(
            body: WorkbenchSurfaceTreatment(
              modernUI: false,
              child: WorkbenchStatusBar(),
            ),
          ),
        ),
      );

      final decoration =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.byType(Row),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(
        (decoration.border! as Border).top.color,
        testWorkbenchTheme.statusBarBorder,
      );
    });

    testWidgets('carries the treatment skirt below its content', (
      tester,
    ) async {
      // `statusbarPart.ts` reports HEIGHT + floatingBottomPadding as the height
      // the workbench reserves, so the bar clears the window edge the way the
      // cards clear it (§spec:modern-ui-surfaces).
      await tester.pumpWidget(wrapWithTheme(const WorkbenchStatusBar()));
      expect(
        tester.getSize(find.byType(WorkbenchStatusBar)).height,
        WorkbenchLayoutConstants.statusBarHeight +
            WorkbenchLayoutConstants.statusBarFloatingSkirt,
      );
    });

    testWidgets('narrows the skirt at compact density', (tester) async {
      // statusbarPart.ts COMPACT_DENSITY_FLOATING_BOTTOM_PADDING = 4, so the
      // compact bar reserves 22 + 4 = 26.
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(),
          density: WorkbenchLayoutDensity.compact,
        ),
      );
      expect(
        tester.getSize(find.byType(WorkbenchStatusBar)).height,
        WorkbenchLayoutConstants.statusBarHeight +
            WorkbenchLayoutConstants.compactStatusBarFloatingSkirt,
      );
    });

    testWidgets('drops the skirt with the treatment off', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const WorkbenchStatusBar(), modernUI: false),
      );
      expect(
        tester.getSize(find.byType(WorkbenchStatusBar)).height,
        WorkbenchLayoutConstants.statusBarHeight,
      );
    });

    testWidgets('renders leading and trailing items with spacer between', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(
            leading: [WorkbenchStatusBarItem(label: 'Left')],
            trailing: [WorkbenchStatusBarItem(label: 'Right')],
          ),
        ),
      );

      expect(find.text('Left'), findsOneWidget);
      expect(find.text('Right'), findsOneWidget);
      expect(find.byType(Spacer), findsOneWidget);
    });

    testWidgets('uses shell-defined height from layout constants', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(const WorkbenchStatusBar(), modernUI: false),
      );
      final size = tester.getSize(find.byType(WorkbenchStatusBar));
      expect(size.height, WorkbenchLayoutConstants.statusBarHeight);
    });

    testWidgets('insets its item row per density', (tester) async {
      // `floatingPanels.css` pads the part `size120` horizontally, `size80`
      // at compact, and `size20` above and below in both densities
      // (§spec:modern-ui-surfaces).
      for (final (density, horizontal) in [
        (
          WorkbenchLayoutDensity.standard,
          WorkbenchLayoutConstants.spacingSize120,
        ),
        (
          WorkbenchLayoutDensity.compact,
          WorkbenchLayoutConstants.spacingSize80,
        ),
      ]) {
        await tester.pumpWidget(
          wrapWithTheme(
            const WorkbenchStatusBar(
              leading: [WorkbenchStatusBarItem(label: 'Left')],
            ),
            density: density,
          ),
        );
        expect(
          _barContainer(tester).padding,
          EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: WorkbenchLayoutConstants.spacingSize20,
          ),
          reason: '$density inset',
        );
      }
    });

    testWidgets('the edge items own the edge inset', (tester) async {
      // `floatingPanels.css` zeroes the first and last items' own padding and
      // pads their labels `0 size60`, or `size40` at compact. The pill starts
      // at the part inset and the content one label pad further in.
      for (final (density, inset, labelPad) in [
        (
          WorkbenchLayoutDensity.standard,
          WorkbenchLayoutConstants.spacingSize120,
          WorkbenchLayoutConstants.spacingSize60,
        ),
        (
          WorkbenchLayoutDensity.compact,
          WorkbenchLayoutConstants.spacingSize80,
          WorkbenchLayoutConstants.spacingSize40,
        ),
      ]) {
        await tester.pumpWidget(
          wrapWithTheme(
            WorkbenchStatusBar(
              leading: [
                WorkbenchStatusBarAction(label: 'First', onTap: () {}),
                WorkbenchStatusBarAction(label: 'Second', onTap: () {}),
              ],
              trailing: [WorkbenchStatusBarAction(label: 'Last', onTap: () {})],
            ),
            density: density,
          ),
        );
        final bar = tester.getRect(find.byType(WorkbenchStatusBar));
        Rect pill(String label) => tester.getRect(
          find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
        );
        Rect content(String label) => tester.getRect(find.text(label));

        expect(pill('First').left - bar.left, inset, reason: '$density');
        expect(
          content('First').left - bar.left,
          inset + labelPad,
          reason: '$density',
        );
        expect(bar.right - pill('Last').right, inset, reason: '$density');
        expect(
          bar.right - content('Last').right,
          inset + labelPad,
          reason: '$density',
        );
        // An interior item keeps the shell's own item padding.
        expect(
          content('Second').left - pill('Second').left,
          WorkbenchLayoutConstants.spacingSize80,
          reason: '$density',
        );
      }
    });

    testWidgets('the edge items keep the item padding off the treatment', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(
            leading: [WorkbenchStatusBarItem(label: 'First')],
          ),
          modernUI: false,
        ),
      );
      expect(
        tester.getRect(find.text('First')).left -
            tester.getRect(find.byType(WorkbenchStatusBar)).left,
        WorkbenchLayoutConstants.spacingSize80,
      );
    });

    testWidgets('drops the part inset with the treatment off', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(
            leading: [WorkbenchStatusBarItem(label: 'Left')],
          ),
          modernUI: false,
        ),
      );
      expect(_barContainer(tester).padding, EdgeInsets.zero);
    });

    testWidgets('the inset content box still holds an icon and its label', (
      tester,
    ) async {
      // The vertical insets come out of the bar's height plus its skirt, which
      // leaves a 24px content box. Neither the 17px status icon nor the 12px
      // label may outgrow it (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(
            leading: [
              WorkbenchStatusBarItem(
                icon: Symbols.wifi_rounded,
                label: 'Ln 1, Col 1',
              ),
            ],
          ),
        ),
      );
      const content =
          WorkbenchLayoutConstants.statusBarHeight +
          WorkbenchLayoutConstants.statusBarFloatingSkirt -
          2 * WorkbenchLayoutConstants.spacingSize20;
      expect(
        tester.getSize(find.byIcon(Symbols.wifi_rounded)).height,
        lessThanOrEqualTo(content),
      );
      expect(
        tester.getSize(find.text('Ln 1, Col 1')).height,
        lessThanOrEqualTo(content),
      );
    });
  });

  group('WorkbenchStatusBarItem', () {
    testWidgets('renders label only when icon is null', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const WorkbenchStatusBarItem(label: 'Idle')),
      );
      expect(find.text('Idle'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('renders icon and label when both provided', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBarItem(
            icon: Symbols.wifi_rounded,
            label: 'Connected',
          ),
        ),
      );
      expect(find.text('Connected'), findsOneWidget);
      expect(find.byIcon(Symbols.wifi_rounded), findsOneWidget);
    });
  });

  group('WorkbenchStatusBarAction', () {
    testWidgets('invokes onTap when tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarAction(
            label: 'Tasks',
            icon: Symbols.task_rounded,
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('wraps in tooltip when tooltip provided', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarAction(
            label: 'Tasks',
            tooltip: 'Open user tasks',
            onTap: () {},
          ),
        ),
      );
      expect(find.byType(WorkbenchHover), findsOneWidget);
    });

    testWidgets('rounds its ink response at the controls tier', (tester) async {
      // `statusBar.css` rounds `.statusbar-item` at `cornerRadius.small`, so a
      // tapped or hovered item reads as a pill (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarAction(label: 'Tasks', onTap: () {}),
        ),
      );
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
        WorkbenchLayoutConstants.controlsRadius,
      );
    });

    testWidgets('leaves the ink response square with the treatment off', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarAction(label: 'Tasks', onTap: () {}),
          modernUI: false,
        ),
      );
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
        isNull,
      );
    });
  });

  // §spec:hover-canon: a status bar item hovers to
  // `statusBarItem.hoverBackground`. `wrapWithTheme` never calls
  // `applyWorkbenchChrome`, so these pin the fill to the shell's own token
  // rather than to the host's `ThemeData.hoverColor`.
  group('status bar item hover', () {
    testWidgets('an action hovers to statusBarItem.hoverBackground', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(WorkbenchStatusBarAction(label: 'Tasks', onTap: () {})),
      );
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).hoverColor,
        testWorkbenchTheme.statusBarItemHoverBackground,
      );
    });

    testWidgets('the problems item hovers to statusBarItem.hoverBackground', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarProblemsItem(
            errorCount: 0,
            warningCount: 0,
            infoCount: 0,
            onTap: () {},
          ),
        ),
      );
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).hoverColor,
        testWorkbenchTheme.statusBarItemHoverBackground,
      );
    });

    testWidgets('a hovered action paints the token as its fill', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(WorkbenchStatusBarAction(label: 'Tasks', onTap: () {})),
      );
      await hover(tester, find.text('Tasks'));
      await tester.pumpAndSettle();

      expect(
        Material.of(tester.element(find.byType(InkWell))),
        paints..rrect(color: testWorkbenchTheme.statusBarItemHoverBackground),
      );
    });
  });
}

/// The bar's own chrome container — the `Container` carrying its fill, its
/// base-treatment top border and the treatment's part inset.
Container _barContainer(WidgetTester tester) => tester.widget<Container>(
  find.ancestor(of: find.byType(Row), matching: find.byType(Container)).first,
);
