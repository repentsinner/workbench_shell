// Widget tests for the notification center panel
// (SPEC §spec:notification-center-panel), after VS Code's
// `notificationsCenter.ts`, `notificationsViewer.ts` and
// `notificationsCommands.ts` at 1.148.0.

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

import '../test_theme.dart';

const Size _window = Size(1000, 800);
const double _statusBar = 22;

Future<void> _pumpHost(
  WidgetTester tester,
  NotificationService service, {
  bool modernUI = false,
  Size size = _window,
  Widget? child,
  WorkbenchTheme? theme,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    wrapWithTheme(
      NotificationHost(
        service: service,
        bottomInset: _statusBar,
        child: child ?? const SizedBox.expand(),
      ),
      modernUI: modernUI,
      theme: theme,
    ),
  );
}

/// Open the center and run the frame that focuses its first row. Pumps
/// rather than settles: an indeterminate progress bar never settles.
Future<void> _open(WidgetTester tester, NotificationService service) async {
  service.showCenter();
  await tester.pump();
  await tester.pump();
}

Finder get _center => find.byKey(const ValueKey('notification-center'));

Finder _rowOf(String message) => find
    .ancestor(
      of: find.text(message),
      matching: find.byKey(const ValueKey('notification-center-row')),
    )
    .first;

Finder _tooltip(String message) => find.byTooltip(message);

