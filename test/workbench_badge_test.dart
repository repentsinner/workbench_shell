import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

final _theme = testWorkbenchTheme.copyWith(
  activityBarBadgeBackground: const Color(0xFF0000AA),
  activityBarBadgeForeground: const Color(0xFFEEEEEE),
  panelTitleBadgeBackground: const Color(0xFF00AA00),
  panelTitleBadgeForeground: const Color(0xFF111111),
  activityWarningBadgeBackground: const Color(0xFFAAAA00),
  activityWarningBadgeForeground: const Color(0xFF222222),
  activityErrorBadgeBackground: const Color(0xFFAA0000),
  activityErrorBadgeForeground: const Color(0xFF333333),
);

WorkbenchViewContainerSpec _spec(String id) => WorkbenchViewContainerSpec(
  mergeSingleView: true,
  views: [
    WorkbenchViewDescriptor(
      id: id,
      title: id,
      bodyBuilder: (_) => Text('body-$id'),
    ),
  ],
);

Widget _app(
  List<ActivityBarItem> items, {
  bool modernUI = true,
  WorkbenchSidebarPosition? position,
}) => MaterialApp(
  theme: ThemeData.dark().copyWith(extensions: [_theme]),
  home: WorkbenchLayout(
    activityBarItems: items,
    editor: const SizedBox(),
    containerBuilder: _spec,
    bottomPanel: const SizedBox(),
    statusBar: const SizedBox(height: 22),
    initialModernUI: modernUI,
    sidebarPosition: position,
    onSidebarPositionChanged: position == null ? null : (_) {},
  ),
);

List<ActivityBarItem> _items(WorkbenchBadge? badge) => [
  const ActivityBarItem(
    id: 'explorer',
    label: 'Explorer',
    icon: Codicons.files,
  ),
  ActivityBarItem(
    id: 'scm',
    label: 'Source Control',
    icon: Codicons.sourceControl,
    badge: badge,
  ),
];

/// The badge pill: the decorated box painted in [color].
Finder _pill(Color color) => find.byWidgetPredicate((w) {
  if (w is! Container) return false;
  final d = w.decoration;
  return d is BoxDecoration && d.color == color;
});

