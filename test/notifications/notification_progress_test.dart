// Tests for the NotificationService progress API (SPEC §spec:notification-model,
// "Compatibility with the toast-stack API").
//
// Pure-Dart tests — the controller has no widget dependencies; the
// progress card variant is exercised by `notification_host_test.dart`.

// The deprecated severities and fields stay covered until they are removed.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  group('NotificationService.showProgress', () {
    test('adds an info notification carrying infinite progress', () {
      // Progress is orthogonal to severity (notifications.ts
      // NotificationViewItemProgress).
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');

      expect(service.notifications, hasLength(1));
      final n = service.notifications.single;
      expect(n.severity, NotificationSeverity.info);
      expect(n.message, 'Working');
      expect(n.progressState, const NotificationProgressState.infinite());
      expect(n.hasActiveProgress, isTrue);
      expect(n.progress, isNull, reason: 'Indeterminate by default');
      expect(n.actions, isEmpty);
      expect(n.cancellable, isFalse, reason: 'Not cancellable by default');
      expect(controller, isNotNull);
      expect(controller.isActive, isTrue);
    });

    test('cancellable: true exposes a cancellation future', () {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Saving',
        cancellable: true,
      );
      expect(controller.cancellation, isA<Future<void>>());
      expect(service.notifications.single.cancellable, isTrue);
    });

    test('cancellable: true carries a Cancel primary action that closes the '
        'notification', () async {
      // progressService.ts pushes a plain `progress.cancel` Action into the
      // primary actions; notificationsViewer.ts closes the notification
      // after any action that is not `keepOpen`.
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Saving',
        cancellable: true,
      );
      final cancel = service.notifications.single.actions.single;
      expect(cancel.label, 'Cancel');
      expect(cancel.keepOpen, isFalse);

      var cancelled = false;
      // ignore: unawaited_futures
      controller.cancellation.then((_) => cancelled = true);
      cancel.onInvoke();
      await Future<void>.delayed(Duration.zero);
      expect(cancelled, isTrue);
    });

    test('takes a severity, source and priority', () {
      final service = NotificationService();
      service.showProgress(
        message: 'Syncing',
        severity: NotificationSeverity.warning,
        source: 'Sync',
        priority: NotificationPriority.silent,
      );
      final n = service.notifications.single;
      expect(n.severity, NotificationSeverity.warning);
      expect(n.source, 'Sync');
      expect(n.priority, NotificationPriority.silent);
    });

    test('non-cancellable still exposes a cancellation future', () {
      // Hosts that pass `cancellable: false` should not crash if they
      // read `controller.cancellation`. The future simply never
      // completes via cancel — `complete`/`fail` still resolves the
      // controller.
      final service = NotificationService();
      final controller = service.showProgress(message: 'Saving');
      expect(controller.cancellation, isA<Future<void>>());
    });

    test('report updates the live notification in place (same id)', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      final originalId = service.notifications.single.id;

      controller.report(progress: 0.25, message: 'Working 25%');

      expect(service.notifications, hasLength(1));
      final n = service.notifications.single;
      expect(n.id, originalId, reason: 'Update must not re-stack');
      expect(n.progress, 0.25);
      expect(
        n.progressState,
        const NotificationProgressState.determinate(total: 1, worked: 0.25),
      );
      expect(n.message, 'Working 25%');
    });

    test('report keeps unspecified fields unchanged', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Saving');

      controller.report(progress: 0.5);
      expect(service.notifications.single.message, 'Saving');
      expect(service.notifications.single.progress, 0.5);

      controller.report(message: 'Saving still');
      expect(service.notifications.single.message, 'Saving still');
      expect(service.notifications.single.progress, 0.5);
    });

    test('report clamps progress to [0.0, 1.0]', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');

      controller.report(progress: -0.5);
      expect(service.notifications.single.progress, 0.0);

      controller.report(progress: 2.0);
      expect(service.notifications.single.progress, 1.0);
    });

    test('report notifies listeners', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      var notifications = 0;
      service.addListener(() => notifications++);

      controller.report(progress: 0.5);

      expect(notifications, 1);
    });
  });

  group('NotificationProgressController.complete', () {
    test('without successMessage ends progress and changes nothing else', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      controller.complete();

      expect(service.notifications, hasLength(1));
      final n = service.notifications.single;
      expect(n.message, 'Working');
      expect(n.severity, NotificationSeverity.info);
      expect(n.progressState, const NotificationProgressState.done());
      expect(n.hasActiveProgress, isFalse);
      expect(controller.isActive, isFalse);
    });

    test('with successMessage replaces the message, keeps the severity '
        '(same id)', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      final originalId = service.notifications.single.id;

      controller.complete(successMessage: 'Done');

      expect(service.notifications, hasLength(1));
      final n = service.notifications.single;
      expect(n.id, originalId);
      expect(n.severity, NotificationSeverity.info);
      expect(n.message, 'Done');
      expect(n.progress, isNull);
      expect(n.hasActiveProgress, isFalse);
      expect(controller.isActive, isFalse);
    });

    test('removes the Cancel action of a cancellable progress', () {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Working',
        cancellable: true,
      );
      controller.complete();
      expect(service.notifications.single.actions, isEmpty);
      expect(service.notifications.single.cancellable, isFalse);
    });

    test('is a no-op after the controller has terminated', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      controller.complete(successMessage: 'Done');
      // Second call should not throw, should not re-add a notification.
      controller.complete(successMessage: 'Again');
      expect(service.notifications, hasLength(1));
      expect(service.notifications.single.message, 'Done');
    });
  });

  group('NotificationProgressController.fail', () {
    test('converts to error severity with the failure message', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      final originalId = service.notifications.single.id;

      controller.fail('Out of disk');

      expect(service.notifications, hasLength(1));
      final n = service.notifications.single;
      expect(n.id, originalId);
      expect(n.severity, NotificationSeverity.error);
      expect(n.message, 'Out of disk');
      expect(n.progress, isNull);
      expect(n.progressState, const NotificationProgressState.done());
      expect(controller.isActive, isFalse);
    });

    test('is a no-op after the controller has terminated', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      controller.complete();
      controller.fail('Late failure');
      expect(service.notifications.single.message, 'Working');
      expect(service.notifications.single.severity, NotificationSeverity.info);
    });
  });

  group('NotificationProgressController.cancel', () {
    test('cancellation future fires when cancel is invoked', () async {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Working',
        cancellable: true,
      );

      var cancelled = false;
      // ignore: unawaited_futures
      controller.cancellation.then((_) => cancelled = true);

      controller.cancel();
      // Let the microtask flush.
      await Future<void>.delayed(Duration.zero);

      expect(cancelled, isTrue);
      // Card persists until host calls complete/fail.
      expect(service.notifications, hasLength(1));
      expect(controller.isActive, isTrue);
    });

    test('cancel fires only once even when called repeatedly', () async {
      final service = NotificationService();
      final controller = service.showProgress(
        message: 'Working',
        cancellable: true,
      );
      var fires = 0;
      // ignore: unawaited_futures
      controller.cancellation.then((_) => fires++);

      controller.cancel();
      controller.cancel();
      await Future<void>.delayed(Duration.zero);

      expect(fires, 1);
    });

    test('cancel on a non-cancellable controller is a no-op', () async {
      final service = NotificationService();
      final controller = service.showProgress(message: 'Working');
      var cancelled = false;
      // ignore: unawaited_futures
      controller.cancellation.then((_) => cancelled = true);

      controller.cancel();
      await Future<void>.delayed(Duration.zero);

      expect(cancelled, isFalse);
    });

    test(
      'dismissing the notification externally resolves cancellation',
      () async {
        // If the host dismisses the progress card before the operator
        // hits cancel, the cancellation future still completes so the
        // host code awaiting it doesn't leak.
        final service = NotificationService();
        final controller = service.showProgress(
          message: 'Working',
          cancellable: true,
        );
        var settled = false;
        // ignore: unawaited_futures
        controller.cancellation.then((_) => settled = true);

        controller.complete();
        await Future<void>.delayed(Duration.zero);

        expect(settled, isTrue);
      },
    );
  });

  group('NotificationProgressState', () {
    test('only infinite or determinate progress is active', () {
      expect(const NotificationProgressState.infinite().isActive, isTrue);
      expect(
        const NotificationProgressState.determinate(total: 10).isActive,
        isTrue,
      );
      expect(const NotificationProgressState.done().isActive, isFalse);
    });

    test('fraction is worked over total, null when infinite or done', () {
      expect(
        const NotificationProgressState.determinate(
          total: 10,
          worked: 4,
        ).fraction,
        closeTo(0.4, 1e-9),
      );
      expect(const NotificationProgressState.infinite().fraction, isNull);
      expect(const NotificationProgressState.done().fraction, isNull);
    });
  });

  group('NotificationSeverity.progress (deprecated)', () {
    test('persists is true (no auto-dismiss timer)', () {
      expect(NotificationSeverity.progress.persists, isTrue);
    });
  });
}
