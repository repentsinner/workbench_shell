import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/workbench_hover.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

/// Two hover targets side by side, abutting, so the pointer moves from one
/// straight into the other — the neighbouring-items case §spec:hovers names.
Widget _pair({bool modernUI = true, bool frostedGlass = true}) {
  return wrapWithTheme(
    modernUI: modernUI,
    frostedGlass: frostedGlass,
    const Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          WorkbenchHover(
            message: 'First',
            child: SizedBox(key: Key('a'), width: 40, height: 40),
          ),
          WorkbenchHover(
            message: 'Second',
            child: SizedBox(key: Key('b'), width: 40, height: 40),
          ),
        ],
      ),
    ),
  );
}

Future<TestGesture> _hover(WidgetTester tester, Finder target) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(target));
  await tester.pump();
  return gesture;
}

/// The hover's visible box, found from its label.
BoxDecoration _decorationOf(WidgetTester tester, String message) {
  final box = tester.widget<DecoratedBox>(
    find
        .ancestor(of: find.text(message), matching: find.byType(DecoratedBox))
        .first,
  );
  return box.decoration as BoxDecoration;
}

/// Runs out the hover delay and then the fade in, across separate frames so
/// the fade's ticker starts before it is measured.
Future<void> _settleShown(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(WorkbenchLayoutConstants.hoverFadeInDuration);
}

double _opacityOf(WidgetTester tester, String message) {
  final fade = tester.widget<Opacity>(
    find.ancestor(of: find.text(message), matching: find.byType(Opacity)).first,
  );
  return fade.opacity;
}

void main() {
  group('WorkbenchHover delay (§spec:hovers)', () {
    test('follows workbench.hover.delay per platform', () {
      // workbench.contribution.ts: `isMacintosh ? 1500 : 500`.
      expect(
        WorkbenchLayoutConstants.hoverDelayFor(TargetPlatform.macOS),
        const Duration(milliseconds: 1500),
      );
      for (final platform in [
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.android,
      ]) {
        expect(
          WorkbenchLayoutConstants.hoverDelayFor(platform),
          const Duration(milliseconds: 500),
        );
      }
    });

    testWidgets('shows after 500ms off macOS', (tester) async {
      await tester.pumpWidget(_pair());
      await _hover(tester, find.byKey(const Key('a')));
      await tester.pump(const Duration(milliseconds: 499));
      expect(find.text('First'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
    });

    testWidgets('shows after 1500ms on macOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await tester.pumpWidget(_pair());
        await _hover(tester, find.byKey(const Key('a')));
        await tester.pump(const Duration(milliseconds: 1499));
        expect(find.text('First'), findsNothing);
        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump();
        expect(find.text('First'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('moving to a neighbour while one shows skips the delay', (
      tester,
    ) async {
      await tester.pumpWidget(_pair());
      final gesture = await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);
      expect(find.text('First'), findsOneWidget);

      await gesture.moveTo(tester.getCenter(find.byKey(const Key('b'))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Second'), findsOneWidget);
      expect(_opacityOf(tester, 'Second'), 1.0);
    });

    testWidgets('the outgoing hover vanishes at once', (tester) async {
      await tester.pumpWidget(_pair());
      final gesture = await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);

      await gesture.moveTo(const Offset(1, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // Still mounted through the instant window, but no longer visible.
      if (find.text('First').evaluate().isNotEmpty) {
        expect(_opacityOf(tester, 'First'), 0.0);
      }
    });

    testWidgets('re-entering within 200ms of a hide skips the delay', (
      tester,
    ) async {
      await tester.pumpWidget(_pair());
      final gesture = await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);

      await gesture.moveTo(const Offset(1, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await gesture.moveTo(tester.getCenter(find.byKey(const Key('b'))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Second'), findsOneWidget);
      expect(_opacityOf(tester, 'Second'), 1.0);
    });

    testWidgets('after the 200ms window the full delay applies again', (
      tester,
    ) async {
      await tester.pumpWidget(_pair());
      final gesture = await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);

      await gesture.moveTo(const Offset(1, 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(find.byKey(const Key('b'))));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Second'), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('Second'), findsOneWidget);
    });

    testWidgets('carries its message to semantics', (tester) async {
      await tester.pumpWidget(_pair());
      expect(
        tester.getSemantics(find.byKey(const Key('a'))),
        matchesSemantics(tooltip: 'First'),
      );
    });
  });

  group('WorkbenchHover appearance (§spec:hovers)', () {
    testWidgets('paints the editorHoverWidget tokens', (tester) async {
      // Solid: frosted glass translucents the fill (§spec:frosted-glass).
      await tester.pumpWidget(_pair(frostedGlass: false));
      await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);

      final theme = testWorkbenchTheme;
      final decoration = _decorationOf(tester, 'First');
      expect(decoration.color, theme.editorHoverBackground);
      final border = decoration.border! as Border;
      expect(border.top.color, theme.editorHoverBorder);
      expect(border.top.width, WorkbenchLayoutConstants.strokeThickness);
      final text = tester.widget<Text>(find.text('First'));
      expect(text.style?.color, theme.editorHoverForeground);
      expect(text.style?.fontSize, WorkbenchLayoutConstants.hoverFontSize);
    });

    testWidgets('rounds at 8px under Modern UI', (tester) async {
      // roundedCorners.css: `.modern-ui .monaco-hover` takes
      // cornerRadius.large.
      await tester.pumpWidget(_pair());
      await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);
      expect(
        _decorationOf(tester, 'First').borderRadius,
        const BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.cornerRadiusLarge),
        ),
      );
    });

    testWidgets('rounds at 5px off Modern UI', (tester) async {
      // hover.css: `.monaco-hover.workbench-hover { border-radius: 5px }`.
      await tester.pumpWidget(_pair(modernUI: false));
      await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);
      expect(
        _decorationOf(tester, 'First').borderRadius,
        const BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.hoverRadius),
        ),
      );
    });

    testWidgets('sits above its target by default', (tester) async {
      await tester.pumpWidget(_pair());
      await _hover(tester, find.byKey(const Key('a')));
      await _settleShown(tester);
      final target = tester.getRect(find.byKey(const Key('a')));
      final hover = tester.getRect(
        find
            .ancestor(
              of: find.text('First'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(hover.bottom, moreOrLessEquals(target.top));
      expect(hover.left, moreOrLessEquals(target.left));
    });

    testWidgets('sits beside its target when placed right', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const Center(
            child: WorkbenchHover(
              message: 'Side',
              position: WorkbenchHoverPosition.right,
              child: SizedBox(key: Key('s'), width: 40, height: 40),
            ),
          ),
        ),
      );
      await _hover(tester, find.byKey(const Key('s')));
      await _settleShown(tester);
      final target = tester.getRect(find.byKey(const Key('s')));
      final hover = tester.getRect(
        find
            .ancestor(
              of: find.text('Side'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(hover.left, moreOrLessEquals(target.right));
      expect(hover.center.dy, moreOrLessEquals(target.center.dy));
    });
  });
}