void main() {
  group('WorkbenchNumberBadge.label (compositeBarActions.ts)', () {
    test('shows the number up to 999', () {
      expect(const WorkbenchNumberBadge(5).label, '5');
      expect(const WorkbenchNumberBadge(999).label, '999');
    });

    test('renders thousands, flooring with "+" when not exact', () {
      expect(const WorkbenchNumberBadge(1000).label, '1K');
      expect(const WorkbenchNumberBadge(1200).label, '1K+');
      expect(const WorkbenchNumberBadge(2000).label, '2K');
      expect(const WorkbenchNumberBadge(12345).label, '12K+');
    });

    test('a number of 0 or less shows nothing', () {
      expect(const WorkbenchNumberBadge(0).isVisible, isFalse);
      expect(const WorkbenchNumberBadge(-1).isVisible, isFalse);
      expect(const WorkbenchNumberBadge(1).isVisible, isTrue);
    });

    test('severity badges carry the upstream glyphs', () {
      const warning = WorkbenchBadge.warning();
      const error = WorkbenchBadge.error();
      expect(warning, isA<WorkbenchIconBadge>());
      expect((warning as WorkbenchIconBadge).icon, Codicons.warning);
      expect(warning.severity, WorkbenchBadgeSeverity.warning);
      expect((error as WorkbenchIconBadge).icon, Codicons.error);
      expect(error.severity, WorkbenchBadgeSeverity.error);
    });

    test('the deprecated PanelTabBadge is a number badge', () {
      // ignore: deprecated_member_use_from_same_package
      const legacy = PanelTabBadge(count: 3);
      expect(legacy, isA<WorkbenchNumberBadge>());
      expect(legacy.value, 3);
      expect(legacy.count, 3);
    });
  });

  group('activity bar badges (§spec:activity-bar-badges)', () {
    testWidgets('a number badge shows at the item top-right in the activity '
        'bar badge colours', (tester) async {
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.number(5))));
      expect(find.text('5'), findsOneWidget);
      final pill = _pill(_theme.activityBarBadgeBackground);
      expect(pill, findsOneWidget);
      final text = tester.widget<Text>(find.text('5')).style!;
      expect(text.color, _theme.activityBarBadgeForeground);
      expect(text.fontSize, WorkbenchLayoutConstants.activityBarBadgeFontSize);
      expect(text.fontWeight, FontWeight.w600);

      // Modern UI: `activityBar.css` places the badge 18px down and 3px in
      // from the item's 36px box.
      final cell = tester.getRect(
        find
            .ancestor(
              of: find.byIcon(Codicons.sourceControl),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is SizedBox &&
                    w.height == WorkbenchLayoutConstants.activityBarItemHeight,
              ),
            )
            .first,
      );
      final rect = tester.getRect(pill);
      expect(
        rect.top - cell.top,
        WorkbenchLayoutConstants.modernActivityBarBadgeTop,
      );
      expect(
        cell.right - rect.right,
        WorkbenchLayoutConstants.modernActivityBarBadgeRight,
      );
      expect(rect.height, WorkbenchLayoutConstants.compositeBarBadgeSize);
    });

    testWidgets('the base bar places the badge at 24px down, 8px in', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_items(const WorkbenchBadge.number(5)), modernUI: false),
      );
      final cell = tester.getRect(
        find
            .ancestor(
              of: find.byIcon(Codicons.sourceControl),
              matching: find.byType(Container),
            )
            .first,
      );
      final rect = tester.getRect(_pill(_theme.activityBarBadgeBackground));
      expect(rect.top - cell.top, WorkbenchLayoutConstants.activityBarBadgeTop);
      expect(
        cell.right - rect.right,
        WorkbenchLayoutConstants.activityBarBadgeRight,
      );
    });

    testWidgets('1200 renders as 1K+ and 0 hides the badge', (tester) async {
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.number(1200))));
      expect(find.text('1K+'), findsOneWidget);
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.number(0))));
      expect(_pill(_theme.activityBarBadgeBackground), findsNothing);
    });

    testWidgets('the badge value reaches the tooltip and semantics label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          _items(
            const WorkbenchBadge.number(3, description: '3 pending changes'),
          ),
        ),
      );
      expect(
        find.byTooltip('Source Control - 3 pending changes'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Source Control - 3 pending changes')),
        findsWidgets,
      );

      // Without a description the count itself reaches the tooltip.
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.number(7))));
      expect(find.byTooltip('Source Control - 7'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('warning and error icon badges take their severity colours', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.warning())));
      expect(_pill(_theme.activityWarningBadgeBackground), findsOneWidget);
      final glyph = tester.widget<Icon>(find.byIcon(Codicons.warning));
      expect(glyph.color, _theme.activityWarningBadgeForeground);
      expect(glyph.size, WorkbenchLayoutConstants.activityBarBadgeIconSize);

      await tester.pumpWidget(_app(_items(const WorkbenchBadge.error())));
      expect(_pill(_theme.activityErrorBadgeBackground), findsOneWidget);

      // An icon badge with no severity keeps the part colours.
      await tester.pumpWidget(
        _app(_items(const WorkbenchBadge.icon(Codicons.check))),
      );
      expect(_pill(_theme.activityBarBadgeBackground), findsOneWidget);
    });

    testWidgets('a progress badge appears after 300ms and holds 300ms', (
      tester,
    ) async {
      final progress = _pill(_theme.activityBarBadgeBackground);
      await tester.pumpWidget(_app(_items(null)));
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.progress())));
      expect(progress, findsNothing);
      await tester.pump(const Duration(milliseconds: 299));
      expect(progress, findsNothing);
      await tester.pump(const Duration(milliseconds: 2));
      expect(progress, findsOneWidget);
      expect(
        tester.getSize(progress),
        const Size.square(WorkbenchLayoutConstants.compositeBarBadgeSize),
      );

      // Cleared 100ms after showing: it holds until 300ms have passed.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_app(_items(null)));
      expect(progress, findsOneWidget);
      // Shown at 300ms, so the hold runs out at 600ms.
      await tester.pump(const Duration(milliseconds: 190));
      expect(progress, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 20));
      expect(progress, findsNothing);
    });

    testWidgets('a short task never shows the progress badge', (tester) async {
      await tester.pumpWidget(_app(_items(null)));
      await tester.pumpWidget(_app(_items(const WorkbenchBadge.progress())));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_app(_items(null)));
      await tester.pump(const Duration(seconds: 1));
      expect(_pill(_theme.activityBarBadgeBackground), findsNothing);
    });
  });

  group('panel tab badges (§spec:activity-bar-badges)', () {
    Widget panel(WorkbenchBadge? badge, {bool modernUI = true}) =>
        wrapWithTheme(
          SizedBox(
            width: 600,
            height: 300,
            child: WorkbenchTabbedPanel(
              tabs: [
                WorkbenchPanelTab(
                  id: 'problems',
                  label: 'Problems',
                  workbenchBadge: badge,
                  contentBuilder: (_) => const SizedBox(),
                ),
              ],
              onTogglePanel: () {},
            ),
          ),
          theme: _theme,
          modernUI: modernUI,
        );

    testWidgets('a number badge sits inline after the label in the panel '
        'title badge colours', (tester) async {
      await tester.pumpWidget(panel(const WorkbenchBadge.number(1200)));
      expect(find.text('1K+'), findsOneWidget);
      final pill = _pill(_theme.panelTitleBadgeBackground);
      expect(pill, findsOneWidget);
      final rect = tester.getRect(pill);
      expect(rect.height, WorkbenchLayoutConstants.compositeBarBadgeSize);
      expect(
        rect.width,
        greaterThanOrEqualTo(WorkbenchLayoutConstants.compositeBarBadgeSize),
      );
      final label = tester.getRect(find.text('Problems'));
      expect(rect.left - label.right, WorkbenchLayoutConstants.panelBadgeGap);
      final text = tester.widget<Text>(find.text('1K+')).style!;
      expect(text.color, _theme.panelTitleBadgeForeground);
      expect(text.fontSize, WorkbenchLayoutConstants.panelBadgeFontSize);
    });

    testWidgets('an error badge takes the error colours on a panel tab', (
      tester,
    ) async {
      await tester.pumpWidget(panel(const WorkbenchBadge.error()));
      expect(_pill(_theme.activityErrorBadgeBackground), findsOneWidget);
      expect(
        tester.widget<Icon>(find.byIcon(Codicons.error)).size,
        WorkbenchLayoutConstants.panelBadgeFontSize,
      );
    });

    testWidgets('the badge value reaches the tab tooltip', (tester) async {
      await tester.pumpWidget(
        panel(const WorkbenchBadge.number(4, description: '4 problems')),
      );
      expect(find.byTooltip('Problems - 4 problems'), findsOneWidget);
    });
  });

  group('badge colour tokens', () {
    WorkbenchTheme parse(String type, Map<String, String> colors) =>
        WorkbenchTheme.fromVscodeColorMap(
          VscodeColorMap(
            name: 'X',
            baseType: type,
            colors: colors.map(
              (k, v) => MapEntry(
                k,
                Color(int.parse('FF${v.substring(1)}', radix: 16)),
              ),
            ),
          ),
        );

    test('activityBarBadge.* registers #007ACC on white', () {
      final t = parse('vs-dark', {});
      expect(t.activityBarBadgeBackground, const Color(0xFF007ACC));
      expect(t.activityBarBadgeForeground, const Color(0xFFFFFFFF));
    });

    test('panelTitleBadge.* falls back to activityBarBadge.*', () {
      final t = parse('vs-dark', {
        'activityBarBadge.background': '#123456',
        'activityBarBadge.foreground': '#654321',
      });
      expect(t.panelTitleBadgeBackground, const Color(0xFF123456));
      expect(t.panelTitleBadgeForeground, const Color(0xFF654321));
      final own = parse('vs-dark', {'panelTitleBadge.background': '#ABCDEF'});
      expect(own.panelTitleBadgeBackground, const Color(0xFFABCDEF));
    });

    test('severity badges take miscColors.ts defaults per theme type', () {
      final dark = parse('vs-dark', {});
      expect(dark.activityWarningBadgeBackground, const Color(0xFFB27C00));
      expect(dark.activityWarningBadgeForeground, const Color(0xFFFFFFFF));
      expect(dark.activityErrorBadgeBackground, const Color(0xFFF14C4C));
      expect(dark.activityErrorBadgeForeground, const Color(0xFF333333));
      final light = parse('vs', {});
      expect(light.activityErrorBadgeBackground, const Color(0xFFE51400));
      expect(light.activityErrorBadgeForeground, const Color(0xFFFFFFFF));
    });

    test('copyWith, lerp and equality carry the tokens', () {
      final base = parse('vs-dark', {});
      const red = Color(0xFFFF0000);
      for (final changed in [
        base.copyWith(activityBarBadgeBackground: red),
        base.copyWith(activityBarBadgeForeground: red),
        base.copyWith(panelTitleBadgeBackground: red),
        base.copyWith(panelTitleBadgeForeground: red),
        base.copyWith(activityWarningBadgeBackground: red),
        base.copyWith(activityWarningBadgeForeground: red),
        base.copyWith(activityErrorBadgeBackground: red),
        base.copyWith(activityErrorBadgeForeground: red),
      ]) {
        expect(changed, isNot(base));
        expect(changed.hashCode, isNot(base.hashCode));
        expect(base.lerp(changed, 1), changed);
      }
    });
  });
}
