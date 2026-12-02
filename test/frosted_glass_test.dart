import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/workbench_hover.dart';
import 'package:workbench_shell/src/workbench_surface_treatment.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

/// The blur `frostedGlass.css` applies: `backdrop-filter: blur(12px)`.
final ui.ImageFilter _canonBlur = ui.ImageFilter.blur(
  sigmaX: WorkbenchLayoutConstants.frostedGlassBlurSigma,
  sigmaY: WorkbenchLayoutConstants.frostedGlassBlurSigma,
);

Color _glass(Color solid) => solid.withValues(
  alpha: solid.a * WorkbenchLayoutConstants.frostedGlassOpacity,
);

class _Probe extends StatelessWidget {
  final ValueSetter<bool> onBuild;
  const _Probe(this.onBuild);

  @override
  Widget build(BuildContext context) {
    onBuild(WorkbenchSurfaceTreatment.frostedGlassOf(context));
    return const SizedBox.shrink();
  }
}

Future<bool> _frostedUnder(
  WidgetTester tester, {
  bool modernUI = true,
  bool frostedGlass = true,
  bool reduceTransparency = false,
  bool highContrast = false,
}) async {
  late bool frosted;
  await tester.pumpWidget(
    wrapWithTheme(
      _Probe((value) => frosted = value),
      modernUI: modernUI,
      frostedGlass: frostedGlass,
      reduceTransparency: reduceTransparency,
      highContrast: highContrast,
    ),
  );
  return frosted;
}

Future<void> _showHover(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(find.byKey(const Key('target'))));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(WorkbenchLayoutConstants.hoverFadeInDuration);
}

Widget _hoverApp({bool modernUI = true, bool reduceTransparency = false}) =>
    wrapWithTheme(
      modernUI: modernUI,
      reduceTransparency: reduceTransparency,
      const Center(
        child: WorkbenchHover(
          message: 'Glass',
          child: SizedBox(key: Key('target'), width: 40, height: 40),
        ),
      ),
    );

void main() {
  group('frosted glass switch (§spec:frosted-glass)', () {
    testWidgets('is on by default under Modern UI', (tester) async {
      expect(await _frostedUnder(tester), isTrue);
    });

    testWidgets('is off without Modern UI', (tester) async {
      expect(await _frostedUnder(tester, modernUI: false), isFalse);
    });

    testWidgets('is off when the host turns it off', (tester) async {
      expect(await _frostedUnder(tester, frostedGlass: false), isFalse);
    });

    testWidgets('is off when the host reports reduced transparency', (
      tester,
    ) async {
      expect(await _frostedUnder(tester, reduceTransparency: true), isFalse);
    });

    testWidgets('is off in high contrast', (tester) async {
      expect(await _frostedUnder(tester, highContrast: true), isFalse);
    });

    test('takes upstream opacity and blur', () {
      // layoutService.ts: ModernUIFrostedGlassOpacity.Default = 80;
      // frostedGlass.css: backdrop-filter: blur(12px).
      expect(WorkbenchLayoutConstants.frostedGlassOpacity, 0.8);
      expect(WorkbenchLayoutConstants.frostedGlassBlurSigma, 12.0);
    });
  });

  group('frosted hover (§spec:frosted-glass)', () {
    testWidgets('blurs the workbench behind an 80% hover fill', (tester) async {
      await _showHover(tester, _hoverApp());
      final filter = tester.widget<BackdropFilter>(
        find.ancestor(
          of: find.text('Glass'),
          matching: find.byType(BackdropFilter),
        ),
      );
      expect(filter.filter, _canonBlur);
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Glass'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (box.decoration as BoxDecoration).color,
        _glass(testWorkbenchTheme.editorHoverBackground),
      );
    });

    for (final (label, modernUI, reduce) in [
      ('without Modern UI', false, false),
      ('with reduced transparency', true, true),
    ]) {
      testWidgets('stays solid $label', (tester) async {
        await _showHover(
          tester,
          _hoverApp(modernUI: modernUI, reduceTransparency: reduce),
        );
        expect(
          find.ancestor(
            of: find.text('Glass'),
            matching: find.byType(BackdropFilter),
          ),
          findsNothing,
        );
        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text('Glass'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(
          (box.decoration as BoxDecoration).color,
          testWorkbenchTheme.editorHoverBackground,
        );
      });
    }
  });

  group('frosted menus (§spec:frosted-glass)', () {
    Widget menuApp({bool frostedGlass = true}) => wrapWithTheme(
      frostedGlass: frostedGlass,
      Center(
        child: WorkbenchSplitButton(
          label: 'Commit',
          onPressed: () {},
          actions: const [
            WorkbenchViewMenuTab(intent: DoNothingIntent(), label: 'Stash'),
          ],
        ),
      ),
    );

    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byIcon(Codicons.chevronDown));
      await tester.pumpAndSettle();
    }

    testWidgets('blur behind an 80% menu panel', (tester) async {
      await tester.pumpWidget(menuApp());
      await openMenu(tester);
      expect(
        popupPanelOf(tester, 'Stash').color,
        _glass(testWorkbenchTheme.menuBackground),
      );
      final filter = tester.widget<BackdropFilter>(
        find.descendant(
          of: find.byWidget(popupPanelOf(tester, 'Stash')),
          matching: find.byType(BackdropFilter),
        ),
      );
      expect(filter.filter, _canonBlur);
    });

    testWidgets('stay solid with frosted glass off', (tester) async {
      await tester.pumpWidget(menuApp(frostedGlass: false));
      await openMenu(tester);
      expect(
        popupPanelOf(tester, 'Stash').color,
        testWorkbenchTheme.menuBackground,
      );
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });

  group('frosted notification toasts (§spec:frosted-glass)', () {
    Widget toastApp(NotificationService service, {bool modernUI = true}) =>
        wrapWithTheme(modernUI: modernUI, NotificationHost(service: service));

    testWidgets('blur behind an 80% card fill', (tester) async {
      final service = NotificationService()
        ..show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(toastApp(service));
      await tester.pump();
      expect(
        find.ancestor(
          of: find.text('Saved.'),
          matching: find.byWidgetPredicate(
            (w) => w is BackdropFilter && w.filter == _canonBlur,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.text('Saved.'),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                (w.decoration as BoxDecoration).color ==
                    _glass(testWorkbenchTheme.notificationBackground),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('stay solid without Modern UI', (tester) async {
      final service = NotificationService()
        ..show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(toastApp(service, modernUI: false));
      await tester.pump();
      expect(
        find.ancestor(
          of: find.text('Saved.'),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
    });
  });
}
