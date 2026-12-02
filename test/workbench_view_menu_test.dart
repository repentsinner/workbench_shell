import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

/// Test-only host intent used to verify `WorkbenchViewMenuTab.intent`
/// is dispatched through `Actions.invoke`. The shell publishes only
/// `ToggleBottomPanelIntent`; every other intent is host-defined.
class _FocusTestTabIntent extends Intent {
  const _FocusTestTabIntent(this.id);
  final String id;
}

/// Wraps [child] in an [Actions] scope that records each invoked
/// intent in [invocations]. Every menu-bar test that exercises tab
/// selection uses this so assertions can check dispatch order.
Widget _actionsHarness({
  required Widget child,
  required List<Object> invocations,
}) {
  return Actions(
    actions: <Type, Action<Intent>>{
      ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
        onInvoke: (intent) {
          invocations.add(intent);
          return null;
        },
      ),
      _FocusTestTabIntent: CallbackAction<_FocusTestTabIntent>(
        onInvoke: (intent) {
          invocations.add(intent.id);
          return null;
        },
      ),
    },
    child: child,
  );
}

/// The menu check mark menu.ts draws, `Codicon.menuSelection` (`check`),
/// inside [row].
Finder checkMarkIn(Finder row) =>
    find.descendant(of: row, matching: find.byIcon(Codicons.check));

