import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/src/composite_bar_overflow.dart';
import 'package:workbench_shell/workbench_shell.dart';

import 'test_theme.dart';

List<String> _visible(
  int count, {
  String? active,
  double limit = 100,
  double size = 10,
  double overflow = 10,
}) => compositeBarVisibleItems<String>(
  items: [for (var i = 0; i < count; i++) '$i'],
  active: active,
  sizeOf: (_) => size,
  limit: limit,
  overflowActionSize: overflow,
);

const _itemCount = 20;
const _badgedIndex = 18;

List<ActivityBarItem> _items() => [
  for (var i = 0; i < _itemCount; i++)
    ActivityBarItem(
      id: 'c$i',
      label: 'Item $i',
      icon: Codicons.files,
      sortOrder: i.toDouble(),
      badge: i == _badgedIndex ? const WorkbenchBadge.number(5) : null,
    ),
];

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

Widget _app({String? initial, bool modernUI = true}) => MaterialApp(
  theme: ThemeData.dark().copyWith(extensions: [testWorkbenchTheme]),
  home: WorkbenchLayout(
    activityBarItems: _items(),
    initialViewContainerId: initial,
    editor: const SizedBox(),
    containerBuilder: _spec,
    bottomPanel: const SizedBox(),
    statusBar: const SizedBox(height: 22),
    initialModernUI: modernUI,
  ),
);

void main() {
  group('compositeBarVisibleItems (compositeBar.ts)', () {
    test('shows every item when all fit, with no overflow slot', () {
      expect(_visible(10), [for (var i = 0; i < 10; i++) '$i']);
    });

    test('reserves the overflow slot when items do not fit', () {
      // 12 items of 10 in 100: ten fit, then the overflow item takes one.
      expect(_visible(12), [for (var i = 0; i < 9; i++) '$i']);
    });

    test('keeps an overflowing active item, dropping the one before it', () {
      expect(_visible(12, active: '11'), [
        for (var i = 0; i < 8; i++) '$i',
        '11',
      ]);
    });

    test('an active item that fits stays in place', () {
      expect(_visible(12, active: '2'), [for (var i = 0; i < 9; i++) '$i']);
    });

    test('a bar too small for anything shows nothing', () {
      expect(_visible(3, limit: 5), isEmpty);
    });
  });

  group('activity bar overflow (§spec:activity-bar-overflow)', () {
    for (final modernUI in [true, false]) {
      testWidgets('items that do not fit move into Additional Views, and the '
          'active item stays (modernUI: $modernUI)', (tester) async {
        await tester.pumpWidget(_app(initial: 'c15', modernUI: modernUI));
        expect(find.byTooltip('Additional Views'), findsOneWidget);
        expect(find.byTooltip('Item 0'), findsOneWidget);
        expect(find.byTooltip('Item 15'), findsOneWidget);
        expect(find.byTooltip('Item 14'), findsNothing);
        expect(find.byTooltip('Item 19'), findsNothing);
      });
    }

    testWidgets('the menu lists overflowing items in bar order with a number '
        'badge suffix, and choosing one activates it', (tester) async {
      await tester.pumpWidget(_app(initial: 'c0'));
      await tester.tap(find.byTooltip('Additional Views'));
      await tester.pumpAndSettle();

      final entries = tester
          .widgetList<RadioMenuButton<bool>>(find.byType(RadioMenuButton<bool>))
          .toList();
      expect(entries, isNotEmpty);
      final labels = [for (final e in entries) ((e.child! as Text).data!)];
      expect(labels.last, 'Item 19');
      expect(labels, contains('Item $_badgedIndex (5)'));
      final numbers = [
        for (final l in labels)
          int.parse(RegExp(r'Item (\d+)').firstMatch(l)!.group(1)!),
      ];
      expect(numbers, orderedEquals([...numbers]..sort()));
      // None of them is the active item, so no radio mark is set.
      expect(entries.every((e) => e.groupValue != e.value), isTrue);

      await tester.tap(find.text('Item $_badgedIndex (5)'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Item $_badgedIndex - 5'), findsOneWidget);
      expect(find.text('body-c$_badgedIndex'), findsOneWidget);
    });

    testWidgets('no overflow item appears when every item fits', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: [testWorkbenchTheme]),
          home: WorkbenchLayout(
            activityBarItems: _items().sublist(0, 3),
            editor: const SizedBox(),
            containerBuilder: _spec,
            bottomPanel: const SizedBox(),
            statusBar: const SizedBox(height: 22),
          ),
        ),
      );
      expect(find.byTooltip('Additional Views'), findsNothing);
    });
  });

  group('panel tab overflow (§spec:activity-bar-overflow)', () {
    Widget panel(double width, {String? initial}) => wrapWithTheme(
      Center(
        child: SizedBox(
          width: width,
          height: 300,
          child: WorkbenchTabbedPanel(
            initialTabId: initial,
            tabs: [
              for (var i = 0; i < 8; i++)
                WorkbenchPanelTab(
                  id: 't$i',
                  label: 'Panel Tab $i',
                  workbenchBadge: i == 6
                      ? const WorkbenchBadge.number(3)
                      : null,
                  contentBuilder: (_) => Text('content-t$i'),
                ),
            ],
            onTogglePanel: () {},
          ),
        ),
      ),
    );

    testWidgets('tabs that do not fit move into Additional Views', (
      tester,
    ) async {
      await tester.pumpWidget(panel(600, initial: 't5'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Additional Views'), findsOneWidget);
      expect(find.text('Panel Tab 0'), findsOneWidget);
      // The active tab stays on the strip.
      expect(find.text('Panel Tab 5'), findsOneWidget);
      expect(find.text('Panel Tab 7'), findsNothing);

      await tester.tap(find.byTooltip('Additional Views'));
      await tester.pumpAndSettle();
      expect(find.text('Panel Tab 6 (3)'), findsOneWidget);
      await tester.tap(find.text('Panel Tab 7'));
      await tester.pumpAndSettle();
      expect(find.text('content-t7'), findsOneWidget);
    });

    testWidgets('a wide strip shows every tab and no overflow item', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(3000, 600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(panel(2000));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Additional Views'), findsNothing);
      expect(find.text('Panel Tab 7'), findsOneWidget);
    });
  });
}