void main() {
  group('Notification center visibility', () {
    testWidgets('is hidden until the service opens it', (tester) async {
      final service = NotificationService();
      await _pumpHost(tester, service);
      expect(_center, findsNothing);
      await _open(tester, service);
      expect(_center, findsOneWidget);
      service.hideCenter();
      await tester.pumpAndSettle();
      expect(_center, findsNothing);
    });

    testWidgets('removing the last notification hides it', (tester) async {
      final service = NotificationService();
      final id = service.show(
        severity: NotificationSeverity.info,
        message: 'Only',
      );
      await _pumpHost(tester, service);
      await _open(tester, service);
      service.dismiss(id);
      await tester.pumpAndSettle();
      expect(_center, findsNothing);
    });
  });

  group('Notification center geometry', () {
    for (final (modernUI, inset) in [(false, 7.0), (true, 8.0)]) {
      testWidgets('sits ${inset}px from the right and above the status bar '
          '(modernUI: $modernUI)', (tester) async {
        // notificationsCenter.css right: 7px; bottom: 29px (22 + 7).
        // notificationsDialogs.css: 8px right, 36px over a 28px bar.
        final service = NotificationService();
        service.show(severity: NotificationSeverity.info, message: 'A');
        await _pumpHost(tester, service, modernUI: modernUI);
        await _open(tester, service);
        final rect = tester.getRect(_center);
        expect(rect.right, _window.width - inset);
        expect(rect.bottom, _window.height - _statusBar - inset);
        expect(rect.width, WorkbenchLayoutConstants.notificationCardWidth);
      });
    }

    testWidgets('caps the list at 400px', (tester) async {
      // notificationsCenter.ts MAX_DIMENSIONS = (450, 400), applied to the
      // list beneath the 35px header.
      final service = NotificationService();
      for (var i = 0; i < 20; i++) {
        service.show(severity: NotificationSeverity.info, message: 'N$i');
      }
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(
        tester.getSize(_center).height,
        lessThanOrEqualTo(
          WorkbenchLayoutConstants.notificationCenterHeaderHeight +
              WorkbenchLayoutConstants.notificationCenterMaxHeight +
              2,
        ),
      );
    });

    testWidgets('narrows and shortens to fit a small window', (tester) async {
      // layout(): width less 2 * 8; height less the header, status bar and
      // 2 * 12.
      final service = NotificationService();
      for (var i = 0; i < 20; i++) {
        service.show(severity: NotificationSeverity.info, message: 'N$i');
      }
      await _pumpHost(tester, service, size: const Size(300, 300));
      await _open(tester, service);
      final size = tester.getSize(_center);
      expect(size.width, 300 - 16);
      expect(size.height, lessThanOrEqualTo(300 - _statusBar - 24 + 2));
    });

    for (final (modernUI, height) in [(false, 42.0), (true, 34.0)]) {
      testWidgets('a collapsed row is ${height}px (modernUI: $modernUI)', (
        tester,
      ) async {
        // notificationsViewer.ts DEFAULT / COMPACT_NOTIFICATION_ROW_HEIGHT.
        final service = NotificationService();
        service.show(severity: NotificationSeverity.info, message: 'Row');
        await _pumpHost(tester, service, modernUI: modernUI);
        await _open(tester, service);
        expect(tester.getSize(_rowOf('Row')).height, height);
      });
    }
  });

  group('Notification center header', () {
    testWidgets('reads NOTIFICATIONS, or NO NEW NOTIFICATIONS when empty', (
      tester,
    ) async {
      final service = NotificationService();
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.text('NO NEW NOTIFICATIONS'), findsOneWidget);
      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pumpAndSettle();
      expect(find.text('NOTIFICATIONS'), findsOneWidget);
    });

    testWidgets('capitalizes the title under Modern UI', (tester) async {
      // fontRamp.css swaps the header's uppercase for capitalize.
      final service = NotificationService();
      await _pumpHost(tester, service, modernUI: true);
      await _open(tester, service);
      expect(find.text('No New Notifications'), findsOneWidget);
    });

    testWidgets('is 35px tall and paints the header tokens', (tester) async {
      final theme = testWorkbenchTheme.copyWith(
        notificationCenterHeaderBackground: const Color(0xFF123456),
        notificationCenterHeaderForeground: const Color(0xFF654321),
        notificationCenterBorder: const Color(0xFFABCDEF),
      );
      final service = NotificationService();
      await _pumpHost(tester, service, theme: theme);
      await _open(tester, service);
      final header = find.byKey(const ValueKey('notification-center-header'));
      expect(
        tester.getSize(header).height,
        WorkbenchLayoutConstants.notificationCenterHeaderHeight,
      );
      expect(tester.widget<ColoredBox>(header).color, const Color(0xFF123456));
      final title = tester.widget<Text>(find.text('NO NEW NOTIFICATIONS'));
      expect(title.style?.color, const Color(0xFF654321));
      final border = tester.widget<DecoratedBox>(
        find.descendant(of: _center, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        ((border.decoration as BoxDecoration).border! as Border).top.color,
        const Color(0xFFABCDEF),
      );
    });

    testWidgets('Clear All is disabled when empty or when every notification '
        'has active progress', (tester) async {
      final service = NotificationService();
      await _pumpHost(tester, service);
      await _open(tester, service);
      IconButton clearAll() => tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Codicons.clearAll),
          matching: find.byType(IconButton),
        ),
      );
      expect(clearAll().onPressed, isNull);
      service.showProgress(message: 'Running');
      await tester.pump();
      expect(clearAll().onPressed, isNull);
      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pump();
      expect(clearAll().onPressed, isNotNull);
    });

    testWidgets('Clear All closes all but active progress and hides the '
        'center', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.showProgress(message: 'Running');
      await _pumpHost(tester, service);
      await _open(tester, service);
      await tester.tap(_tooltip('Clear All Notifications'));
      await tester.pumpAndSettle();
      expect(service.notifications.map((n) => n.message), ['Running']);
      expect(_center, findsNothing);
    });

    testWidgets('Hide closes the center', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);
      await tester.tap(_tooltip('Hide Notifications'));
      await tester.pumpAndSettle();
      expect(_center, findsNothing);
      expect(service.notifications, hasLength(1));
    });
  });

  group('Notification center rows', () {
    testWidgets('lists every notification, newest first', (tester) async {
      final service = NotificationService();
      for (final m in ['A', 'B', 'C']) {
        service.show(severity: NotificationSeverity.info, message: m);
      }
      await _pumpHost(tester, service);
      await _open(tester, service);
      final ys = [
        for (final m in ['C', 'B', 'A']) tester.getTopLeft(find.text(m)).dy,
      ];
      expect(ys[0] < ys[1] && ys[1] < ys[2], isTrue);
    });

    testWidgets('leads with the severity codicon', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.error, message: 'E');
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(
        find.descendant(of: _rowOf('E'), matching: find.byIcon(Codicons.error)),
        findsOneWidget,
      );
    });

    testWidgets('shows the close action on hover and closes the '
        'notification', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      await _pumpHost(tester, service);
      await _open(tester, service);
      // Opening focuses the first row, which reveals every row's toolbar
      // (`.monaco-list:focus-within`); drop focus to test hover alone.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump();
      final close = find.descendant(
        of: _rowOf('A'),
        matching: find.byTooltip('Clear Notification'),
      );
      expect(close, findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(_rowOf('A')));
      await tester.pump();
      expect(close, findsOneWidget);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(service.notifications.map((n) => n.message), ['B']);
    });

    testWidgets('active progress has no close action', (tester) async {
      final service = NotificationService();
      service.showProgress(message: 'Running');
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.byTooltip('Clear Notification'), findsNothing);
    });

    testWidgets('a row with a source expands to show it and collapses back', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'A',
        source: 'Git',
      );
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.text('Source: Git'), findsNothing);
      await tester.tap(find.byTooltip('Expand Notification'));
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsOneWidget);
      expect(
        tester.getSize(_rowOf('A')).height,
        2 * WorkbenchLayoutConstants.notificationRowHeight,
      );
      await tester.tap(find.byTooltip('Collapse Notification'));
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsNothing);
    });

    testWidgets('a row without a source or overflow has no expand action', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Short');
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.byTooltip('Expand Notification'), findsNothing);
    });

    testWidgets('a row with primary actions stays expanded with its buttons, '
        'the first prominent', (tester) async {
      var ran = '';
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'A',
        actions: [
          NotificationAction(label: 'Yes', onInvoke: () => ran = 'Yes'),
          NotificationAction(label: 'No', onInvoke: () => ran = 'No'),
        ],
      );
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      expect(find.byTooltip('Collapse Notification'), findsNothing);
      Color fillOf(String label) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(label), matching: find.byType(Material))
                .first,
          )
          .color!;
      expect(fillOf('Yes'), testWorkbenchTheme.buttonBackground);
      expect(fillOf('No'), testWorkbenchTheme.buttonSecondaryBackground);
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(ran, 'No');
      expect(service.notifications, isEmpty);
    });

    testWidgets('secondary actions sit behind More Actions... and leave the '
        'notification open', (tester) async {
      var ran = false;
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'A',
        secondaryActions: [
          NotificationAction(label: 'Configure', onInvoke: () => ran = true),
        ],
      );
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(find.text('Configure'), findsNothing);
      await tester.tap(find.byTooltip('More Actions...'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configure'));
      await tester.pumpAndSettle();
      expect(ran, isTrue);
      // The row toolbar's action runner runs the action and no more.
      expect(service.notifications, hasLength(1));
    });
  });

  group('Notification center keyboard', () {
    testWidgets('opening focuses the first row; Escape hides the center', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pumpHost(tester, service);
      await _open(tester, service);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'notification center row',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_center, findsNothing);
    });

    testWidgets('Delete closes the focused notification', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      await _pumpHost(tester, service);
      await _open(tester, service);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(service.notifications.map((n) => n.message), ['A']);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Cmd+Backspace closes the focused notification on macOS', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pumpHost(tester, service);
      await _open(tester, service);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(service.notifications, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Right expands, Left collapses, Space and Enter toggle', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'A',
        source: 'Git',
      );
      await _pumpHost(tester, service);
      await _open(tester, service);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Source: Git'), findsNothing);
    });
  });

  group('Notification center intents', () {
    late BuildContext inner;
    Widget probe() => Builder(
      builder: (context) {
        inner = context;
        return const SizedBox.expand();
      },
    );

    testWidgets('show, hide and toggle drive the center', (tester) async {
      final service = NotificationService();
      await _pumpHost(tester, service, child: probe());
      Actions.invoke(inner, const ShowNotificationsCenterIntent());
      expect(service.isCenterVisible, isTrue);
      Actions.invoke(inner, const HideNotificationsCenterIntent());
      expect(service.isCenterVisible, isFalse);
      Actions.invoke(inner, const ToggleNotificationsCenterIntent());
      expect(service.isCenterVisible, isTrue);
      Actions.invoke(inner, const ToggleNotificationsCenterIntent());
      expect(service.isCenterVisible, isFalse);
    });

    testWidgets('clear all closes every notification without active progress', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pumpHost(tester, service, child: probe());
      Actions.invoke(inner, const ClearAllNotificationsIntent());
      expect(service.notifications, isEmpty);
    });
  });
}
