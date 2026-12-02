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

/// The toast's slide-in, after which positions are final.
const Duration _slideIn = Duration(milliseconds: 300);

/// Pump the frame that starts the slide-in, then run it out.
Future<void> _slideInDone(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(_slideIn);
}

/// A toast showing [text] that is on screen: laid out among the visible
/// toasts, not mounted and pushed off.
Finder _shown(String text) => find.text(text).hitTestable();

/// [text] anywhere but the notification center: on a toast.
Finder _outsideCenter(String text) => find.byWidgetPredicate(
  (w) => w is Text && w.data == text,
  skipOffstage: false,
).evaluate().where((e) {
  var inCenter = false;
  e.visitAncestorElements((a) {
    if (a.widget.key == const ValueKey('notification-center')) {
      inCenter = true;
      return false;
    }
    return true;
  });
  return !inCenter;
}).isEmpty
    ? find.byKey(const ValueKey('no-such-widget'))
    : find.text(text);

/// A margin either side of a timeout boundary.
const Duration _justUnder = Duration(milliseconds: 50);

/// The toast card holding [text]: its rounded `DecoratedBox`.
Finder _toastOf(String text) => find
    .ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate((w) {
        if (w is! DecoratedBox) return false;
        final decoration = w.decoration;
        return decoration is BoxDecoration &&
            decoration.color == testWorkbenchTheme.notificationBackground;
      }),
    )
    .first;

