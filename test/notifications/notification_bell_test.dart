// Widget tests for the status bar bell and Do Not Disturb
// (SPEC §spec:notification-bell), after VS Code's `notificationsStatus.ts`
// and the notification filter in `notifications.ts` at 1.148.0.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

import '../test_theme.dart';

const double _statusBar = 22;

/// A host around a bottom-aligned status bar holding one host item.
Future<void> _pump(WidgetTester tester, NotificationService service) async {
  await tester.binding.setSurfaceSize(const Size(1000, 600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    wrapWithTheme(
      NotificationHost(
        service: service,
        bottomInset: _statusBar,
        child: const Align(
          alignment: Alignment.bottomCenter,
          child: WorkbenchStatusBar(
            trailing: [WorkbenchStatusBarItem(label: 'Host item')],
          ),
        ),
      ),
    ),
  );
}

Finder get _bar => find.byType(WorkbenchStatusBar);

Finder _inBar(Finder matching) => find.descendant(of: _bar, matching: matching);

/// The bell's glyph, whichever of the four it shows.
IconData? _bellIcon(WidgetTester tester) {
  for (final icon in [
    Codicons.bell,
    Codicons.bellDot,
    Codicons.bellSlash,
    Codicons.bellSlashDot,
  ]) {
    if (_inBar(find.byIcon(icon)).evaluate().isNotEmpty) return icon;
  }
  return null;
}

Future<void> _tapBell(WidgetTester tester) async {
  await tester.tap(_inBar(find.byIcon(_bellIcon(tester)!)));
  await tester.pump();
  await tester.pump();
}

void main() {
  group('Status bar bell', () {
    testWidgets('renders only under a NotificationHost', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const WorkbenchStatusBar(
            trailing: [WorkbenchStatusBarItem(label: 'Host item')],
          ),
        ),
      );
      expect(_bellIcon(tester), isNull);
    });

    testWidgets('is the trailing-most item and shows no count', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pump(tester, service);
      final bell = tester.getRect(_inBar(find.byIcon(Codicons.bellDot)));
      final host = tester.getRect(_inBar(find.text('Host item')));
      expect(bell.left, greaterThan(host.right));
      expect(_inBar(find.text('1')), findsNothing);
    });

    testWidgets('reads bell, then bellDot on an unseen arrival, back to bell '
        'once the center opens', (tester) async {
      final service = NotificationService();
      await _pump(tester, service);
      expect(_bellIcon(tester), Codicons.bell);
      expect(find.byTooltip('No Notifications'), findsOneWidget);

      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pump();
      expect(_bellIcon(tester), Codicons.bellDot);
      expect(find.byTooltip('1 New Notification'), findsOneWidget);

      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pump();
      expect(find.byTooltip('2 New Notifications'), findsOneWidget);

      await _tapBell(tester);
      expect(service.isCenterVisible, isTrue);
      expect(_bellIcon(tester), Codicons.bell);
      expect(find.byTooltip('Hide Notifications'), findsWidgets);

      await _tapBell(tester);
      expect(service.isCenterVisible, isFalse);
      expect(find.byTooltip('No New Notifications'), findsOneWidget);
    });

    testWidgets('active progress shows the dot and the in-progress count once '
        'no toast shows', (tester) async {
      final service = NotificationService();
      await _pump(tester, service);
      service.showProgress(message: 'Running');
      await tester.pump();
      // The progress toast shows, so only the unseen count speaks.
      expect(find.byTooltip('1 New Notification'), findsOneWidget);

      // Opening and closing the center clears the toast and the unseen
      // count; the running progress still lights the dot.
      service.showCenter();
      await tester.pump();
      service.hideCenter();
      await tester.pump();
      expect(_bellIcon(tester), Codicons.bellDot);
      expect(
        find.byTooltip('No New Notifications (1 in progress)'),
        findsOneWidget,
      );

      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pump();
      service.showCenter();
      await tester.pump();
      service.hideCenter();
      await tester.pump();
      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pump();
      // B's toast times out; with no toast showing, the progress counts.
      await tester.pump(WorkbenchLayoutConstants.notificationToastTimeoutInfo);
      await tester.pump();
      expect(
        find.byTooltip('1 New Notification (1 in progress)'),
        findsOneWidget,
      );
    });

    testWidgets('reads bellSlash and bellSlashDot under Do Not Disturb', (
      tester,
    ) async {
      final service = NotificationService(initialDoNotDisturb: true);
      await _pump(tester, service);
      expect(_bellIcon(tester), Codicons.bellSlash);
      expect(find.byTooltip('Do Not Disturb Mode is Enabled'), findsOneWidget);
      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pump();
      expect(_bellIcon(tester), Codicons.bellSlashDot);
    });
  });

  group('Do Not Disturb', () {
    testWidgets('only errors toast', (tester) async {
      final service = NotificationService(initialDoNotDisturb: true);
      await _pump(tester, service);
      service.show(severity: NotificationSeverity.info, message: 'Quiet');
      service.show(severity: NotificationSeverity.error, message: 'Loud');
      await tester.pump();
      expect(find.text('Quiet'), findsNothing);
      expect(find.text('Loud'), findsOneWidget);
      expect(service.notifications, hasLength(2));
    });

    testWidgets('turning it on removes every toast', (tester) async {
      final service = NotificationService();
      await _pump(tester, service);
      service.show(severity: NotificationSeverity.error, message: 'Shown');
      await tester.pump();
      expect(find.text('Shown'), findsOneWidget);
      service.doNotDisturb = true;
      await tester.pump();
      expect(find.text('Shown'), findsNothing);
    });

    testWidgets('the center header toggles it', (tester) async {
      final commits = <bool>[];
      final service = NotificationService(onDoNotDisturbChanged: commits.add);
      service.show(severity: NotificationSeverity.info, message: 'A');
      await _pump(tester, service);
      service.showCenter();
      await tester.pump();
      await tester.pump();
      expect(find.byIcon(Codicons.bellSlash), findsOneWidget);
      await tester.tap(find.byTooltip('Enable Do Not Disturb Mode'));
      await tester.pump();
      expect(commits, [true]);
      // Upstream hides the center when the error filter turns on.
      expect(service.isCenterVisible, isFalse);
      service.showCenter();
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byTooltip('Disable Do Not Disturb Mode'));
      await tester.pump();
      expect(commits, [true, false]);
    });
  });
}
