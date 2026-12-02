import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/contrast_outline.dart';
import 'package:workbench_shell/src/theming/hover_style.dart';
import 'package:workbench_shell/src/workbench_view_menu.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

// Outline drawing under a set `contrastActiveBorder` (§spec:high-contrast),
// against the theming participants of VS Code 1.148.0: activitybarPart.ts,
// multiEditorTabsControl.ts, paneCompositePart.css, statusbarpart.css,
// workbench style.css and menu.ts.

final _hc = testHighContrastTheme;
final _outline = _hc.contrastActiveBorder!;

const _items = [
  ActivityBarItem(
    id: 'explorer',
    label: 'Explorer',
    icon: Symbols.folder_rounded,
    sortOrder: 100,
  ),
  ActivityBarItem(
    id: 'search',
    label: 'Search',
    icon: Symbols.search_rounded,
    sortOrder: 200,
  ),
];

WorkbenchViewContainerSpec _spec(String id) =>
    const WorkbenchViewContainerSpec(views: []);

WorkbenchEditorTab _tab(String id) => WorkbenchEditorTab(
  id: id,
  label: 'Tab $id',
  contentBuilder: (_) => Text('Content $id'),
);

Widget _layout({
  required bool modernUI,
  WorkbenchTheme? theme,
  List<WorkbenchEditorTab> editorTabs = const [],
}) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(extensions: [theme ?? _hc]),
    home: WorkbenchLayout(
      activityBarItems: _items,
      editor: const Center(child: Text('Editor')),
      containerBuilder: _spec,
      bottomPanel: const SizedBox.shrink(),
      showBottomPanel: false,
      statusBar: const SizedBox(height: 22),
      editorTabs: editorTabs,
      modernUI: modernUI,
      onModernUIChanged: (_) {},
    ),
  );
}

/// Every contrast outline painted at or below [scope].
List<ContrastOutlineBorder> _outlines(WidgetTester tester, Finder scope) => [
  for (final box in tester.widgetList<DecoratedBox>(
    find.descendant(
      of: scope,
      matching: find.byType(DecoratedBox),
      matchRoot: true,
    ),
  ))
    if (box.decoration case ShapeDecoration(
      shape: final ContrastOutlineBorder border,
    ))
      border,
];

Future<TestGesture> _hover(WidgetTester tester, Finder target) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(target));
  await tester.pump();
  return gesture;
}

/// The activity bar item cell around [icon]: the tooltip's child.
Finder _item(IconData icon) =>
    find.ancestor(of: find.byIcon(icon), matching: find.byType(Tooltip)).first;

