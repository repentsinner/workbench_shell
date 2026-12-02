import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/theming/scrollbar_style.dart';
import 'package:workbench_shell/src/workbench_scroll_region.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

Widget _boundedPane({bool modernUI = true}) => wrapWithTheme(
  modernUI: modernUI,
  const SizedBox(
    height: 200,
    child: WorkbenchViewPane.inContainer(
      title: 'Tall',
      collapsible: false,
      boundedBody: true,
      child: SizedBox(height: 2000, child: Text('body')),
    ),
  ),
);

Finder get _shadow => find.byKey(WorkbenchScrollRegion.shadowKey);

void main() {
  final theme = testWorkbenchTheme;

  group('workbenchScrollbarTheme (§spec:scrollbars)', () {
    test('is 10px and square off Modern UI', () {
      // scrollableElement.ts: DEFAULT_SCROLLBAR_SIZE = 10.
      final data = workbenchScrollbarTheme(theme, modernUI: false);
      expect(data.thickness?.resolve({}), 10);
      expect(data.radius, Radius.zero);
    });

    test('is 8px and rounds at the controls tier under Modern UI', () {
      // modernUI.contribution.ts: MODERN_UI_SCROLLBAR_SIZE = 8;
      // roundedCorners.css: `.modern-ui ... .slider` takes
      // cornerRadius.small.
      final data = workbenchScrollbarTheme(theme, modernUI: true);
      expect(data.thickness?.resolve({}), 8);
      expect(
        data.radius,
        const Radius.circular(WorkbenchLayoutConstants.cornerRadiusSmall),
      );
    });

    test('keeps one thickness when hovered or dragged', () {
      final data = workbenchScrollbarTheme(theme, modernUI: true);
      expect(data.thickness?.resolve({WidgetState.hovered}), 8);
      expect(data.thickness?.resolve({WidgetState.dragged}), 8);
    });

    test('resolves the slider colours by state', () {
      final data = workbenchScrollbarTheme(theme, modernUI: true);
      expect(data.thumbColor?.resolve({}), theme.scrollbarSliderBackground);
      expect(
        data.thumbColor?.resolve({WidgetState.hovered}),
        theme.scrollbarSliderHoverBackground,
      );
      expect(
        data.thumbColor?.resolve({WidgetState.hovered, WidgetState.dragged}),
        theme.scrollbarSliderActiveBackground,
      );
    });

    test('runs the slider edge to edge with upstream minimum length', () {
      // scrollbarState.ts: MINIMUM_SLIDER_SIZE = 20.
      final data = workbenchScrollbarTheme(theme, modernUI: true);
      expect(data.crossAxisMargin, 0);
      expect(data.mainAxisMargin, 0);
      expect(data.minThumbLength, 20);
      expect(data.trackVisibility?.resolve({}), isFalse);
    });

    test('host scrollbars take it through applyWorkbenchChrome', () {
      final composed = applyWorkbenchChrome(ThemeData.dark(), theme);
      final expected = workbenchScrollbarTheme(theme, modernUI: true);
      expect(composed.scrollbarTheme, expected);
    });
  });

  group('pane body scrollbar (§spec:scrollbars)', () {
    for (final modernUI in [true, false]) {
      testWidgets('takes the shell scrollbar theme, modernUI: $modernUI', (
        tester,
      ) async {
        await tester.pumpWidget(_boundedPane(modernUI: modernUI));
        final scrollbar = find.descendant(
          of: find.byType(WorkbenchScrollRegion),
          matching: find.byType(Scrollbar),
        );
        expect(scrollbar, findsOneWidget);
        final data = ScrollbarTheme.of(tester.element(scrollbar));
        expect(data, workbenchScrollbarTheme(theme, modernUI: modernUI));
      });
    }

    testWidgets('draws scrollbar.shadow only once scrolled', (tester) async {
      await tester.pumpWidget(_boundedPane());
      expect(_shadow, findsNothing);

      await tester.drag(
        find.byType(WorkbenchScrollRegion),
        const Offset(0, -100),
      );
      await tester.pump();
      expect(_shadow, findsOneWidget);
      final box = tester.widget<DecoratedBox>(_shadow);
      final gradient =
          (box.decoration as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors.first, theme.scrollbarShadow);
      expect(
        tester.getSize(_shadow).height,
        WorkbenchLayoutConstants.scrollbarShadowHeight,
      );
      expect(
        tester.getTopLeft(_shadow).dy,
        tester.getTopLeft(find.byType(WorkbenchScrollRegion)).dy,
      );

      await tester.drag(
        find.byType(WorkbenchScrollRegion),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();
      expect(_shadow, findsNothing);
    });
  });

  group('menu scrollbars (§spec:scrollbars)', () {
    testWidgets('shell menus carry the scrollbar theme', (tester) async {
      late ThemeData data;
      await tester.pumpWidget(
        wrapWithTheme(
          modernUI: false,
          Builder(
            builder: (context) {
              data = workbenchMenuThemeData(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(
        data.scrollbarTheme,
        workbenchScrollbarTheme(theme, modernUI: false),
      );
    });
  });
}
