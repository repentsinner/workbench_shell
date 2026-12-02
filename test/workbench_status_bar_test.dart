import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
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
      for (final (density, inset, labelPad, itemPad) in [
        (
          WorkbenchLayoutDensity.standard,
          WorkbenchLayoutConstants.spacingSize120,
          WorkbenchLayoutConstants.spacingSize60,
          WorkbenchLayoutConstants.statusBarItemLabelPadding,
        ),
        (
          WorkbenchLayoutDensity.compact,
          WorkbenchLayoutConstants.spacingSize80,
          WorkbenchLayoutConstants.spacingSize40,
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
        // An interior item keeps the density's own label padding.
        expect(
          content('Second').left - pill('Second').left,
          itemPad,
          reason: '$density',
        );
      }
    });

    testWidgets('the edge items attach to the corner off the treatment', (
      tester,
    ) async {
      // `statusbarpart.css` pads the first and last items 2px on their outer
      // side, drops their label margin and pads the label 8px.
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBar(
            leading: [WorkbenchStatusBarAction(label: 'First', onTap: () {})],
            trailing: [WorkbenchStatusBarAction(label: 'Last', onTap: () {})],
          ),
          modernUI: false,
        ),
      );
      final bar = tester.getRect(find.byType(WorkbenchStatusBar));
      Rect pill(String label) => tester.getRect(
        find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
      );
      const outer = WorkbenchLayoutConstants.statusBarEdgeItemOuterPadding;
      const labelPad = WorkbenchLayoutConstants.statusBarEdgeLabelPadding;
      expect(pill('First').left - bar.left, outer);
      expect(
        tester.getRect(find.text('First')).left - bar.left,
        outer + labelPad,
      );
      expect(bar.right - pill('Last').right, outer);
      expect(
        bar.right - tester.getRect(find.text('Last')).right,
        outer + labelPad,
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
      // leaves a 24px content box. Neither the 16px status icon nor the 12px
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
      expect(find.byType(Tooltip), findsOneWidget);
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
      expect(_fill(tester, 'Tasks'), isNull);
      await hover(tester, find.text('Tasks'));
      await tester.pump();
      expect(
        _fill(tester, 'Tasks'),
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
            warningCount: 1,
            infoCount: 0,
            onTap: () {},
          ),
        ),
      );
      await hover(tester, find.text('1'));
      await tester.pump();
      expect(
        _fill(tester, '1'),
        testWorkbenchTheme.statusBarItemHoverBackground,
      );
    });

    testWidgets('Material paints no hover or press overlay of its own', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(WorkbenchStatusBarAction(label: 'Tasks', onTap: () {})),
      );
      final overlay = tester.widget<InkWell>(find.byType(InkWell)).overlayColor;
      for (final state in [WidgetState.hovered, WidgetState.pressed]) {
        expect(
          overlay?.resolve({state}),
          Colors.transparent,
          reason: '$state',
        );
      }
    });
  });

  // `statusbarpart.css` paints `statusBarItem.activeBackground` on
  // `a:active`, outranking the hover rule, and draws no ripple.
  group('status bar item press', () {
    testWidgets('a pressed action paints statusBarItem.activeBackground', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(WorkbenchStatusBarAction(label: 'Tasks', onTap: () {})),
      );
      final gesture = await hover(tester, find.text('Tasks'));
      await gesture.down(tester.getCenter(find.text('Tasks')));
      await tester.pump();
      expect(
        _fill(tester, 'Tasks'),
        testWorkbenchTheme.statusBarItemActiveBackground,
      );

      await gesture.up();
      await tester.pump();
      expect(
        _fill(tester, 'Tasks'),
        testWorkbenchTheme.statusBarItemHoverBackground,
      );
    });

    testWidgets('a pressed action draws no ripple', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(WorkbenchStatusBarAction(label: 'Tasks', onTap: () {})),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tasks')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<InkWell>(find.byType(InkWell)).splashFactory,
        NoSplash.splashFactory,
      );
      expect(
        Material.of(tester.element(find.byType(InkWell))),
        isNot(paints..circle()),
      );
      await gesture.up();
    });
  });

  group('status bar item geometry', () {
    // `statusbarpart.css` gives a label `margin: 0 3px; padding: 0 5px`;
    // `statusBar.css` takes them to `spacing.size20` and `spacing.size40` at
    // compact density.
    for (final (name, modernUI, density, margin, padding) in [
      (
        'standard',
        true,
        WorkbenchLayoutDensity.standard,
        WorkbenchLayoutConstants.statusBarItemMargin,
        WorkbenchLayoutConstants.statusBarItemLabelPadding,
      ),
      (
        'compact',
        true,
        WorkbenchLayoutDensity.compact,
        WorkbenchLayoutConstants.spacingSize20,
        WorkbenchLayoutConstants.spacingSize40,
      ),
      (
        'base treatment',
        false,
        WorkbenchLayoutDensity.compact,
        WorkbenchLayoutConstants.statusBarItemMargin,
        WorkbenchLayoutConstants.statusBarItemLabelPadding,
      ),
    ]) {
      testWidgets('an interior item takes the $name margin and padding', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrapWithTheme(
            WorkbenchStatusBar(
              leading: [
                WorkbenchStatusBarAction(label: 'First', onTap: () {}),
                WorkbenchStatusBarAction(label: 'Second', onTap: () {}),
                WorkbenchStatusBarAction(label: 'Third', onTap: () {}),
              ],
            ),
            modernUI: modernUI,
            density: density,
          ),
        );
        Rect pill(String label) => tester.getRect(
          find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
        );
        final second = pill('Second');
        final content = tester.getRect(find.text('Second'));
        // The hover fill is the label's own box: content plus its padding.
        expect(content.left - second.left, padding);
        expect(second.right - content.right, padding);
        // The edge item drops its inner margin; interior neighbours keep a
        // margin each, so their fills never touch.
        expect(second.left - pill('First').right, margin);
        expect(pill('Third').left - second.right, 2 * margin);
      });
    }

    testWidgets('icons render at the 16px codicon size', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBarItem(icon: Codicons.bell, label: 'Bell'),
        ),
      );
      expect(tester.getSize(find.byIcon(Codicons.bell)), const Size(16, 16));
    });
  });

  // `statusbarpart.css` sets `font-variant-numeric: tabular-nums` on every
  // item, so a changing count or cursor position does not jitter its width.
  group('status bar numerals', () {
    bool tabular(WidgetTester tester, String text) =>
        tester
            .widget<Text>(find.text(text))
            .style
            ?.fontFeatures
            ?.contains(const FontFeature.tabularFigures()) ??
        false;

    testWidgets('an item label uses tabular figures', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(const WorkbenchStatusBarItem(label: 'Ln 10, Col 4')),
      );
      expect(tabular(tester, 'Ln 10, Col 4'), isTrue);
    });

    testWidgets('a host text style keeps tabular figures', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarAction(
            label: '42',
            textStyle: const TextStyle(fontSize: 12),
            onTap: () {},
          ),
        ),
      );
      expect(tabular(tester, '42'), isTrue);
    });

    testWidgets('problems counts use tabular figures', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchStatusBarProblemsItem(
            errorCount: 3,
            warningCount: 7,
            infoCount: 0,
            onTap: () {},
          ),
        ),
      );
      expect(tabular(tester, '3'), isTrue);
      expect(tabular(tester, '7'), isTrue);
    });
  });
}

/// The fill a tappable status bar item paints behind [label], or null when
/// it paints none.
Color? _fill(WidgetTester tester, String label) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find
              .ancestor(of: find.text(label), matching: find.byType(InkWell))
              .first,
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color;
}

/// The bar's own chrome container — the `Container` carrying its fill, its
/// base-treatment top border and the treatment's part inset.
Container _barContainer(WidgetTester tester) => tester.widget<Container>(
  find.ancestor(of: find.byType(Row), matching: find.byType(Container)).first,
);