void main() {
  group('Activity bar outlines', () {
    for (final modernUI in [true, false]) {
      final label = modernUI ? 'Modern UI' : 'base';

      testWidgets('$label: the active item is outlined solid, not filled', (
        tester,
      ) async {
        await tester.pumpWidget(_layout(modernUI: modernUI));
        final outlines = _outlines(tester, _item(Symbols.folder_rounded));
        expect(outlines, hasLength(1));
        expect(outlines.single.style, ContrastOutlineStyle.solid);
        expect(outlines.single.color, _outline);
        // No fill behind the active icon.
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: _item(Symbols.folder_rounded),
            matching: find.byType(DecoratedBox),
          ),
        )) {
          if (box.decoration case BoxDecoration(:final color?)) {
            expect(color.a, 0);
          }
        }
      });

      testWidgets('$label: a hovered item is outlined dashed', (tester) async {
        await tester.pumpWidget(_layout(modernUI: modernUI));
        expect(_outlines(tester, _item(Symbols.search_rounded)), isEmpty);
        await _hover(tester, find.byIcon(Symbols.search_rounded));
        final outlines = _outlines(tester, _item(Symbols.search_rounded));
        expect(outlines.single.style, ContrastOutlineStyle.dashed);
      });
    }

    testWidgets('base: the active indicator hides while unfocused', (
      tester,
    ) async {
      await tester.pumpWidget(_layout(modernUI: false));
      final cell = tester.widget<Container>(
        find
            .ancestor(
              of: find.byIcon(Symbols.folder_rounded),
              matching: find.byType(Container),
            )
            .first,
      );
      final border = (cell.decoration! as BoxDecoration).border! as Border;
      expect(border.left.color, Colors.transparent);
    });

    testWidgets('no outlines without contrastActiveBorder', (tester) async {
      await tester.pumpWidget(
        _layout(modernUI: true, theme: testWorkbenchTheme),
      );
      expect(_outlines(tester, _item(Symbols.folder_rounded)), isEmpty);
    });
  });

  group('Editor tab outlines', () {
    Finder tabOf(String id) => find
        .ancestor(of: find.text('Tab $id'), matching: find.byType(Semantics))
        .first;

    for (final modernUI in [false, true]) {
      final label = modernUI ? 'connected' : 'base';
      testWidgets('$label: the active tab is outlined solid, inset 5px', (
        tester,
      ) async {
        await tester.pumpWidget(
          _layout(modernUI: modernUI, editorTabs: [_tab('a'), _tab('b')]),
        );
        final outline = _outlines(tester, tabOf('a')).single;
        expect(outline.style, ContrastOutlineStyle.solid);
        expect(
          outline.offset,
          WorkbenchLayoutConstants.editorTabContrastOutlineOffset,
        );
        expect(_outlines(tester, tabOf('b')), isEmpty);
      });

      testWidgets('$label: a hovered tab is outlined dashed', (tester) async {
        await tester.pumpWidget(
          _layout(modernUI: modernUI, editorTabs: [_tab('a'), _tab('b')]),
        );
        await _hover(tester, find.text('Tab b'));
        expect(
          _outlines(tester, tabOf('b')).single.style,
          ContrastOutlineStyle.dashed,
        );
      });
    }

    testWidgets('connected: a hovered tab paints no fill', (tester) async {
      await tester.pumpWidget(
        _layout(modernUI: true, editorTabs: [_tab('a'), _tab('b')]),
      );
      await _hover(tester, find.text('Tab b'));
      expect(find.byKey(const ValueKey('editor-tab-hover-fill')), findsNothing);
    });
  });

  group('Panel title tab outlines', () {
    final tabs = [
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
    for (final modernUI in [false, true]) {
      final label = modernUI ? 'Modern UI' : 'base';
      testWidgets('$label: active solid, hovered dashed, no hover fill', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrapWithTheme(
            SizedBox(
              width: 400,
              height: 300,
              child: WorkbenchTabbedPanel(tabs: tabs, onTogglePanel: () {}),
            ),
            modernUI: modernUI,
            theme: _hc,
          ),
        );
        await tester.pump();
        // Base VS Code uppercases the composite bar's labels.
        String cased(String text) => modernUI ? text : text.toUpperCase();
        Finder tab(String text) => find.ancestor(
          of: find.text(cased(text)),
          matching: find.byType(Tab),
        );
        expect(
          _outlines(tester, tab('Output')).single.style,
          ContrastOutlineStyle.solid,
        );
        expect(_outlines(tester, tab('Debug Console')), isEmpty);
        await _hover(tester, find.text(cased('Debug Console')));
        expect(
          _outlines(tester, tab('Debug Console')).single.style,
          ContrastOutlineStyle.dashed,
        );
        // `connectedPaneTabs.css` keeps no hover fill in high contrast.
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: tab('Debug Console'),
            matching: find.byType(DecoratedBox),
          ),
        )) {
          expect(box.decoration, isNot(isA<BoxDecoration>()));
        }
      });
    }
  });

  group('Status bar item outlines', () {
    testWidgets('hover dashes, a press goes solid, and no fill paints', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          Center(
            child: WorkbenchStatusBarAction(label: 'Ln 1', onTap: () {}),
          ),
          theme: _hc,
        ),
      );
      final item = find.byType(WorkbenchStatusBarAction);
      expect(_outlines(tester, item), isEmpty);
      final gesture = await _hover(tester, find.text('Ln 1'));
      var outline = _outlines(tester, item).single;
      expect(outline.style, ContrastOutlineStyle.dashed);
      expect(outline.offset, -WorkbenchLayoutConstants.strokeThickness);
      await gesture.down(tester.getCenter(find.text('Ln 1')));
      await tester.pump();
      outline = _outlines(tester, item).single;
      expect(outline.style, ContrastOutlineStyle.solid);
      final ink = tester.widget<InkWell>(find.byType(InkWell));
      expect(ink.highlightColor, Colors.transparent);
      expect(ink.splashColor, Colors.transparent);
      await gesture.up();
    });
  });

  group('Toolbar and menu outlines', () {
    test('a hovered toolbar action is outlined dashed, offset -1', () {
      final style = toolbarHoverStyle(_hc, foreground: _hc.iconForeground);
      final hovered = style.shape!.resolve({WidgetState.hovered});
      expect(hovered, isA<ContrastOutlineBorder>());
      hovered as ContrastOutlineBorder;
      expect(hovered.style, ContrastOutlineStyle.dashed);
      expect(hovered.color, _hc.toolbarHoverOutline);
      expect(hovered.offset, -WorkbenchLayoutConstants.strokeThickness);
      expect(style.shape!.resolve({}), isNot(isA<ContrastOutlineBorder>()));
      expect(
        style.backgroundColor!.resolve({WidgetState.hovered}),
        _hc.toolbarHoverBackground,
      );
    });

    test('no toolbar outline outside high contrast', () {
      final style = toolbarHoverStyle(
        testWorkbenchTheme,
        foreground: testWorkbenchTheme.iconForeground,
      );
      expect(
        style.shape?.resolve({WidgetState.hovered}),
        isNot(isA<ContrastOutlineBorder>()),
      );
    });

    test('menu rows: keyboard focus solid, pointer hover dashed, no fill', () {
      final style = workbenchMenuButtonStyle(_hc);
      final focused = style.shape!.resolve({WidgetState.focused});
      focused as ContrastOutlineBorder;
      expect(focused.style, ContrastOutlineStyle.solid);
      expect(focused.color, _hc.menuSelectionBorder);
      final hovered = style.shape!.resolve({
        WidgetState.hovered,
        WidgetState.focused,
      });
      hovered as ContrastOutlineBorder;
      expect(hovered.style, ContrastOutlineStyle.dashed);
      expect(hovered.color, _hc.contrastActiveBorder);
      expect(
        style.backgroundColor!.resolve({WidgetState.hovered}),
        Colors.transparent,
      );
      // The outline replaces the stroke the row drew before.
      expect(
        style.side?.resolve({WidgetState.hovered}),
        isNot(
          isA<BorderSide>().having((s) => s.style, 'style', BorderStyle.solid),
        ),
      );
    });

    test('menu rows keep their fill outside high contrast', () {
      final style = workbenchMenuButtonStyle(testWorkbenchTheme);
      expect(
        style.backgroundColor!.resolve({WidgetState.hovered}),
        testWorkbenchTheme.menuSelectionBackground,
      );
      expect(
        style.shape!.resolve({WidgetState.hovered}),
        isNot(isA<ContrastOutlineBorder>()),
      );
    });
  });
}