void main() {
  group('NotificationHost rendering', () {
    testWidgets('shows nothing when the service has no notifications', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      // No card text either.
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('renders a single card for a single info notification', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'Saved.');
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);
      expect(find.text('Saved.'), findsOneWidget);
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
      await _slideInDone(tester);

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
      await _slideInDone(tester);

      expect(
        _cardDecoration(tester, 'Saved.').borderRadius,
        WorkbenchLayoutConstants.controlsRadius,
      );
    });

    testWidgets('renders newest at the top of the stack', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'oldest');
      service.show(severity: NotificationSeverity.info, message: 'middle');
      service.show(severity: NotificationSeverity.info, message: 'newest');
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);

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
      await _slideInDone(tester);
      expect(find.text('Quiet'), findsNothing);
      expect(service.notifications, hasLength(1));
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
      await _slideInDone(tester);

      final cardBottom = tester.getBottomLeft(find.text('Saved.')).dy;
      // The card's text bottom must sit at least `inset` pixels above
      // the surface bottom; any value greater than `surfaceHeight -
      // inset` means the card has eaten into the reserved region.
      expect(cardBottom, lessThanOrEqualTo(surfaceHeight - inset));
    });
  });

  group('NotificationHost toast lifecycle', () {
    // notificationsToasts.ts PURGE_TIMEOUT: info 10s, warning 12s, error 15s.
    for (final (severity, seconds) in [
      (NotificationSeverity.info, 10),
      (NotificationSeverity.warning, 12),
      (NotificationSeverity.error, 15),
    ]) {
      testWidgets('a ${severity.name} toast leaves after ${seconds}s and its '
          'notification stays', (tester) async {
        final service = NotificationService();
        await tester.pumpWidget(_host(service));
        service.show(severity: severity, message: 'M');
        await tester.pump();
        expect(find.text('M'), findsOneWidget);

        await tester.pump(Duration(seconds: seconds) - _justUnder);
        expect(find.text('M'), findsOneWidget);

        await tester.pump(_justUnder * 2);
        expect(find.text('M'), findsNothing);
        expect(service.notifications, hasLength(1));
      });
    }

    testWidgets('the deprecated success severity times out as info', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.success, message: 'M');
      await tester.pump(const Duration(seconds: 10) + _justUnder);
      expect(find.text('M'), findsNothing);
    });

    testWidgets('a sticky toast stays past its timeout', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(
        severity: NotificationSeverity.info,
        message: 'Pinned',
        sticky: true,
      );
      await tester.pump(const Duration(seconds: 60));
      expect(find.text('Pinned'), findsOneWidget);
    });

    testWidgets('an error with primary actions stays', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(
        severity: NotificationSeverity.error,
        message: 'Failed',
        actions: [NotificationAction(label: 'Retry', onInvoke: () {})],
      );
      await tester.pump(const Duration(seconds: 60));
      expect(find.text('Failed'), findsOneWidget);
    });

    testWidgets('a hovered toast stays and re-arms when the pointer leaves', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'Hold me');
      await _slideInDone(tester);

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Hold me')));
      await tester.pump();

      await tester.pump(const Duration(seconds: 25));
      expect(find.text('Hold me'), findsOneWidget);

      // Leaving the toast does not hide it at once: the timer re-arms.
      await gesture.moveTo(Offset.zero);
      await tester.pump();
      expect(find.text('Hold me'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10) + _justUnder);
      expect(find.text('Hold me'), findsNothing);
    });

    testWidgets('a focused toast stays', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(
        severity: NotificationSeverity.info,
        message: 'Focus me',
        actions: [NotificationAction(label: 'Open', onInvoke: () {})],
      );
      await _slideInDone(tester);

      Focus.of(tester.element(find.text('Open'))).requestFocus();
      await tester.pump();
      await tester.pump(const Duration(seconds: 25));
      expect(find.text('Focus me'), findsOneWidget);
    });

    testWidgets('an unfocused window keeps the toast until focus returns, '
        'then re-arms the timeout', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'Bg');
      await tester.pump();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Bg'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 10) - _justUnder);
      expect(find.text('Bg'), findsOneWidget);
      await tester.pump(_justUnder * 2);
      expect(find.text('Bg'), findsNothing);
    });

    testWidgets('the close button removes the notification', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'Bye');
      await _slideInDone(tester);

      await tester.tap(find.byIcon(Codicons.close));
      await tester.pump();
      expect(service.notifications, isEmpty);
      expect(find.text('Bye'), findsNothing);
    });

    testWidgets('a timed-out toast does not come back on a later change', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'Once');
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('Once'), findsNothing);

      service.show(severity: NotificationSeverity.info, message: 'Next');
      await tester.pump();
      expect(find.text('Once'), findsNothing);
      expect(find.text('Next'), findsOneWidget);
    });

    testWidgets('re-showing a timed-out notification by id toasts again', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(id: 'job', severity: NotificationSeverity.info, message: 'A');
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('A'), findsNothing);

      service.show(id: 'job', severity: NotificationSeverity.info, message: 'B');
      await tester.pump();
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('slides up and fades in over 300ms', (tester) async {
      // notificationsToasts.css: translate3d(0, 100%, 0) and opacity 0,
      // transitioned over 300ms ease-out.
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'In');
      await tester.pump();

      double opacity() => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text('In'),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      Offset slide() => tester
          .widget<SlideTransition>(
            find
                .ancestor(
                  of: find.text('In'),
                  matching: find.byType(SlideTransition),
                )
                .first,
          )
          .position
          .value;

      expect(opacity(), 0);
      expect(slide(), const Offset(0, 1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(opacity(), allOf(greaterThan(0.5), lessThan(1)));
      await tester.pump(const Duration(milliseconds: 150));
      expect(opacity(), 1);
      expect(slide(), Offset.zero);
    });

    testWidgets('a silent notification never toasts', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(
        severity: NotificationSeverity.error,
        message: 'Quiet',
        priority: NotificationPriority.silent,
      );
      await tester.pump();
      expect(find.text('Quiet'), findsNothing);
    });

    testWidgets('opening the center removes every toast and suppresses new '
        'ones', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'A');
      await tester.pump();
      expect(find.text('A'), findsOneWidget);

      service.showCenter();
      await tester.pump();
      // The center lists the notification; no toast shows it.
      expect(_outsideCenter('A'), findsNothing);
      expect(service.notifications, hasLength(1));

      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pump();
      expect(_outsideCenter('B'), findsNothing);

      // Closing the center does not resurrect them.
      service.hideCenter();
      await tester.pump();
      expect(find.text('A'), findsNothing);
      expect(find.text('B'), findsNothing);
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
      await _slideInDone(tester);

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
      await _slideInDone(tester);

      await tester.tap(find.text('Peek'));
      await tester.pump();

      expect(invoked, 1);
      expect(service.notifications, hasLength(1));
    });
  });

  group('NotificationHost stack', () {
    testWidgets('shows at most three toasts, newest on top; the rest stay in '
        'the service', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      for (var i = 0; i < 3; i++) {
        service.show(severity: NotificationSeverity.info, message: 'Card $i');
      }
      // Leave the 800ms spam window before the fourth.
      await tester.pump(const Duration(seconds: 1));
      service.show(severity: NotificationSeverity.info, message: 'Card 3');
      await _slideInDone(tester);

      expect(find.text('Card 3'), findsOneWidget);
      expect(find.text('Card 2'), findsOneWidget);
      expect(find.text('Card 1'), findsOneWidget);
      expect(_shown('Card 0'), findsNothing);
      expect(service.notifications, hasLength(4));
      expect(
        tester.getCenter(find.text('Card 3')).dy,
        lessThan(tester.getCenter(find.text('Card 2')).dy),
      );

      // Closing a visible toast brings the pushed-off one back.
      service.dismiss(service.notifications.first.id);
      await tester.pump();
      expect(_shown('Card 0'), findsOneWidget);
    });

    testWidgets('at most three toasts arrive per 800ms; later arrivals go to '
        'the center only', (tester) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      for (var i = 0; i < 5; i++) {
        service.show(severity: NotificationSeverity.info, message: 'Card $i');
      }
      await _slideInDone(tester);
      expect(find.text('Card 0'), findsOneWidget);
      expect(find.text('Card 2'), findsOneWidget);
      expect(find.text('Card 3'), findsNothing);
      expect(find.text('Card 4'), findsNothing);

      // Closing the toasts does not surface the rate-limited ones.
      for (final message in ['Card 0', 'Card 1', 'Card 2']) {
        service.dismiss(
          service.notifications.firstWhere((n) => n.message == message).id,
        );
      }
      await tester.pump();
      expect(find.text('Card 3'), findsNothing);
      expect(find.text('Card 4'), findsNothing);
      expect(service.notifications, hasLength(2));

      // After the window, arrivals toast again.
      await tester.pump(const Duration(milliseconds: 800));
      service.show(severity: NotificationSeverity.info, message: 'Card 5');
      await tester.pump();
      expect(find.text('Card 5'), findsOneWidget);
    });

    testWidgets('toasts notifications present when the host mounts', (
      tester,
    ) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'older');
      service.show(severity: NotificationSeverity.info, message: 'newer');
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);
      expect(
        tester.getCenter(find.text('newer')).dy,
        lessThan(tester.getCenter(find.text('older')).dy),
      );
    });

    testWidgets('renders no Clear All, summary card or severity stripe', (
      tester,
    ) async {
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      for (var i = 0; i < 3; i++) {
        service.show(severity: NotificationSeverity.error, message: 'Card $i');
      }
      await tester.pump(const Duration(seconds: 1));
      for (var i = 3; i < 7; i++) {
        service.show(severity: NotificationSeverity.error, message: 'Card $i');
      }
      await _slideInDone(tester);
      expect(find.text('Clear All'), findsNothing);
      expect(find.byIcon(Codicons.clearAll), findsNothing);
      expect(find.textContaining('more'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ColoredBox &&
              w.color == testWorkbenchTheme.severityForeground(
                NotificationSeverity.error,
              ),
        ),
        findsNothing,
      );
    });

    for (final (modernUI, inset, gap) in [
      (true, 8.0, 4.0),
      (false, 7.0, 8.0),
    ]) {
      testWidgets('sits ${inset}px from the right and above the bottom inset, '
          '${gap}px apart (modernUI: $modernUI)', (tester) async {
        // notificationsDialogs.css (Modern UI): 8px right, 36px bottom over a
        // 28px status bar, toasts separated by one 4px margin. Base
        // notificationsToasts.css: 3px container offset plus the toast's
        // 4px margin, toasts separated by two 4px margins.
        const size = Size(1000, 800);
        const bottomInset = 22.0;
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final service = NotificationService();
        await tester.pumpWidget(
          wrapWithTheme(
            NotificationHost(service: service, bottomInset: bottomInset),
            modernUI: modernUI,
          ),
        );
        service.show(severity: NotificationSeverity.info, message: 'Lower');
        service.show(severity: NotificationSeverity.info, message: 'Upper');
        await _slideInDone(tester);

        final lower = tester.getRect(_toastOf('Lower'));
        final upper = tester.getRect(_toastOf('Upper'));
        expect(lower.right, size.width - inset);
        expect(lower.bottom, size.height - bottomInset - inset);
        expect(lower.top - upper.bottom, gap);
        expect(lower.width, WorkbenchLayoutConstants.notificationCardWidth);
      });
    }

    testWidgets('narrows to the window width less 16px', (tester) async {
      // notificationsToasts.ts computeMaxDimensions: min(450, width - 2 * 8).
      await tester.binding.setSurfaceSize(const Size(400, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = NotificationService();
      await tester.pumpWidget(_host(service));
      service.show(severity: NotificationSeverity.info, message: 'Narrow');
      await _slideInDone(tester);
      expect(tester.getSize(_toastOf('Narrow')).width, 384);
    });

    testWidgets('a stack of toasts takes at most 0.618 of the available '
        'height', (tester) async {
      // notificationsToasts.ts layoutContainer: the first toast may take the
      // full height, the stack as a whole 0.618 of it.
      final service = NotificationService();
      await tester.binding.setSurfaceSize(const Size(800, 200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_host(service));
      final tall = List.filled(4, 'Line of text that wraps.').join(' ');
      service.show(severity: NotificationSeverity.info, message: 'A $tall');
      service.show(severity: NotificationSeverity.info, message: 'B $tall');
      await _slideInDone(tester);
      expect(_shown('B $tall'), findsOneWidget);
      expect(_shown('A $tall'), findsNothing);
    });
  });

  group('NotificationHost progress card', () {
    testWidgets('determinate progress renders a LinearProgressIndicator', (
      tester,
    ) async {
      final service = NotificationService();
      service.showProgress(message: 'Saving file');
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);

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
      await _slideInDone(tester);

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
      await _slideInDone(tester);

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
      await _slideInDone(tester);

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

      await _slideInDone(tester);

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
        await _slideInDone(tester);

        controller.complete(successMessage: 'Saved');
        await tester.pump();

        expect(find.text('Saved'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);

        // The info timeout runs from the toast's arrival.
        await tester.pump(const Duration(seconds: 10) + _justUnder);
        expect(find.text('Saved'), findsNothing);
        expect(service.notifications, hasLength(1));
      },
    );

    testWidgets('fail(message) raises the toast to error with its timeout', (
      tester,
    ) async {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Saving',
        cancellable: true,
      );
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);

      controller.fail('Disk full');
      await tester.pump();

      expect(find.text('Disk full'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15) + _justUnder);
      expect(find.text('Disk full'), findsNothing);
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
        await _slideInDone(tester);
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
      await _slideInDone(tester);
      expect(find.byIcon(Codicons.info), findsOneWidget);
      expect(find.byIcon(Codicons.sync), findsNothing);
    });

    testWidgets('the dismiss action draws a 16px codicon', (tester) async {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      await tester.pumpWidget(_host(service));
      await _slideInDone(tester);
      expect(find.byIcon(Codicons.close), findsNWidgets(2));
      expect(
        tester.getSize(find.byIcon(Codicons.close).first),
        const Size.square(WorkbenchLayoutConstants.iconMd),
      );
    });
  });
}
