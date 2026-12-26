import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/connected_tab_indicator.dart';
import 'package:workbench_shell/src/workbench_surface_treatment.dart';
import 'package:workbench_shell/src/workbench_tabbed_panel.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

void main() {
  group('WorkbenchTabbedPanel', () {
    List<WorkbenchPanelTab> tabs() => [
      WorkbenchPanelTab(
        id: 'a',
        label: 'Output',
        contentBuilder: (_) => const Text('content-a'),
      ),
      WorkbenchPanelTab(
        id: 'b',
        label: 'Debug Console',
        contentBuilder: (_) => const Text('content-b'),
      ),
    ];

    testWidgets('renders tab strip and first tab content by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      // The treatment renders the host's own casing
      // (§spec:chrome-typography-canon).
      expect(find.text('Output'), findsOneWidget);
      expect(find.text('Debug Console'), findsOneWidget);
      expect(find.text('OUTPUT'), findsNothing);
      expect(find.text('DEBUG CONSOLE'), findsNothing);
      expect(find.text('content-a'), findsOneWidget);
    });

    testWidgets('insets the tab strip at the composite-title tier', (
      tester,
    ) async {
      // `padding.css`: `.part.basepanel .composite.title` takes size40 on its
      // trailing edge. `connectedPaneTabs.css` zeroes the leading one, so the
      // first tab meets the card (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      final strip = tester.getRect(find.byType(TabBar));
      final part = tester.getRect(find.byType(WorkbenchTabbedPanel));
      expect(strip.left - part.left, closeTo(0, 0.001));
      final close = tester.getRect(find.byType(IconButton));
      expect(
        part.right - close.right,
        closeTo(WorkbenchLayoutConstants.spacingSize40, 0.001),
      );
    });

    testWidgets('insets the tab strip at the base part tier', (tester) async {
      // Base `part.css` `.part > .title`: 8px on both edges.
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchSurfaceTreatment(
            modernUI: false,
            child: SizedBox(
              width: 400,
              height: 300,
              child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
            ),
          ),
        ),
      );
      await tester.pump();

      final strip = tester.getRect(find.byType(TabBar));
      final part = tester.getRect(find.byType(WorkbenchTabbedPanel));
      expect(
        strip.left - part.left,
        closeTo(WorkbenchLayoutConstants.spacingSize80, 0.001),
      );
    });

    testWidgets('tightens the tab strip to the treatment band', (tester) async {
      // `padding.css`: `.part > .title { height: 32px }`
      // (§spec:modern-ui-surfaces).
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getSize(_stripBand()).height,
        WorkbenchLayoutConstants.modernPartTitleHeight,
      );
    });

    testWidgets('keeps the tab strip in the base 35px band', (tester) async {
      // Base `part.css`: `.part > .title { height: 35px }`.
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
          modernUI: false,
        ),
      );
      await tester.pump();

      expect(
        tester.getSize(_stripBand()).height,
        WorkbenchLayoutConstants.panelTabStripHeight,
      );
    });

    testWidgets('uppercases tab labels with the treatment off', (tester) async {
      // Base `part.css` uppercases the composite tab label
      // (§spec:chrome-typography-canon).
      await tester.pumpWidget(
        wrapWithTheme(
          WorkbenchSurfaceTreatment(
            modernUI: false,
            child: SizedBox(
              width: 400,
              height: 300,
              child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('OUTPUT'), findsOneWidget);
      expect(find.text('Output'), findsNothing);
    });

    testWidgets('initialTabId focuses requested tab on first frame', (
      tester,
    ) async {
      final activeIds = <String>[];
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: tabs(),
              initialTabId: 'b',
              onTogglePanel: () {},
              onActiveTabChanged: activeIds.add,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(activeIds, isNotEmpty);
      expect(activeIds.first, 'b');
      final tabBar = tester.widget<TabBar>(find.byType(TabBar));
      expect(tabBar.controller!.index, 1);
    });

    testWidgets('onRegisterFocusTab can drive the controller', (tester) async {
      ValueChanged<String>? focus;
      final activeIds = <String>[];
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: tabs(),
              onTogglePanel: () {},
              onRegisterFocusTab: (f) => focus = f,
              onActiveTabChanged: activeIds.add,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(focus, isNotNull);
      focus!('b');
      await tester.pumpAndSettle();
      expect(activeIds.last, 'b');
    });

    // `compositePart.ts` swaps panel composites by taking one container off
    // the DOM and showing the other; nothing slides between them.
    testWidgets('a tapped tab shows its content on the next frame', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Debug Console'));
      await tester.pump();

      expect(find.text('content-b'), findsOneWidget);
      expect(find.text('content-a'), findsNothing);
      final content = tester.getRect(find.text('content-b'));
      final panel = tester.getRect(find.byType(WorkbenchTabbedPanel));
      expect(content.left, panel.left);
      // The indicator has already landed on the tapped tab.
      final controller = tester.widget<TabBar>(find.byType(TabBar)).controller!;
      expect(controller.animation!.value, 1.0);
    });

    testWidgets('a focused tab shows its content on the next frame', (
      tester,
    ) async {
      ValueChanged<String>? focus;
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: tabs(),
              onTogglePanel: () {},
              onRegisterFocusTab: (f) => focus = f,
            ),
          ),
        ),
      );
      await tester.pump();

      focus!('b');
      await tester.pump();

      expect(find.text('content-b'), findsOneWidget);
      expect(find.text('content-a'), findsNothing);
      final controller = tester.widget<TabBar>(find.byType(TabBar)).controller!;
      expect(controller.animation!.value, 1.0);
    });

    testWidgets('dragging the content does not switch tabs', (tester) async {
      final activeIds = <String>[];
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: tabs(),
              onTogglePanel: () {},
              onActiveTabChanged: activeIds.add,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.fling(find.text('content-a'), const Offset(-300, 0), 2000);
      await tester.pumpAndSettle();

      expect(activeIds, ['a']);
      expect(find.text('content-a'), findsOneWidget);
      expect(find.text('content-b'), findsNothing);
    });

    testWidgets('close button fires onTogglePanel', (tester) async {
      var toggled = 0;
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: tabs(),
              onTogglePanel: () => toggled++,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Codicons.close));
      await tester.pump();
      expect(toggled, 1);
    });

    // §spec:hover-canon: the close button paints `toolbar.hoverBackground`
    // itself. `wrapWithTheme` never calls `applyWorkbenchChrome`, so the
    // host ThemeData carries no icon button theme to inherit a hover from.
    testWidgets('close button hovers to toolbar.hoverBackground with no '
        'state layer', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();
      final close = find.widgetWithIcon(IconButton, Codicons.close);
      final style = tester.widget<IconButton>(close).style;
      const hovered = {WidgetState.hovered};
      expect(
        style?.backgroundColor?.resolve(hovered),
        testWorkbenchTheme.toolbarHoverBackground,
      );
      expect(style?.overlayColor?.resolve(hovered)?.a ?? 0, 0);

      await hover(tester, close);
      await tester.pumpAndSettle();
      final fill = tester.widget<Material>(
        find.descendant(of: close, matching: find.byType(Material)).first,
      );
      expect(fill.color, testWorkbenchTheme.toolbarHoverBackground);
    });

    testWidgets('uses theme tokens for tab strip colors', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      final tabBar = tester.widget<TabBar>(find.byType(TabBar));
      expect(tabBar.labelColor, testWorkbenchTheme.tabBarLabelColor);
      expect(
        tabBar.unselectedLabelColor,
        testWorkbenchTheme.tabBarUnselectedLabelColor,
      );
      expect(tabBar.dividerColor, testWorkbenchTheme.tabBarDividerColor);
      // The treatment opens the active tab into the panel as a connected cap
      // (§spec:modern-ui-surfaces); base VS Code keeps the underline.
      final indicator = tabBar.indicator! as ConnectedTabIndicator;
      expect(indicator.fill, testWorkbenchTheme.panelBackground);
      expect(indicator.stroke, testWorkbenchTheme.modernPanelBorder);
    });

    testWidgets('the base treatment keeps the underline indicator', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          modernUI: false,
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      final indicator =
          tester.widget<TabBar>(find.byType(TabBar)).indicator!
              as UnderlineTabIndicator;
      expect(
        indicator.borderSide.color,
        testWorkbenchTheme.tabBarIndicatorColor,
      );
    });

    testWidgets('renders no badge widget when badge is null', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      // Badge would render as a count Text inside a decorated Container —
      // when no badge is supplied, no count text appears.
      expect(find.textContaining(RegExp(r'^\d+$')), findsNothing);
    });

    testWidgets(
      'renders inline badge chrome (count + accent-coloured pill) when badge != null',
      (tester) async {
        final badged = [
          WorkbenchPanelTab(
            id: 'tasks',
            label: 'Tasks',
            badge: const PanelTabBadge(count: 3),
            contentBuilder: (_) => const Text('content-tasks'),
          ),
          WorkbenchPanelTab(
            id: 'output',
            label: 'Output',
            contentBuilder: (_) => const Text('content-output'),
          ),
        ];

        await tester.pumpWidget(
          wrapWithTheme(
            SizedBox(
              width: 400,
              height: 300,
              child: WorkbenchTabbedPanel(tabs: badged, onTogglePanel: () {}),
            ),
          ),
        );
        await tester.pump();

        // Count rendered.
        expect(find.text('3'), findsOneWidget);
        // The pill is painted in the badge accent
        // (`badge.background`), which is a separate slot from the
        // panel-active underline — same colour in some themes,
        // different in others (Light Modern paints the badge in a
        // saturated blue against a near-black underline).
        // Resolve the rounded container with that fill.
        final containers = tester.widgetList<Container>(find.byType(Container));
        final pill = containers.firstWhere((c) {
          final deco = c.decoration;
          if (deco is! BoxDecoration) return false;
          return deco.color == testWorkbenchTheme.badgeBackground;
        }, orElse: () => Container());
        expect(pill.decoration, isA<BoxDecoration>());
        // `paneCompositePart.css` rounds the composite bar's badge at 10px
        // and sets its count in the badge tier: 10px at normal weight
        // (§spec:chrome-typography-canon).
        expect(
          (pill.decoration! as BoxDecoration).borderRadius,
          const BorderRadius.all(
            Radius.circular(WorkbenchLayoutConstants.compositeBarBadgeRadius),
          ),
        );
        final count = tester.widget<Text>(find.text('3')).style!;
        expect(count.fontSize, testWorkbenchTheme.smallText.fontSize);
        expect(count.fontWeight, FontWeight.w400);
        expect(count.color, testWorkbenchTheme.badgeForeground);
      },
    );

    // Suppressing the Material hover overlay is part of the §spec:tab-strip-canon canon
    // contract — every state must resolve to transparent so no box
    // paints behind the tab content.
    testWidgets('TabBar.overlayColor resolves to transparent for every state', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pump();

      final tabBar = tester.widget<TabBar>(find.byType(TabBar));
      final overlay = tabBar.overlayColor;
      expect(overlay, isNotNull);
      const probedStates = <Set<WidgetState>>{
        <WidgetState>{},
        <WidgetState>{WidgetState.hovered},
        <WidgetState>{WidgetState.focused},
        <WidgetState>{WidgetState.pressed},
        <WidgetState>{WidgetState.selected},
        <WidgetState>{WidgetState.selected, WidgetState.hovered},
      };
      for (final states in probedStates) {
        expect(
          overlay!.resolve(states),
          Colors.transparent,
          reason: 'overlay should be transparent for $states',
        );
      }
    });

    testWidgets('hover on inactive tab tints label to active-text color', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The 'b' tab (rendered uppercase as 'DEBUG CONSOLE') is
      // inactive; initial focus is 'a' (rendered as 'OUTPUT').
      final inactiveLabel = find.descendant(
        of: find.byType(TabBar),
        matching: find.text('Debug Console'),
      );
      expect(inactiveLabel, findsOneWidget);

      Color labelColor() {
        final renderText = tester.renderObject<RenderParagraph>(inactiveLabel);
        return renderText.text.style!.color!;
      }

      expect(
        labelColor(),
        testWorkbenchTheme.tabBarUnselectedLabelColor,
        reason: 'pre-hover inactive tab uses unselected label color',
      );

      final gesture = await hover(tester, inactiveLabel);
      await tester.pumpAndSettle();

      expect(
        labelColor(),
        testWorkbenchTheme.tabBarLabelColor,
        reason:
            'hovered inactive tab tints label to active-tab text color, '
            'not the selection underline',
      );

      await gesture.moveTo(Offset.zero);
      await tester.pumpAndSettle();

      expect(
        labelColor(),
        testWorkbenchTheme.tabBarUnselectedLabelColor,
        reason: 'post-hover inactive tab reverts to unselected label color',
      );
    });

    testWidgets(
      'tab-list length change keeps the active tab aligned with initialTabId',
      (tester) async {
        final activeIds = <String>[];
        late StateSetter rebuild;
        var current = <WorkbenchPanelTab>[
          WorkbenchPanelTab(
            id: 'a',
            label: 'A',
            contentBuilder: (_) => const Text('content-a'),
          ),
          WorkbenchPanelTab(
            id: 'b',
            label: 'B',
            contentBuilder: (_) => const Text('content-b'),
          ),
          WorkbenchPanelTab(
            id: 'c',
            label: 'C',
            contentBuilder: (_) => const Text('content-c'),
          ),
        ];

        await tester.pumpWidget(
          wrapWithTheme(
            StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return SizedBox(
                  width: 400,
                  height: 300,
                  child: WorkbenchTabbedPanel(
                    tabs: current,
                    // Host preserves its active id and re-passes it.
                    initialTabId: 'b',
                    onTogglePanel: () {},
                    onActiveTabChanged: activeIds.add,
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);

        // Remove the first tab. The host still considers 'b' active, so
        // the rendered tab must follow 'b' (now index 0), not clamp to
        // the old numeric index 1 (which is now 'c').
        rebuild(() => current = [current[1], current[2]]);
        await tester.pump();

        final controller = tester
            .widget<TabBar>(find.byType(TabBar))
            .controller!;
        expect(controller.index, 0);
        expect(find.text('content-b'), findsOneWidget);
        expect(activeIds.last, 'b');
      },
    );

    testWidgets('same-length reorder follows initialTabId', (tester) async {
      final activeIds = <String>[];
      late StateSetter rebuild;
      final a = WorkbenchPanelTab(
        id: 'a',
        label: 'A',
        contentBuilder: (_) => const Text('content-a'),
      );
      final b = WorkbenchPanelTab(
        id: 'b',
        label: 'B',
        contentBuilder: (_) => const Text('content-b'),
      );
      var current = <WorkbenchPanelTab>[a, b];

      await tester.pumpWidget(
        wrapWithTheme(
          StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return SizedBox(
                width: 400,
                height: 300,
                child: WorkbenchTabbedPanel(
                  tabs: current,
                  initialTabId: 'a',
                  onTogglePanel: () {},
                  onActiveTabChanged: activeIds.add,
                ),
              );
            },
          ),
        ),
      );
      await tester.pump();
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 0);

      // Swap order; host keeps 'a' active. 'a' is now index 1.
      rebuild(() => current = [b, a]);
      await tester.pump();

      final controller = tester.widget<TabBar>(find.byType(TabBar)).controller!;
      expect(controller.index, 1);
      expect(activeIds.last, 'a');
    });

    testWidgets('hover on active tab does not change its label color', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          SizedBox(
            width: 400,
            height: 300,
            child: WorkbenchTabbedPanel(tabs: tabs(), onTogglePanel: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final activeLabel = find.descendant(
        of: find.byType(TabBar),
        matching: find.text('Output'),
      );
      expect(activeLabel, findsOneWidget);

      Color labelColor() {
        final renderText = tester.renderObject<RenderParagraph>(activeLabel);
        return renderText.text.style!.color!;
      }

      expect(labelColor(), testWorkbenchTheme.tabBarLabelColor);

      await hover(tester, activeLabel);
      await tester.pumpAndSettle();

      expect(
        labelColor(),
        testWorkbenchTheme.tabBarLabelColor,
        reason: 'active tab label color is unchanged on hover',
      );
    });
  });

  group('panel tab canon (§spec:modern-ui-surfaces)', () {
    List<WorkbenchPanelTab> canonTabs({int count = 1}) => [
      WorkbenchPanelTab(
        id: 'a',
        label: 'Problems',
        contentBuilder: (_) => const Text('content-a'),
      ),
      if (count > 1)
        WorkbenchPanelTab(
          id: 'b',
          label: 'Output',
          contentBuilder: (_) => const Text('content-b'),
        ),
      if (count > 2)
        WorkbenchPanelTab(
          id: 'c',
          label: 'Terminal',
          contentBuilder: (_) => const Text('content-c'),
        ),
    ];

    TextStyle labelStyle(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).labelStyle!;

    Future<void> pumpPanel(
      WidgetTester tester, {
      bool modernUI = true,
      int tabCount = 1,
      String? initialTabId,
    }) => tester.pumpWidget(
      wrapWithTheme(
        modernUI: modernUI,
        SizedBox(
          width: 400,
          height: 300,
          child: WorkbenchTabbedPanel(
            tabs: canonTabs(count: tabCount),
            initialTabId: initialTabId,
            onTogglePanel: () {},
          ),
        ),
      ),
    );

    testWidgets('a tab label carries the composite bar weight, not the part '
        "title's", (tester) async {
      // `fontRamp.css` raises the part title to semiBold and leaves the
      // composite bar's labels regular — upstream says so where the auxiliary
      // bar's labels would otherwise inherit the heavier weight.
      await pumpPanel(tester);
      expect(labelStyle(tester).fontWeight, FontWeight.w400);
      // `tabs.css` gives the label `fontSize.body1`, and it loads after
      // `fontRamp.css` at equal specificity, so it wins the ramp's label1.
      expect(labelStyle(tester).fontSize, 13);
    });

    testWidgets('the active cap spans the whole tab', (tester) async {
      await pumpPanel(tester);
      final bar = tester.widget<TabBar>(find.byType(TabBar));
      // `connectedPaneTabs.css` pins the checked item's indicator to all four
      // edges of the item, which fills the header band.
      expect(bar.indicatorPadding, EdgeInsets.zero);
      expect(bar.indicatorSize, TabBarIndicatorSize.tab);
      final indicator = bar.indicator! as ConnectedTabIndicator;
      expect(
        indicator.capRadius,
        WorkbenchLayoutConstants.connectedTabCapRadius,
      );
      expect(
        indicator.shoulderRadius,
        WorkbenchLayoutConstants.connectedTabShoulderRadius,
      );
    });

    testWidgets('the strip paints its own fill and a separator below it', (
      tester,
    ) async {
      await pumpPanel(tester);
      final band = tester.getRect(_stripBand());
      // `connectedPaneTabs.css` fills `.title.has-composite-bar` with the
      // connected strip colour and draws the separator as a 1px inset shadow
      // along its bottom edge.
      expect(
        find.byKey(connectedTabStripKey),
        paints
          ..rect(
            rect: Offset.zero & band.size,
            color: testWorkbenchTheme.connectedTabStripBackground,
          )
          ..rect(
            rect: Rect.fromLTWH(
              0,
              band.height - WorkbenchLayoutConstants.strokeThickness,
              band.width,
              WorkbenchLayoutConstants.strokeThickness,
            ),
            color: testWorkbenchTheme.modernPanelBorder,
          ),
      );
    });

    testWidgets('the first tab meets the card edge', (tester) async {
      await pumpPanel(tester, tabCount: 2);
      // `connectedPaneTabs.css` zeroes the strip's leading padding, so the
      // first cap's fill runs to the frame.
      expect(
        tester.getRect(find.byType(Tab).first).left,
        tester.getRect(_stripBand()).left,
      );
    });

    testWidgets('a divider separates two adjacent inactive tabs', (
      tester,
    ) async {
      // `connectedPaneTabs.css` shows `.tab-divider` on an unchecked item that
      // follows another unchecked item: a 1px by spacing.size160 rule,
      // centred on the item's leading edge.
      await pumpPanel(tester, tabCount: 3);
      expect(find.byKey(panelTabDividerKey), findsOneWidget);
      final divider = tester.getRect(find.byKey(panelTabDividerKey));
      final third = tester.getRect(find.byType(Tab).at(2));
      expect(divider.left, third.left);
      expect(divider.width, WorkbenchLayoutConstants.strokeThickness);
      expect(divider.height, WorkbenchLayoutConstants.paneTabDividerHeight);
      expect(divider.center.dy, third.center.dy);
      final box = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byKey(panelTabDividerKey),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(box.color, testWorkbenchTheme.tabDivider);
    });

    testWidgets('no divider touches the active tab', (tester) async {
      await pumpPanel(tester, tabCount: 3, initialTabId: 'b');
      await tester.pump();
      expect(find.byKey(panelTabDividerKey), findsNothing);
    });

    testWidgets('the base treatment draws no divider', (tester) async {
      await pumpPanel(tester, tabCount: 3, modernUI: false);
      expect(find.byKey(panelTabDividerKey), findsNothing);
    });

    testWidgets('hovering an inactive tab fills the same shape', (
      tester,
    ) async {
      await pumpPanel(tester, tabCount: 2);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);

      Finder hoverFill() => find.byWidgetPredicate((w) {
        if (w is! DecoratedBox) return false;
        final d = w.decoration;
        return d is BoxDecoration &&
            d.color == testWorkbenchTheme.panelTabHoverBackground;
      });
      expect(hoverFill(), findsNothing);

      await gesture.moveTo(tester.getCenter(find.text('Output')));
      await tester.pumpAndSettle();
      expect(hoverFill(), findsOneWidget);

      // `connectedPaneTabs.css` restyles only the checked item's indicator,
      // so a hovered inactive tab keeps `tabs.css`'s pill: spacing.size240
      // tall on the item's middle, inset spacing.size20 from each end.
      final tab = tester.getRect(find.byType(Tab).at(1));
      final band = tester.getRect(_stripBand());
      const inset = WorkbenchLayoutConstants.panelTabIndicatorInset;
      final top =
          band.top +
          (band.height - WorkbenchLayoutConstants.panelTabIndicatorHeight) / 2;
      expect(
        tester.getRect(hoverFill()),
        Rect.fromLTRB(
          tab.left + inset,
          top,
          tab.right - inset,
          top + WorkbenchLayoutConstants.panelTabIndicatorHeight,
        ),
      );
      // The indicator anchors to the item's middle, and so does the label.
      expect(
        tester.getCenter(find.text('Output')).dy,
        tester.getCenter(hoverFill()).dy,
      );
    });

    testWidgets('hovering a tab moves no label', (tester) async {
      await pumpPanel(tester, tabCount: 2);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);

      List<Rect> labels() => [
        tester.getRect(find.text('Problems')),
        tester.getRect(find.text('Output')),
      ];
      final before = labels();

      await gesture.moveTo(tester.getCenter(find.text('Output')));
      await tester.pumpAndSettle();
      // Hover changes the indicator's colour and nothing else in the layout.
      expect(labels(), before);
    });

    testWidgets('a tab pads its label by spacing.size160', (tester) async {
      await pumpPanel(tester, tabCount: 2);
      // `connectedPaneTabs.css` `.action-item:not(.icon) { padding-inline:
      // spacing.size160 }`, overriding `tabs.css`'s spacing.size100.
      final label = tester.getRect(find.text('Problems'));
      final next = tester.getRect(find.text('Output'));
      expect(
        next.left - label.right,
        2 * WorkbenchLayoutConstants.connectedPaneTabPadding,
      );
    });

    testWidgets('the base treatment pads its label by spacing.size100', (
      tester,
    ) async {
      await pumpPanel(tester, tabCount: 2, modernUI: false);
      // Base VS Code uppercases the label (§spec:chrome-typography-canon).
      final label = tester.getRect(find.text('PROBLEMS'));
      final next = tester.getRect(find.text('OUTPUT'));
      expect(
        next.left - label.right,
        2 * WorkbenchLayoutConstants.panelTabPadding,
      );
    });

    testWidgets('the base treatment keeps the part title tier', (tester) async {
      await pumpPanel(tester, modernUI: false);
      expect(labelStyle(tester).fontSize, 11);
    });
  });
}

/// The tab strip's own band — the `.part > .title` container the strip
/// occupies, found as the nearest [Container] above the `TabBar`
/// (§spec:modern-ui-surfaces).
Finder _stripBand() => find
    .ancestor(of: find.byType(TabBar), matching: find.byType(Container))
    .first;
