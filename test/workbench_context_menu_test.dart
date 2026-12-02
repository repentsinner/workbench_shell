import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/workbench_context_menu.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

class _HostIntent extends Intent {
  const _HostIntent();
}

/// A region around a focusable target, positioned away from the origin so
/// the anchor maths has an offset to get wrong.
Widget _region({
  required List<WorkbenchMenuEntry> entries,
  FocusNode? focusNode,
  Map<Type, Action<Intent>> actions = const {},
}) {
  return wrapWithTheme(
    Actions(
      actions: actions,
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 100, top: 50),
          child: WorkbenchContextMenuRegion(
            entries: entries,
            child: Focus(
              focusNode: focusNode,
              child: const SizedBox(
                key: ValueKey('target'),
                width: 120,
                height: 30,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The popup panel holding [label]: the nearest canvas [Material] above it,
/// past the row's own button material.
Finder _panel(String label) => find
    .ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) => w is Material && w.type == MaterialType.canvas,
      ),
    )
    .first;

Future<void> _secondaryClick(WidgetTester tester, Offset at) async {
  await tester.tapAt(at, buttons: kSecondaryButton);
  await tester.pumpAndSettle();
}

void main() {
  group('Context menu presenter (§spec:context-menus)', () {
    testWidgets('a secondary click opens the entries just below the pointer', (
      tester,
    ) async {
      await tester.pumpWidget(
        _region(
          entries: [
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() {}),
              label: 'First',
            ),
          ],
        ),
      );
      expect(find.text('First'), findsNothing);

      const pointer = Offset(140, 60);
      await _secondaryClick(tester, pointer);

      expect(find.text('First'), findsOneWidget);
      // Upstream treats the pointer as a 2px block: the panel's top-left sits
      // at the pointer's x and 2px below it.
      final panel = tester.getTopLeft(_panel('First'));
      expect(panel.dx, pointer.dx);
      expect(
        panel.dy,
        pointer.dy + WorkbenchLayoutConstants.contextMenuPointerAnchorSize,
      );
    });

    testWidgets('a primary click opens nothing', (tester) async {
      await tester.pumpWidget(
        _region(
          entries: [
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() {}),
              label: 'First',
            ),
          ],
        ),
      );
      await tester.tapAt(const Offset(140, 60));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
    });

    testWidgets('no entries open no menu', (tester) async {
      await tester.pumpWidget(_region(entries: const []));
      await _secondaryClick(tester, const Offset(140, 60));
      expect(find.byType(MenuItemButton), findsNothing);
    });

    for (final (name, keys) in [
      ('the context-menu key', [LogicalKeyboardKey.contextMenu]),
      ('Shift+F10', [LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.f10]),
    ]) {
      testWidgets('$name opens the menu below the focused element', (
        tester,
      ) async {
        final node = FocusNode();
        addTearDown(node.dispose);
        await tester.pumpWidget(
          _region(
            focusNode: node,
            entries: [
              WorkbenchViewMenuTab(
                intent: ShellMenuCommandIntent(() {}),
                label: 'First',
              ),
            ],
          ),
        );
        node.requestFocus();
        await tester.pump();

        for (final key in keys) {
          await tester.sendKeyDownEvent(key);
        }
        for (final key in keys.reversed) {
          await tester.sendKeyUpEvent(key);
        }
        await tester.pumpAndSettle();

        expect(find.text('First'), findsOneWidget);
        final panel = tester.getTopLeft(_panel('First'));
        final target = tester.getBottomLeft(
          find.byKey(const ValueKey('target')),
        );
        expect(panel, target);
      });
    }

    testWidgets('the keys open nothing while focus is outside the region', (
      tester,
    ) async {
      await tester.pumpWidget(
        _region(
          entries: [
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() {}),
              label: 'First',
            ),
          ],
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
    });

    testWidgets('a host entry dispatches its intent and closes the menu', (
      tester,
    ) async {
      var invoked = 0;
      await tester.pumpWidget(
        _region(
          actions: {
            _HostIntent: CallbackAction<_HostIntent>(
              onInvoke: (_) => invoked++,
            ),
          },
          entries: const [
            WorkbenchViewMenuTab(intent: _HostIntent(), label: 'Host'),
          ],
        ),
      );
      await _secondaryClick(tester, const Offset(140, 60));
      await tester.tap(find.text('Host'));
      await tester.pumpAndSettle();
      expect(invoked, 1);
      expect(find.text('Host'), findsNothing);
    });

    testWidgets('a built-in entry runs its command, and a disabled one '
        'renders disabled', (tester) async {
      var ran = 0;
      await tester.pumpWidget(
        _region(
          entries: [
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() => ran++),
              label: 'On',
            ),
            const WorkbenchMenuSeparator(),
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() => ran++, enabled: false),
              label: 'Off',
            ),
          ],
        ),
      );
      await _secondaryClick(tester, const Offset(140, 60));
      final off = tester.widget<MenuItemButton>(
        find.ancestor(
          of: find.text('Off'),
          matching: find.byType(MenuItemButton),
        ),
      );
      expect(off.onPressed, isNull);
      expect(find.byType(Divider), findsOneWidget);

      await tester.tap(find.text('On'));
      await tester.pumpAndSettle();
      expect(ran, 1);
    });

    testWidgets('the menu paints the menu.* tokens', (tester) async {
      await tester.pumpWidget(
        _region(
          entries: [
            WorkbenchViewMenuTab(
              intent: ShellMenuCommandIntent(() {}),
              label: 'First',
            ),
          ],
        ),
      );
      await _secondaryClick(tester, const Offset(140, 60));
      final panel = tester.widget<Material>(_panel('First'));
      expect(panel.color, testWorkbenchTheme.menuBackground);
    });
  });
}