void main() {
  // Force the non-macOS in-window path so widget tests exercise the
  // Material MenuBar instead of PlatformMenuBar (which attaches to the
  // host OS menu bar and has no visible widgets to interact with).
  group('WorkbenchMenuBar (in-window)', () {
    testWidgets('opens View menu and lists static tab labels', (tester) async {
      final invocations = <Object>[];
      const tabs = [
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('tasks'),
          label: 'Tasks',
        ),
        WorkbenchViewMenuTab(intent: _FocusTestTabIntent('mdi'), label: 'MDI'),
      ];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: tabs,
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('MDI'), findsOneWidget);
    });

    testWidgets('command entry dispatches its intent on selection', (
      tester,
    ) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchViewMenuTab(
                  intent: ToggleBottomPanelIntent(),
                  label: 'Panel',
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panel'));
      await tester.pumpAndSettle();
      expect(invocations, hasLength(1));
      expect(invocations.single, isA<ToggleBottomPanelIntent>());
    });

    testWidgets('renders shortcuts alongside tab labels', (tester) async {
      final invocations = <Object>[];
      const tabs = [
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('tasks'),
          label: 'Tasks',
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyM,
            meta: true,
            shift: true,
          ),
        ),
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('machine_state'),
          label: 'Machine State',
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyY,
            meta: true,
            shift: true,
          ),
        ),
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('mdi'),
          label: 'MDI',
          shortcut: SingleActivator(
            LogicalKeyboardKey.backquote,
            control: true,
          ),
        ),
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('output'),
          label: 'Output',
          shortcut: SingleActivator(
            LogicalKeyboardKey.keyU,
            meta: true,
            shift: true,
          ),
        ),
      ];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: tabs,
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      // Labels follow keybindingLabels.ts: Ctrl, Shift, Alt, then the
      // platform key, joined by "+" off macOS. The test platform is not
      // macOS, and its meta key reads as Linux's "Super".
      const labels = {
        'Tasks': 'Shift+Super+M',
        'Machine State': 'Shift+Super+Y',
        'MDI': 'Ctrl+`',
        'Output': 'Shift+Super+U',
      };
      for (final MapEntry(key: label, value: keybinding) in labels.entries) {
        expect(
          find.descendant(
            of: find.widgetWithText(MenuItemButton, label),
            matching: find.text(keybinding),
          ),
          findsOneWidget,
        );
      }

      // Menu is still open from the inspection above. Tap each tab
      // to verify the intent is dispatched, re-opening the View menu
      // between selections (tapping a MenuItemButton closes the submenu).
      for (var i = 0; i < tabs.length; i++) {
        if (i > 0) {
          await tester.tap(find.text('View'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(tabs[i].label));
        await tester.pumpAndSettle();
      }
      expect(invocations, ['tasks', 'machine_state', 'mdi', 'output']);
    });

    testWidgets('selecting a tab dispatches its intent via Actions.invoke', (
      tester,
    ) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchViewMenuTab(
                  intent: _FocusTestTabIntent('mdi'),
                  label: 'MDI',
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MDI'));
      await tester.pumpAndSettle();
      expect(invocations, ['mdi']);
    });
  });

  group('WorkbenchMenuBar entry model (in-window)', () {
    testWidgets('submenu nests its children behind a SubmenuButton', (
      tester,
    ) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchMenuSubmenu(
                  label: 'Appearance',
                  children: [
                    WorkbenchViewMenuTab(
                      intent: _FocusTestTabIntent('zen'),
                      label: 'Zen Mode',
                    ),
                  ],
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      // The child is not visible until the submenu opens.
      expect(find.text('Zen Mode'), findsNothing);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(find.text('Zen Mode'), findsOneWidget);
      await tester.tap(find.text('Zen Mode'));
      await tester.pumpAndSettle();
      expect(invocations, ['zen']);
    });

    testWidgets('checkbox row draws a check mark tracking checked', (
      tester,
    ) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchMenuCheckbox(
                  intent: ToggleBottomPanelIntent(),
                  label: 'Panel',
                  checked: true,
                ),
                WorkbenchMenuCheckbox(
                  intent: _FocusTestTabIntent('status'),
                  label: 'Status Bar',
                  checked: false,
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(checkMarkIn(find.widgetWithText(MenuItemButton, 'Panel')),
          findsOneWidget);
      expect(
        checkMarkIn(find.widgetWithText(MenuItemButton, 'Status Bar')),
        findsNothing,
      );
      // menu.ts draws a codicon, never a form control.
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(CheckboxMenuButton), findsNothing);
      // The row reports its state as menu.ts sets aria-checked.
      expect(
        tester.getSemantics(find.widgetWithText(MenuItemButton, 'Panel')),
        isSemantics(isChecked: true, hasCheckedState: true),
      );
      await tester.tap(find.text('Panel'));
      await tester.pumpAndSettle();
      expect(invocations.single, isA<ToggleBottomPanelIntent>());
    });

    testWidgets('radio row draws a check mark on the selected member', (
      tester,
    ) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: invocations,
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchMenuSubmenu(
                  label: 'Align Panel',
                  children: [
                    WorkbenchMenuRadio(
                      intent: _FocusTestTabIntent('center'),
                      label: 'Center',
                      selected: true,
                    ),
                    WorkbenchMenuRadio(
                      intent: _FocusTestTabIntent('left'),
                      label: 'Left',
                      selected: false,
                    ),
                  ],
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Align Panel'));
      await tester.pumpAndSettle();
      // Upstream draws a selected radio member with the same check mark a
      // checked checkbox takes; there is no radio control.
      expect(
        checkMarkIn(find.widgetWithText(MenuItemButton, 'Center')),
        findsOneWidget,
      );
      expect(
        checkMarkIn(find.widgetWithText(MenuItemButton, 'Left')),
        findsNothing,
      );
      expect(find.byType(Radio<bool>), findsNothing);
      expect(find.byType(RadioMenuButton<bool>), findsNothing);
      await tester.tap(find.text('Left'));
      await tester.pumpAndSettle();
      expect(invocations, ['left']);
    });

    testWidgets('separator renders a Divider between groups', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          _actionsHarness(
            invocations: <Object>[],
            child: const WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                WorkbenchViewMenuTab(
                  intent: _FocusTestTabIntent('a'),
                  label: 'Alpha',
                ),
                WorkbenchMenuSeparator(),
                WorkbenchViewMenuTab(
                  intent: _FocusTestTabIntent('b'),
                  label: 'Beta',
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(find.byType(Divider), findsOneWidget);
    });
  });

  group('WorkbenchMenuBar entry model (macOS native)', () {
    // Drives the macOS path. PlatformMenuBar serializes to the
    // `flutter/menu` channel on mount; stub it so the native path mounts
    // headless, then inspect the configured PlatformMenu tree.
    Future<PlatformMenu> pumpAndReadViewMenu(
      WidgetTester tester,
      List<WorkbenchMenuEntry> entries,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter/menu'),
        (call) async => null,
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('flutter/menu'),
          null,
        );
      });
      await tester.pumpWidget(
        wrapWithTheme(
          Actions(
            actions: <Type, Action<Intent>>{
              ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
                onInvoke: (_) => null,
              ),
              _FocusTestTabIntent: CallbackAction<_FocusTestTabIntent>(
                onInvoke: (_) => null,
              ),
            },
            child: WorkbenchMenuBar(
              useNativeMenuBar: true,
              entries: entries,
              child: const SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.pump();
      final menuBar = tester.widget<PlatformMenuBar>(
        find.byType(PlatformMenuBar),
      );
      return menuBar.menus.firstWhere(
            (m) => m is PlatformMenu && m.label == 'View',
          )
          as PlatformMenu;
    }

    testWidgets('checkbox degrades to a leading "✓ " when checked', (
      tester,
    ) async {
      final view = await pumpAndReadViewMenu(tester, const [
        WorkbenchMenuCheckbox(
          intent: ToggleBottomPanelIntent(),
          label: 'Panel',
          checked: true,
        ),
        WorkbenchMenuCheckbox(
          intent: ToggleBottomPanelIntent(),
          label: 'Status Bar',
          checked: false,
        ),
      ]);
      final labels = view.menus
          .cast<PlatformMenuItem>()
          .map((m) => m.label)
          .toList();
      expect(labels, ['✓ Panel', 'Status Bar']);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('radio degrades to a leading "✓ " on the selected member', (
      tester,
    ) async {
      final view = await pumpAndReadViewMenu(tester, const [
        WorkbenchMenuSubmenu(
          label: 'Align Panel',
          children: [
            WorkbenchMenuRadio(
              intent: _FocusTestTabIntent('center'),
              label: 'Center',
              selected: true,
            ),
            WorkbenchMenuRadio(
              intent: _FocusTestTabIntent('left'),
              label: 'Left',
              selected: false,
            ),
          ],
        ),
      ]);
      final submenu = view.menus.single as PlatformMenu;
      expect(submenu.label, 'Align Panel');
      final labels = submenu.menus
          .cast<PlatformMenuItem>()
          .map((m) => m.label)
          .toList();
      expect(labels, ['✓ Center', 'Left']);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('separator splits children into PlatformMenuItemGroups', (
      tester,
    ) async {
      final view = await pumpAndReadViewMenu(tester, const [
        WorkbenchViewMenuTab(
          intent: _FocusTestTabIntent('a'),
          label: 'Alpha',
        ),
        WorkbenchMenuSeparator(),
        WorkbenchViewMenuTab(intent: _FocusTestTabIntent('b'), label: 'Beta'),
      ]);
      expect(view.menus, hasLength(2));
      expect(view.menus.every((m) => m is PlatformMenuItemGroup), isTrue);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('WorkbenchMenuBar application menu label', () {
    test('defaults to the neutral host-agnostic label', () {
      const bar = WorkbenchMenuBar(entries: [], child: SizedBox.shrink());
      expect(bar.applicationMenuLabel, isNotEmpty);
      expect(
        bar.applicationMenuLabel,
        WorkbenchMenuBar.defaultApplicationMenuLabel,
      );
    });

    test('threads the configured label through the widget field', () {
      const bar = WorkbenchMenuBar(
        applicationMenuLabel: 'Acme',
        entries: [],
        child: SizedBox.shrink(),
      );
      expect(bar.applicationMenuLabel, 'Acme');
    });

    testWidgets('macOS application menu uses applicationMenuLabel', (
      tester,
    ) async {
      // Drive the macOS rendering path. PlatformMenuBar serializes its
      // menus to the `flutter/menu` channel on mount; stub the channel
      // so the native path mounts under the test host without a real
      // NSMenu backend, letting us inspect the configured PlatformMenu.
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter/menu'),
        (call) async => null,
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('flutter/menu'),
          null,
        );
      });

      await tester.pumpWidget(
        wrapWithTheme(
          Actions(
            actions: <Type, Action<Intent>>{
              ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
                onInvoke: (_) => null,
              ),
            },
            child: const WorkbenchMenuBar(
              useNativeMenuBar: true,
              applicationMenuLabel: 'Acme',
              // A non-empty tab keeps the View menu's
              // PlatformMenuItemGroup valid during channel serialization.
              entries: [
                WorkbenchViewMenuTab(
                  intent: _FocusTestTabIntent('mdi'),
                  label: 'MDI',
                ),
              ],
              child: SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
      await tester.pump();

      final menuBar = tester.widget<PlatformMenuBar>(
        find.byType(PlatformMenuBar),
      );
      final appMenu = menuBar.menus.first as PlatformMenu;
      expect(appMenu.label, 'Acme');

      // Reset inside the body: the framework checks foundation debug
      // vars before addTearDown runs.
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('WorkbenchMenuBar styling (in-window)', () {
    Widget buildHarness(WorkbenchTheme theme, {bool withSeparator = false}) {
      return MaterialApp(
        theme: ThemeData.dark().copyWith(extensions: [theme]),
        home: Scaffold(
          body: Actions(
            actions: <Type, Action<Intent>>{
              ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
                onInvoke: (_) => null,
              ),
              _FocusTestTabIntent: CallbackAction<_FocusTestTabIntent>(
                onInvoke: (_) => null,
              ),
            },
            child: WorkbenchMenuBar(
              useNativeMenuBar: false,
              entries: [
                const WorkbenchViewMenuTab(
                  intent: _FocusTestTabIntent('mdi'),
                  label: 'MDI',
                ),
                if (withSeparator) ...const [
                  WorkbenchMenuSeparator(),
                  WorkbenchViewMenuTab(
                    intent: _FocusTestTabIntent('tasks'),
                    label: 'Tasks',
                  ),
                ],
              ],
              child: const SizedBox(width: 400, height: 200),
            ),
          ),
        ),
      );
    }

    testWidgets('strip background reads from WorkbenchTheme', (tester) async {
      final themeA = testWorkbenchTheme.copyWith(
        menuBarBackground: const Color(0xFF101112),
        menuBarForeground: const Color(0xFFEEEEEE),
        menuBarBorder: const Color(0xFF303132),
      );
      await tester.pumpWidget(buildHarness(themeA));
      await tester.pumpAndSettle();

      // The strip container is the decorated box directly above the
      // Material `MenuBar`. Pull it via an ancestor walk from the bar.
      final stripContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(MenuBar),
              matching: find.byType(Container),
            )
            .first,
      );
      final stripDecoration = stripContainer.decoration! as BoxDecoration;
      expect(stripDecoration.color, const Color(0xFF101112));
      expect(
        (stripDecoration.border! as Border).bottom.color,
        const Color(0xFF303132),
      );

      // Swap to a contrasting theme and confirm the strip follows.
      final themeB = testWorkbenchTheme.copyWith(
        menuBarBackground: const Color(0xFFAABBCC),
        menuBarForeground: const Color(0xFF112233),
        menuBarBorder: const Color(0xFF445566),
      );
      await tester.pumpWidget(buildHarness(themeB));
      await tester.pumpAndSettle();

      final stripContainerB = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(MenuBar),
              matching: find.byType(Container),
            )
            .first,
      );
      final stripDecorationB = stripContainerB.decoration! as BoxDecoration;
      expect(stripDecorationB.color, const Color(0xFFAABBCC));
      expect(
        (stripDecorationB.border! as Border).bottom.color,
        const Color(0xFF445566),
      );
    });

    testWidgets('strip button foreground resolves to menuBarForeground', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuBarForeground: const Color(0xFFC0FFEE),
        menuForeground: const Color(0xFF010203),
      );
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();

      // `MenuButtonTheme` carries the popup's `menu.*` row styling, so the
      // strip's top-level `SubmenuButton` carries its `menubar.*` styling on
      // the widget, which takes precedence over the ambient theme.
      final button = tester.widget<SubmenuButton>(
        find.descendant(
          of: find.byType(MenuBar),
          matching: find.byType(SubmenuButton),
        ),
      );
      final resolvedColor = button.style!.foregroundColor!.resolve(const {});
      expect(resolvedColor, const Color(0xFFC0FFEE));
    });

    testWidgets('popup panel takes menu.background, not panelBackground', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuBackground: const Color(0xFF1F1F1F),
        menuBorder: const Color(0xFF454545),
        panelBackground: const Color(0xFF181818),
      );
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final panel = popupPanelOf(tester, 'MDI');
      expect(panel.color, const Color(0xFF1F1F1F));
      expect(
        (panel.shape! as OutlinedBorder).side.color,
        const Color(0xFF454545),
      );
    });

    testWidgets('popup panel draws no hairline when menu.border is absent', (
      tester,
    ) async {
      // VS Code registers `menu.border` as null outside high contrast, and
      // §spec:vscode-theme-format says a null token paints nothing.
      final theme = testWorkbenchTheme.copyWith(
        menuBackground: const Color(0xFF1F1F1F),
      );
      expect(theme.menuBorder, isNull);
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final panel = popupPanelOf(tester, 'MDI');
      expect((panel.shape! as OutlinedBorder).side, BorderSide.none);
    });

    testWidgets('popup row takes menu.foreground and the menu selection pair', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuForeground: const Color(0xFFBFBFBF),
        menuSelectionBackground: const Color(0xFF0078D4),
        menuSelectionForeground: const Color(0xFFFFFFFF),
        menuBarForeground: const Color(0xFFC0FFEE),
        menuBarHoverBackground: const Color(0xFFDEAD00),
      );
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(MenuItemButton, 'MDI');
      expect(row, findsOneWidget);
      final rowStyle = MenuButtonTheme.of(tester.element(row)).style!;
      expect(rowStyle.foregroundColor!.resolve(const {}), const Color(0xFFBFBFBF));
      expect(
        rowStyle.backgroundColor!.resolve(const {}),
        Colors.transparent,
        reason: 'a row at rest shows the panel fill through it',
      );
      const highlighted = {WidgetState.hovered};
      expect(
        rowStyle.backgroundColor!.resolve(highlighted),
        const Color(0xFF0078D4),
      );
      expect(
        rowStyle.foregroundColor!.resolve(highlighted),
        const Color(0xFFFFFFFF),
      );
      // The strip's tokens are set to sentinels above: a popup row shall not
      // reach for them, which is the regression this workstream removes.
      expect(
        rowStyle.foregroundColor!.resolve(const {}),
        isNot(const Color(0xFFC0FFEE)),
        reason: 'the popup row reads menu.foreground, not menubar.foreground',
      );
      expect(
        rowStyle.overlayColor!.resolve(highlighted),
        isNot(const Color(0xFFDEAD00)),
        reason: 'the popup row shall not paint the strip hover overlay',
      );
    });

    testWidgets('hovering a popup row paints menu.selectionBackground', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuBackground: const Color(0xFF1F1F1F),
        menuSelectionBackground: const Color(0xFF0078D4),
      );
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      // The `Material` a `MenuItemButton` builds beneath itself carries the
      // resolved row fill, so this asserts the painted colour, not the style.
      Material rowFill() => tester.widget<Material>(
        find
            .descendant(
              of: find.widgetWithText(MenuItemButton, 'MDI'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(rowFill().color, Colors.transparent);

      final pointer = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(pointer.removePointer);
      await pointer.addPointer(location: Offset.zero);
      await pointer.moveTo(tester.getCenter(find.text('MDI')));
      await tester.pumpAndSettle();

      expect(rowFill().color, const Color(0xFF0078D4));
    });

    // Upstream geometry, menu.ts getMenuWidgetCSS at 1.148.0: `.monaco-menu
    // { font-size: 13px; border-radius: var(--vscode-cornerRadius-large);
    // min-width: 160px }`, with the row label at `font-size: inherit`.
    testWidgets('popup row label renders at 13px', (tester) async {
      await tester.pumpWidget(buildHarness(testWorkbenchTheme));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(MenuItemButton, 'MDI');
      final rowStyle = MenuButtonTheme.of(tester.element(row)).style!;
      expect(rowStyle.textStyle!.resolve(const {})!.fontSize, 13);
      final painted = tester.renderObject<RenderParagraph>(
        find.descendant(of: row, matching: find.byType(RichText)),
      );
      expect(painted.text.style!.fontSize, 13);
    });

    testWidgets('popup panel rounds at cornerRadius.large', (tester) async {
      await tester.pumpWidget(buildHarness(testWorkbenchTheme));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final panel = popupPanelOf(tester, 'MDI');
      expect(
        (panel.shape! as RoundedRectangleBorder).borderRadius,
        const BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.cornerRadiusLarge),
        ),
      );
    });

    testWidgets('popup panel is at least 160px wide', (tester) async {
      await tester.pumpWidget(buildHarness(testWorkbenchTheme));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final panel = find
          .ancestor(
            of: find.widgetWithText(MenuItemButton, 'MDI'),
            matching: find.byType(Material),
          )
          .first;
      expect(
        tester.getSize(panel).width,
        greaterThanOrEqualTo(WorkbenchLayoutConstants.menuMinWidth),
      );
      expect(WorkbenchLayoutConstants.menuMinWidth, 160);
    });

    testWidgets('a disabled popup row paints disabledForeground', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuForeground: const Color(0xFFBFBFBF),
        disabledForeground: const Color(0x80ABCDEF),
      );
      await tester.pumpWidget(buildHarness(theme));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(MenuItemButton, 'MDI');
      final rowStyle = MenuButtonTheme.of(tester.element(row)).style!;
      expect(
        rowStyle.foregroundColor!.resolve(const {WidgetState.disabled}),
        const Color(0x80ABCDEF),
      );
    });

    testWidgets('popup separator takes menu.separatorBackground', (
      tester,
    ) async {
      final theme = testWorkbenchTheme.copyWith(
        menuSeparatorBackground: const Color(0xFF2A2B2C),
        menuBarBorder: const Color(0xFF445566),
      );
      await tester.pumpWidget(buildHarness(theme, withSeparator: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final divider = find.byType(Divider);
      expect(divider, findsOneWidget);
      expect(
        DividerTheme.of(tester.element(divider)).color,
        const Color(0xFF2A2B2C),
      );
    });
  });

  group('WorkbenchMenuBar submenu indicator (in-window)', () {
    Widget buildSubmenuHarness() {
      return wrapWithTheme(
        _actionsHarness(
          invocations: <Object>[],
          child: const WorkbenchMenuBar(
            useNativeMenuBar: false,
            entries: [
              WorkbenchMenuSubmenu(
                label: 'Appearance',
                children: [
                  WorkbenchViewMenuTab(
                    intent: _FocusTestTabIntent('zen'),
                    label: 'Zen Mode',
                  ),
                ],
              ),
            ],
            child: SizedBox(width: 400, height: 200),
          ),
        ),
      );
    }

    testWidgets('a submenu row draws the chevron-right codicon', (
      tester,
    ) async {
      // menu.ts appends `Codicon.menuSubmenu`, which codicons.ts registers
      // as `chevron-right`, at 16px.
      await tester.pumpWidget(buildSubmenuHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final submenuRow = find.widgetWithText(SubmenuButton, 'Appearance');
      final chevron = find.descendant(
        of: submenuRow,
        matching: find.byIcon(Codicons.chevronRight),
      );
      expect(chevron, findsOneWidget);
      expect(
        tester.widget<Icon>(chevron).size,
        WorkbenchLayoutConstants.iconMd,
      );
      expect(
        find.descendant(of: submenuRow, matching: find.byIcon(Icons.arrow_right)),
        findsNothing,
      );
    });

    testWidgets('the strip button opening the menu draws no chevron', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubmenuHarness());
      await tester.pumpAndSettle();
      expect(find.byIcon(Codicons.chevronRight), findsNothing);
    });
  });

  group('WorkbenchMenuBar row anatomy (in-window)', () {
    // menu.ts at 1.148.0: `.menu-item-check { width: 2em }` and
    // `.action-label, .keybinding { padding: 0 2em }` at the menu's 13px,
    // so every row reserves a 26px leading gutter whether or not it is
    // checked, and the keybinding sits 2em in from the row's end.
    Widget buildRowsHarness({bool panelEnabled = true}) {
      return wrapWithTheme(
        Actions(
          actions: <Type, Action<Intent>>{
            if (panelEnabled)
              ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
                onInvoke: (_) => null,
              ),
            _FocusTestTabIntent: CallbackAction<_FocusTestTabIntent>(
              onInvoke: (_) => null,
            ),
          },
          child: const WorkbenchMenuBar(
            useNativeMenuBar: false,
            entries: [
              WorkbenchViewMenuTab(
                intent: _FocusTestTabIntent('cmd'),
                label: 'Command',
              ),
              WorkbenchMenuCheckbox(
                intent: ToggleBottomPanelIntent(),
                label: 'Panel',
                checked: true,
                shortcut: SingleActivator(
                  LogicalKeyboardKey.keyJ,
                  control: true,
                ),
              ),
              WorkbenchMenuSubmenu(
                label: 'Appearance',
                children: [
                  WorkbenchViewMenuTab(
                    intent: _FocusTestTabIntent('zen'),
                    label: 'Zen Mode',
                  ),
                ],
              ),
            ],
            child: SizedBox(width: 400, height: 200),
          ),
        ),
      );
    }

    double labelInset(WidgetTester tester, Type rowType, String label) {
      // The nearest row: the strip's own SubmenuButton also encloses it.
      final row = find.widgetWithText(rowType, label).first;
      return tester.getTopLeft(find.text(label)).dx -
          tester.getTopLeft(row).dx;
    }

    testWidgets('every row sets its label after the shared gutter', (
      tester,
    ) async {
      await tester.pumpWidget(buildRowsHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      const gutter = WorkbenchLayoutConstants.menuGutterWidth;
      expect(gutter, 26);
      expect(labelInset(tester, MenuItemButton, 'Command'), gutter);
      expect(labelInset(tester, MenuItemButton, 'Panel'), gutter);
      expect(labelInset(tester, SubmenuButton, 'Appearance'), gutter);
    });

    testWidgets('the check mark centres in the gutter at the menu font size', (
      tester,
    ) async {
      await tester.pumpWidget(buildRowsHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(MenuItemButton, 'Panel');
      final check = checkMarkIn(row);
      expect(
        tester.widget<Icon>(check).size,
        WorkbenchLayoutConstants.menuCheckIconSize,
      );
      expect(
        tester.getCenter(check).dx - tester.getTopLeft(row).dx,
        WorkbenchLayoutConstants.menuGutterWidth / 2,
      );
    });

    testWidgets('the keybinding sits one gutter in from the row end', (
      tester,
    ) async {
      await tester.pumpWidget(buildRowsHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(MenuItemButton, 'Panel');
      final keybinding = find.descendant(
        of: row,
        matching: find.text('Ctrl+J'),
      );
      expect(
        tester.getTopRight(row).dx - tester.getTopRight(keybinding).dx,
        WorkbenchLayoutConstants.menuGutterWidth,
      );
    });

    double keybindingOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text('Ctrl+J'), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    testWidgets('the keybinding dims to 0.7 and lifts under the pointer', (
      tester,
    ) async {
      await tester.pumpWidget(buildRowsHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(keybindingOpacity(tester), 0.7);

      final pointer = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(pointer.removePointer);
      await pointer.addPointer(location: Offset.zero);
      await pointer.moveTo(tester.getCenter(find.text('Panel')));
      await tester.pumpAndSettle();
      // `.action-menu-item:hover .keybinding { opacity: unset }`.
      expect(keybindingOpacity(tester), 1);
    });

    testWidgets('a disabled row dims its keybinding to 0.4', (tester) async {
      await tester.pumpWidget(buildRowsHarness(panelEnabled: false));
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(keybindingOpacity(tester), 0.4);
    });

    testWidgets('the submenu chevron ends at upstream inset', (tester) async {
      await tester.pumpWidget(buildRowsHarness());
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(SubmenuButton, 'Appearance').first;
      final chevron = find.descendant(
        of: row,
        matching: find.byIcon(Codicons.chevronRight),
      );
      expect(
        tester.getTopRight(row).dx - tester.getTopRight(chevron).dx,
        closeTo(WorkbenchLayoutConstants.menuSubmenuIndicatorEndInset, 0.01),
      );
    });
  });

  group('WorkbenchShortcuts', () {
    Widget buildShell({
      required List<Object> invocations,
      Map<ShortcutActivator, Intent>? extraShortcuts,
    }) {
      return wrapWithTheme(
        Actions(
          actions: <Type, Action<Intent>>{
            ToggleBottomPanelIntent: CallbackAction<ToggleBottomPanelIntent>(
              onInvoke: (intent) {
                invocations.add(intent);
                return null;
              },
            ),
          },
          child: WorkbenchShortcuts(
            extraShortcuts: extraShortcuts,
            child: const SizedBox(width: 100, height: 100),
          ),
        ),
      );
    }

    testWidgets('Cmd+J dispatches ToggleBottomPanelIntent', (tester) async {
      final invocations = <Object>[];
      await tester.pumpWidget(buildShell(invocations: invocations));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pump();
      expect(invocations, hasLength(greaterThanOrEqualTo(1)));
      expect(invocations.first, isA<ToggleBottomPanelIntent>());
    });

    testWidgets('Ctrl+J dispatches ToggleBottomPanelIntent', (tester) async {
      final invocations = <Object>[];
      await tester.pumpWidget(buildShell(invocations: invocations));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(invocations, hasLength(greaterThanOrEqualTo(1)));
      expect(invocations.first, isA<ToggleBottomPanelIntent>());
    });

    testWidgets('extraShortcuts merge into the default map', (tester) async {
      final invocations = <Object>[];
      await tester.pumpWidget(
        buildShell(
          invocations: invocations,
          extraShortcuts: const {
            SingleActivator(LogicalKeyboardKey.keyK, control: true):
                ToggleBottomPanelIntent(),
          },
        ),
      );
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(invocations, hasLength(greaterThanOrEqualTo(1)));
    });
  });

  group('WorkbenchMenuBar enable state (in-window)', () {
    testWidgets(
      'menu item renders disabled when host action reports disabled',
      (tester) async {
        final invocations = <Object>[];
        final enabledAction = _ToggleEnabledAction(enabled: false);
        addTearDown(enabledAction.dispose);
        await tester.pumpWidget(
          wrapWithTheme(
            Actions(
              actions: <Type, Action<Intent>>{
                ToggleBottomPanelIntent: enabledAction,
                _FocusTestTabIntent: CallbackAction<_FocusTestTabIntent>(
                  onInvoke: (intent) {
                    invocations.add(intent.id);
                    return null;
                  },
                ),
              },
              child: const WorkbenchMenuBar(
                useNativeMenuBar: false,
                entries: [
                  WorkbenchViewMenuTab(
                    intent: ToggleBottomPanelIntent(),
                    label: 'Panel',
                  ),
                ],
                child: SizedBox(width: 400, height: 200),
              ),
            ),
          ),
        );
        await tester.tap(find.text('View'));
        await tester.pumpAndSettle();
        final item = tester.widget<MenuItemButton>(
          find.widgetWithText(MenuItemButton, 'Panel'),
        );
        expect(item.onPressed, isNull);
      },
    );

    testWidgets(
      'menu item re-enables live when host action notifies listeners',
      (tester) async {
        final enabledAction = _ToggleEnabledAction(enabled: false);
        addTearDown(enabledAction.dispose);
        await tester.pumpWidget(
          wrapWithTheme(
            Actions(
              actions: <Type, Action<Intent>>{
                ToggleBottomPanelIntent: enabledAction,
              },
              child: const WorkbenchMenuBar(
                useNativeMenuBar: false,
                entries: [
                  WorkbenchViewMenuTab(
                    intent: ToggleBottomPanelIntent(),
                    label: 'Panel',
                  ),
                ],
                child: SizedBox(width: 400, height: 200),
              ),
            ),
          ),
        );
        await tester.tap(find.text('View'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<MenuItemButton>(
                find.widgetWithText(MenuItemButton, 'Panel'),
              )
              .onPressed,
          isNull,
        );

        enabledAction.setEnabled(true);
        await tester.pump();
        expect(
          tester
              .widget<MenuItemButton>(
                find.widgetWithText(MenuItemButton, 'Panel'),
              )
              .onPressed,
          isNotNull,
        );
      },
    );
  });
}

/// Host-style `Action` whose `isActionEnabled` is under test control
/// and who forwards changes via [notifyActionListeners].
class _ToggleEnabledAction extends Action<ToggleBottomPanelIntent> {
  _ToggleEnabledAction({required this._enabled});

  bool _enabled;

  @override
  bool isEnabled(ToggleBottomPanelIntent intent) => _enabled;

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    notifyActionListeners();
  }

  @override
  Object? invoke(ToggleBottomPanelIntent intent) => null;

  void dispose() {}
}
