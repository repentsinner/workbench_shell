// Widget tests for the NotificationHost overlay (SPEC §spec:notification-center).

// The deprecated severities stay covered until they are removed.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workbench_shell/workbench_shell.dart';

import '../test_theme.dart';

Widget _host(NotificationService service, {Widget? child, bool modernUI = true}) {
  return wrapWithTheme(
    NotificationHost(service: service, child: child),
    modernUI: modernUI,
  );
}

/// The card's own rounded box — the `DecoratedBox` filled with
/// `notificationBackground` above [text].
BoxDecoration _cardDecoration(WidgetTester tester, String text) =>
    tester
            .widget<DecoratedBox>(
              find
                  .ancestor(
                    of: find.text(text),
                    matching: find.byWidgetPredicate((w) {
                      if (w is! DecoratedBox) return false;
                      final decoration = w.decoration;
                      return decoration is BoxDecoration &&
                          decoration.color ==
                              testWorkbenchTheme.notificationBackground;
                    }),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  group('NotificationHost rendering', () {
    testWidgets('shows nothing when the service has no notifications', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      expect(find.text('Clear All'), findsNothing);
      // No card text either.
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('renders a single card for a single info notification', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.text('Saved.'), findsOneWidget);
      // Single card, no Clear All control.
      expect(find.text('Clear All'), findsNothing);
    });

    testWidgets('rounds the card at the card tier and its buttons at the '
        'controls tier', (tester) async {
      // `notificationsDialogs.css` takes the toast to `cornerRadius.large` —
      // the radius a workbench part takes — while the controls inside keep
      // `cornerRadius.small` (§spec:modern-ui-surfaces).
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'Saved.',
        actions: [NotificationAction(label: 'Undo', onInvoke: () {})],
      );
      await tester.pumpWidget(_host(service));
      await tester.pump();

      expect(
        _cardDecoration(tester, 'Saved.').borderRadius,
        WorkbenchLayoutConstants.outerRadius,
      );
      expect(
        tester
            .widget<ClipRRect>(
              find
                  .ancestor(
                    of: find.text('Saved.'),
                    matching: find.byType(ClipRRect),
                  )
                  .first,
            )
            .borderRadius,
        WorkbenchLayoutConstants.outerRadius,
      );
      expect(
        tester
            .widget<InkWell>(
              find
                  .ancestor(of: find.text('Undo'), matching: find.byType(InkWell))
                  .first,
            )
            .borderRadius,
        WorkbenchLayoutConstants.controlsRadius,
      );
    });

    testWidgets('rounds the card at the controls tier with the treatment off', (
      tester,
    ) async {
      // Base VS Code's `notificationsToasts.css` rounds the toast at
      // `cornerRadius.small` (§spec:modern-ui-surfaces).
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(_host(service, modernUI: false));
      await tester.pump();

      expect(
        _cardDecoration(tester, 'Saved.').borderRadius,
        WorkbenchLayoutConstants.controlsRadius,
      );
    });

    testWidgets('renders Clear All when at least two cards exist', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.text('Clear All'), findsOneWidget);
    });

    testWidgets('renders newest at the top of the stack', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'oldest');
      service.show(severity: NotificationSeverity.info, message: 'middle');
      service.show(severity: NotificationSeverity.info, message: 'newest');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      final oldest = tester.getCenter(find.text('oldest'));
      final newest = tester.getCenter(find.text('newest'));
      expect(newest.dy, lessThan(oldest.dy));
    });

    testWidgets('a silent notification renders no toast', (tester) async {
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'Quiet',
        priority: NotificationPriority.silent,
      );
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.text('Quiet'), findsNothing);
      expect(service.notifications, hasLength(1));
    });

    testWidgets('Clear All dismisses every notification', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.warning, message: 'B');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(service.notifications, hasLength(2));

      await tester.tap(find.text('Clear All'));
      await tester.pump();
      expect(service.notifications, isEmpty);
    });

    testWidgets('card wraps content in a Material so message Text inherits a '
        'DefaultTextStyle even without a host Material ancestor', (
      tester,
    ) async {
      // Production mounts the host inside an Overlay-style chain
      // (WorkbenchMenuBar > NotificationHost > WorkbenchLayout) with
      // no Material above the card. Without an in-card Material the
      // message Text renders with the debug "missing default text
      // style" yellow double-underline. Deliberately omit Scaffold
      // here so the regression surfaces if the wrapper is removed.
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Theme(
            data: ThemeData.dark().copyWith(extensions: [testWorkbenchTheme]),
            child: NotificationHost(service: service),
          ),
        ),
      );
      await tester.pump();
      final textFinder = find.text('Saved.');
      expect(textFinder, findsOneWidget);
      expect(
        find.ancestor(of: textFinder, matching: find.byType(Material)),
        findsAtLeast(1),
      );
    });

    testWidgets('bottomInset reserves space at the bottom so cards float above '
        'the configured offset (e.g. a workbench status bar)', (tester) async {
      const inset = 25.0;
      const surfaceHeight = 600.0;
      await tester.binding.setSurfaceSize(const Size(800, surfaceHeight));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(extensions: [testWorkbenchTheme]),
          home: Scaffold(
            body: NotificationHost(service: service, bottomInset: inset),
          ),
        ),
      );
      await tester.pump();

      final cardBottom = tester.getBottomLeft(find.text('Saved.')).dy;
      // The card's text bottom must sit at least `inset` pixels above
      // the surface bottom; any value greater than `surfaceHeight -
      // inset` means the card has eaten into the reserved region.
      expect(cardBottom, lessThanOrEqualTo(surfaceHeight - inset));
    });
  });

  group('NotificationHost auto-dismiss', () {
    testWidgets('info notification self-dismisses after 6 seconds', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(service.notifications, hasLength(1));

      // Wait 5s — still visible.
      await tester.pump(const Duration(seconds: 5));
      expect(service.notifications, hasLength(1));

      // Wait the remaining ~1.2s — the timer fires, the dismiss is
      // scheduled at animation priority, then the rebuild lands.
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      expect(service.notifications, isEmpty);
    });

    testWidgets('error notification persists indefinitely', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.error, message: 'Bad');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.pump(const Duration(seconds: 30));
      expect(service.notifications, hasLength(1));
    });

    testWidgets('warning notification persists indefinitely', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.warning, message: 'Hmm');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.pump(const Duration(seconds: 30));
      expect(service.notifications, hasLength(1));
    });

    testWidgets('hover pauses the auto-dismiss timer', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Hold me');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      // Move pointer onto the card.
      final card = tester.getCenter(find.text('Hold me'));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: const Offset(0, 0));
      await gesture.moveTo(card);
      await tester.pump();

      // Wait well past the 6 s budget. The card stays.
      await tester.pump(const Duration(seconds: 10));
      expect(service.notifications, hasLength(1));

      // Leave the card — the timer resumes.
      await gesture.moveTo(const Offset(0, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 7));
      await tester.pump();
      expect(service.notifications, isEmpty);

      await gesture.removePointer();
    });

    testWidgets('losing window focus pauses the timer', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Bg');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      // Background the app.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();

      // Wait well past the budget.
      await tester.pump(const Duration(seconds: 10));
      expect(service.notifications, hasLength(1));

      // Refocus.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 7));
      await tester.pump();
      expect(service.notifications, isEmpty);
    });
  });

  group('NotificationHost actions', () {
    testWidgets('action callback fires and the card dismisses in the same '
        'frame', (tester) async {
      final service = NotificationService();
      var invoked = 0;
      service.show(
        severity: NotificationSeverity.info,
        message: 'Confirm?',
        actions: [NotificationAction(label: 'Undo', onInvoke: () => invoked++)],
      );
      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.tap(find.text('Undo'));
      await tester.pump();

      expect(invoked, 1);
      expect(service.notifications, isEmpty);
    });

    testWidgets('a keepOpen action leaves the notification open', (
      tester,
    ) async {
      final service = NotificationService();
      var invoked = 0;
      service.show(
        severity: NotificationSeverity.info,
        message: 'Confirm?',
        actions: [
          NotificationAction(
            label: 'Peek',
            keepOpen: true,
            onInvoke: () => invoked++,
          ),
        ],
      );
      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.tap(find.text('Peek'));
      await tester.pump();

      expect(invoked, 1);
      expect(service.notifications, hasLength(1));
    });
  });

  group('NotificationHost overflow', () {
    testWidgets('shows +N more when more than five cards exist', (
      tester,
    ) async {
      final service = NotificationService();
      for (var i = 0; i < 7; i++) {
        service.show(severity: NotificationSeverity.info, message: 'Card $i');
      }
      await tester.pumpWidget(_host(service));
      await tester.pump();
      // Two cards overflow.
      expect(find.text('+2 more'), findsOneWidget);
      // The five newest cards (2–6) are visible.
      expect(find.text('Card 6'), findsOneWidget);
      expect(find.text('Card 2'), findsOneWidget);
      // The two oldest are hidden until the summary is expanded.
      expect(find.text('Card 0'), findsNothing);
      expect(find.text('Card 1'), findsNothing);
    });

    testWidgets('tapping the summary expands overflow into a scrollable list', (
      tester,
    ) async {
      final service = NotificationService();
      for (var i = 0; i < 7; i++) {
        service.show(severity: NotificationSeverity.info, message: 'Card $i');
      }
      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.tap(find.text('+2 more'));
      await tester.pump();

      // The previously-hidden cards appear.
      expect(find.text('Card 0'), findsOneWidget);
      expect(find.text('Card 1'), findsOneWidget);
    });

    testWidgets(
      'persistent cards stay visible and push transients into overflow',
      (tester) async {
        final service = NotificationService();
        // Warning + two infos + three more infos → 6 total, persistent
        // warning must stay visible.
        service.show(
          severity: NotificationSeverity.warning,
          message: 'persistent-warn',
        );
        service.show(severity: NotificationSeverity.info, message: 'i1');
        service.show(severity: NotificationSeverity.info, message: 'i2');
        service.show(severity: NotificationSeverity.info, message: 'i3');
        service.show(severity: NotificationSeverity.info, message: 'i4');
        service.show(severity: NotificationSeverity.info, message: 'i5');
        await tester.pumpWidget(_host(service));
        await tester.pump();

        // 6 total, budget 5 → 1 transient overflows.
        expect(find.text('+1 more'), findsOneWidget);
        // The warning is one of the visible cards.
        expect(find.text('persistent-warn'), findsOneWidget);
        // The oldest transient (i1) was evicted into overflow.
        expect(find.text('i1'), findsNothing);
        // The newest infos remain visible.
        expect(find.text('i5'), findsOneWidget);
      },
    );
  });

  group('NotificationHost progress card', () {
    testWidgets('determinate progress renders a LinearProgressIndicator', (
      tester,
    ) async {
      final service = NotificationService();
      service.showProgress(message: 'Saving file');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      expect(find.text('Saving file'), findsOneWidget);
      // No cancel button by default.
      expect(find.text('Cancel'), findsNothing);
      // Indeterminate spinner (no progress value).
      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, isNull);
    });

    testWidgets('determinate progress reflects the reported value', (
      tester,
    ) async {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Saving');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      controller.report(progress: 0.42);
      await tester.pump();

      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, closeTo(0.42, 1e-9));
    });

    testWidgets('report updates apply in place without re-stacking', (
      tester,
    ) async {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Saving');
      await tester.pumpWidget(_host(service));
      await tester.pump();

      final firstCardCenter = tester.getCenter(find.text('Saving'));
      controller.report(progress: 0.5, message: 'Saving 50%');
      await tester.pump();

      // The card stays at the same screen position — it did not get
      // popped to the bottom of the stack as a fresh card.
      expect(find.text('Saving'), findsNothing);
      expect(find.text('Saving 50%'), findsOneWidget);
      final updatedCenter = tester.getCenter(find.text('Saving 50%'));
      expect(updatedCenter.dy, closeTo(firstCardCenter.dy, 0.5));
    });

    testWidgets('cancellable progress renders a cancel affordance', (
      tester,
    ) async {
      final service = NotificationService();
      service.showProgress(message: 'Saving', cancellable: true);
      await tester.pumpWidget(_host(service));
      await tester.pump();

      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('tapping cancel resolves the cancellation and closes the '
        'notification', (
      tester,
    ) async {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Saving',
        cancellable: true,
      );
      var fired = false;
      // ignore: unawaited_futures
      controller.cancellation.then((_) => fired = true);

      await tester.pumpWidget(_host(service));
      await tester.pump();

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      expect(fired, isTrue);
      // Cancel is a plain primary action, so it closes the notification
      // (progressService.ts, notificationsViewer.ts).
      expect(service.notifications, isEmpty);
    });

    testWidgets(
      'complete(successMessage:) ends the progress, replaces the message and '
      'lets the toast time out',
      (tester) async {
        final service = NotificationService();
        final controller = service.showProgress(message: 'Saving');
        await tester.pumpWidget(_host(service));
        await tester.pump();

        controller.complete(successMessage: 'Saved');
        await tester.pump();

        expect(find.text('Saved'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);

        // 6-second budget — wait it out plus the scheduler tick.
        await tester.pump(const Duration(seconds: 6, milliseconds: 500));
        await tester.pump();
        expect(service.notifications, isEmpty);
      },
    );

    testWidgets('fail(message) converts the card to a persistent error toast', (
      tester,
    ) async {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Saving',
        cancellable: true,
      );
      await tester.pumpWidget(_host(service));
      await tester.pump();

      controller.fail('Disk full');
      await tester.pump();

      expect(find.text('Disk full'), findsOneWidget);
      // Persistent — wait well past the auto-dismiss budget.
      await tester.pump(const Duration(seconds: 30));
      expect(service.notifications, hasLength(1));
    });
  });

  group('NotificationHost chrome icons', () {
    // notificationsViewer.ts toSeverityIcon draws error, warning, and info
    // at 18px (notificationsList.css .notification-list-item-icon).
    for (final (severity, icon) in [
      (NotificationSeverity.info, Codicons.info),
      (NotificationSeverity.warning, Codicons.warning),
      (NotificationSeverity.error, Codicons.error),
      // Deprecated: success renders as info.
      (NotificationSeverity.success, Codicons.info),
    ]) {
      testWidgets('a ${severity.name} card leads with its codicon', (
        tester,
      ) async {
        final service = NotificationService();
        service.show(severity: severity, message: 'M');
        await tester.pumpWidget(_host(service));
        await tester.pump();
        expect(find.byIcon(icon), findsOneWidget);
        expect(
          tester.getSize(find.byIcon(icon)),
          const Size.square(WorkbenchLayoutConstants.iconNotificationSeverity),
        );
      });
    }

    testWidgets('a progress card leads with its severity codicon', (
      tester,
    ) async {
      final service = NotificationService();
      service.showProgress(message: 'Saving');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.byIcon(Codicons.info), findsOneWidget);
      expect(find.byIcon(Codicons.sync), findsNothing);
    });

    testWidgets('the dismiss and Clear All actions draw 16px codicons', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.byIcon(Codicons.close), findsNWidgets(2));
      expect(find.byIcon(Codicons.clearAll), findsOneWidget);
      expect(
        tester.getSize(find.byIcon(Codicons.close).first),
        const Size.square(WorkbenchLayoutConstants.iconMd),
      );
      expect(
        tester.getSize(find.byIcon(Codicons.clearAll)),
        const Size.square(WorkbenchLayoutConstants.iconMd),
      );
    });

    testWidgets('the summary caret is a chevron that flips on expand', (
      tester,
    ) async {
      final service = NotificationService();
      for (var i = 0; i < 7; i++) {
        service.show(severity: NotificationSeverity.info, message: 'Card $i');
      }
      await tester.pumpWidget(_host(service));
      await tester.pump();
      expect(find.byIcon(Codicons.chevronDown), findsOneWidget);
      expect(find.byIcon(Codicons.chevronUp), findsNothing);

      await tester.tap(find.text('+2 more'));
      await tester.pump();
      expect(find.byIcon(Codicons.chevronUp), findsOneWidget);
      expect(find.byIcon(Codicons.chevronDown), findsNothing);
    });
  });
}
