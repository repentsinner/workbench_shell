// Tests for the NotificationService API surface (SPEC §spec:notification-model).
//
// Pure-Dart tests — the service has no widget dependencies. Widget tests
// for the host overlay live alongside the host widget.

// The deprecated severities stay covered until they are removed.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter_test/flutter_test.dart';
import 'package:workbench_shell/workbench_shell.dart';

void main() {
  centerAndAdditionTests();
  centerPanelTests();
  doNotDisturbAndUnseenTests();

  group('NotificationService.show', () {
    test('adds a notification and notifies listeners', () {
      final service = NotificationService();
      var notifications = 0;
      service.addListener(() => notifications++);

      final id = service.show(
        severity: NotificationSeverity.info,
        message: 'Hello',
      );

      expect(service.notifications, hasLength(1));
      expect(service.notifications.single.id, id);
      expect(service.notifications.single.severity, NotificationSeverity.info);
      expect(service.notifications.single.message, 'Hello');
      expect(service.notifications.single.actions, isEmpty);
      expect(service.notifications.single.secondaryActions, isEmpty);
      expect(service.notifications.single.source, isNull);
      expect(
        service.notifications.single.priority,
        NotificationPriority.normal,
      );
      expect(notifications, 1);
    });

    test('mints distinct ids for successive notifications', () {
      final service = NotificationService();
      final a = service.show(severity: NotificationSeverity.info, message: 'A');
      final b = service.show(severity: NotificationSeverity.info, message: 'B');
      expect(a, isNot(equals(b)));
    });

    test('returns notifications newest first', () {
      // notifications.ts addNotification splices each item in at index 0.
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');
      service.show(severity: NotificationSeverity.info, message: 'C');

      expect(service.notifications.map((n) => n.message), ['C', 'B', 'A']);
    });

    test('exposes notifications as an unmodifiable view', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');

      expect(
        () => service.notifications.add(
          WorkbenchNotification(
            id: Object(),
            severity: NotificationSeverity.info,
            message: 'B',
            createdAt: DateTime.now(),
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('uses the injected clock for createdAt', () {
      final fixed = DateTime.utc(2026, 1, 2, 3, 4, 5);
      final service = NotificationService(now: () => fixed);
      service.show(severity: NotificationSeverity.info, message: 'A');
      expect(service.notifications.single.createdAt, fixed);
    });

    test('preserves the supplied primary and secondary actions', () {
      var invoked = 0;
      final action = NotificationAction(
        label: 'Undo',
        onInvoke: () => invoked++,
      );
      final more = NotificationAction(label: 'Details', onInvoke: () {});
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'Saved',
        actions: [action],
        secondaryActions: [more],
      );

      expect(service.notifications.single.actions, [action]);
      expect(service.notifications.single.secondaryActions, [more]);
      service.notifications.single.actions.single.onInvoke();
      expect(invoked, 1);
    });

    test('carries the source label and priority', () {
      final service = NotificationService();
      service.show(
        severity: NotificationSeverity.info,
        message: 'Indexed',
        source: 'Indexer',
        priority: NotificationPriority.silent,
      );
      expect(service.notifications.single.source, 'Indexer');
      expect(
        service.notifications.single.priority,
        NotificationPriority.silent,
      );
    });

    test('returns the host-supplied id when one is given', () {
      final service = NotificationService();
      final id = service.show(
        id: 'save-status',
        severity: NotificationSeverity.info,
        message: 'Saved',
      );
      expect(id, 'save-status');
      service.dismiss('save-status');
      expect(service.notifications, isEmpty);
    });
  });

  group('NotificationService deduplication', () {
    test('an equal notification replaces the old one at the top', () {
      // notifications.ts equals: source, message and primary-action labels.
      final service = NotificationService();
      final first = service.show(
        severity: NotificationSeverity.info,
        message: 'Same',
        source: 'Git',
        actions: [NotificationAction(label: 'Open', onInvoke: () {})],
      );
      service.show(severity: NotificationSeverity.info, message: 'Other');
      final second = service.show(
        severity: NotificationSeverity.warning,
        message: 'Same',
        source: 'Git',
        actions: [NotificationAction(label: 'Open', onInvoke: () {})],
      );

      expect(service.notifications.map((n) => n.message), ['Same', 'Other']);
      expect(service.notifications.first.id, second);
      expect(service.notifications.any((n) => n.id == first), isFalse);
    });

    test('a different source, message or primary label is not equal', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'M');
      service.show(
        severity: NotificationSeverity.info,
        message: 'M',
        source: 'Git',
      );
      service.show(
        severity: NotificationSeverity.info,
        message: 'M',
        actions: [NotificationAction(label: 'Open', onInvoke: () {})],
      );
      service.show(severity: NotificationSeverity.info, message: 'N');
      expect(service.notifications, hasLength(4));
    });

    test('secondary actions do not take part in equality', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'M');
      service.show(
        severity: NotificationSeverity.info,
        message: 'M',
        secondaryActions: [NotificationAction(label: 'X', onInvoke: () {})],
      );
      expect(service.notifications, hasLength(1));
    });

    test('a host-supplied id decides equality on its own', () {
      final service = NotificationService();
      service.show(id: 'job', severity: NotificationSeverity.info, message: 'A');
      service.show(id: 'job', severity: NotificationSeverity.info, message: 'B');
      expect(service.notifications.map((n) => n.message), ['B']);

      // Same content, but one side carries an id: not equal.
      service.show(severity: NotificationSeverity.info, message: 'B');
      expect(service.notifications, hasLength(2));
    });

    test('a notification with progress is never equal to another', () {
      final service = NotificationService();
      service.showProgress(message: 'Working');
      service.showProgress(message: 'Working');
      service.show(severity: NotificationSeverity.info, message: 'Working');
      expect(service.notifications, hasLength(3));
    });

    test('deduplication notifies listeners once', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'M');
      var notifications = 0;
      service.addListener(() => notifications++);
      service.show(severity: NotificationSeverity.info, message: 'M');
      expect(notifications, 1);
    });
  });

  group('WorkbenchNotification.isSticky', () {
    // notifications.ts sticky: explicit, error with primary actions, or
    // running progress.
    WorkbenchNotification build({
      NotificationSeverity severity = NotificationSeverity.info,
      bool sticky = false,
      List<NotificationAction> actions = const [],
    }) {
      final service = NotificationService();
      service.show(
        severity: severity,
        message: 'M',
        sticky: sticky,
        actions: actions,
      );
      return service.notifications.single;
    }

    test('a plain notification of any severity is not sticky', () {
      for (final severity in [
        NotificationSeverity.info,
        NotificationSeverity.warning,
        NotificationSeverity.error,
      ]) {
        expect(build(severity: severity).isSticky, isFalse);
      }
    });

    test('the caller can mark a notification sticky', () {
      expect(build(sticky: true).isSticky, isTrue);
    });

    test('an error with primary actions is sticky', () {
      final actions = [NotificationAction(label: 'Retry', onInvoke: () {})];
      expect(
        build(severity: NotificationSeverity.error, actions: actions).isSticky,
        isTrue,
      );
      expect(build(actions: actions).isSticky, isFalse);
    });

    test('active progress is sticky, finished progress is not', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'P');
      expect(service.notifications.single.isSticky, isTrue);
      controller.complete();
      expect(service.notifications.single.isSticky, isFalse);
    });
  });

  group('NotificationService.dismiss', () {
    test('removes a notification by id and notifies listeners', () {
      final service = NotificationService();
      final id = service.show(
        severity: NotificationSeverity.info,
        message: 'A',
      );
      var notifications = 0;
      service.addListener(() => notifications++);

      service.dismiss(id);

      expect(service.notifications, isEmpty);
      expect(notifications, 1);
    });

    test('is a silent no-op for unknown ids', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      var notifications = 0;
      service.addListener(() => notifications++);

      service.dismiss(Object());

      expect(service.notifications, hasLength(1));
      expect(notifications, 0);
    });

    test('only removes the matching notification', () {
      final service = NotificationService();
      final a = service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.info, message: 'B');

      service.dismiss(a);

      expect(service.notifications.map((n) => n.message), ['B']);
    });
  });

  group('NotificationService.clear', () {
    test('removes all notifications and notifies once', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.show(severity: NotificationSeverity.warning, message: 'B');
      var notifications = 0;
      service.addListener(() => notifications++);

      service.clear();

      expect(service.notifications, isEmpty);
      expect(notifications, 1);
    });

    test('is a silent no-op when the queue is empty', () {
      final service = NotificationService();
      var notifications = 0;
      service.addListener(() => notifications++);

      service.clear();

      expect(notifications, 0);
    });
  });

  group('NotificationAction', () {
    test('closes the notification by default', () {
      expect(NotificationAction(label: 'A', onInvoke: () {}).keepOpen, isFalse);
    });
  });

  group('NotificationSeverity.persists (deprecated)', () {
    test('warning and error persist; info and success do not', () {
      expect(NotificationSeverity.info.persists, isFalse);
      expect(NotificationSeverity.success.persists, isFalse);
      expect(NotificationSeverity.warning.persists, isTrue);
      expect(NotificationSeverity.error.persists, isTrue);
    });
  });
}

void centerAndAdditionTests() {
  group('NotificationService center visibility', () {
    test('starts hidden; show and hide notify on change only', () {
      final service = NotificationService();
      var notifications = 0;
      service.addListener(() => notifications++);
      expect(service.isCenterVisible, isFalse);

      service.showCenter();
      expect(service.isCenterVisible, isTrue);
      service.showCenter();
      expect(notifications, 1);

      service.hideCenter();
      expect(service.isCenterVisible, isFalse);
      expect(notifications, 2);
    });
  });

  group('NotificationService.onNotificationAdded', () {
    test('fires synchronously for show and showProgress, before listeners', () {
      final service = NotificationService();
      final events = <String>[];
      service.onNotificationAdded.listen(
        (WorkbenchNotification n) => events.add('add ${n.message}'),
      );
      service.addListener(() => events.add('changed'));

      service.show(severity: NotificationSeverity.info, message: 'A');
      service.showProgress(message: 'P');

      expect(events, ['add A', 'changed', 'add P', 'changed']);
    });

    test('does not fire for updates or dismissals', () {
      final service = NotificationService();
      final controller = service.showProgress(message: 'P');
      var added = 0;
      service.onNotificationAdded.listen((_) => added++);
      controller.report(progress: 0.5);
      controller.complete();
      service.dismiss(controller.id);
      expect(added, 0);
    });
  });
}

/// The center's model-side rules (SPEC §spec:notification-center-panel),
/// after VS Code's `notificationsCenter.ts`.
void centerPanelTests() {
  group('NotificationService.toggleCenter', () {
    test('opens a closed center and closes an open one', () {
      final service = NotificationService();
      service.toggleCenter();
      expect(service.isCenterVisible, isTrue);
      service.toggleCenter();
      expect(service.isCenterVisible, isFalse);
    });
  });

  group('NotificationService.clearAll', () {
    test('closes every notification without active progress and hides the '
        'center', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      final running = service.showProgress(message: 'Running');
      final done = service.showProgress(message: 'Done');
      done.complete();
      service.showCenter();
      var notified = 0;
      service.addListener(() => notified++);

      service.clearAll();

      expect(service.notifications.map((n) => n.message), ['Running']);
      expect(service.progressControllerFor(running.id), isNotNull);
      expect(service.isCenterVisible, isFalse);
      expect(notified, 1);
    });

    test('canClearAll is false when empty or when every notification has '
        'active progress', () {
      final service = NotificationService();
      expect(service.canClearAll, isFalse);
      final running = service.showProgress(message: 'Running');
      expect(service.canClearAll, isFalse);
      running.complete();
      expect(service.canClearAll, isTrue);
    });
  });

  group('NotificationService last removal', () {
    test('closing the last notification hides the center', () {
      final service = NotificationService();
      final id = service.show(severity: NotificationSeverity.info, message: 'A');
      service.showCenter();
      service.dismiss(id);
      expect(service.isCenterVisible, isFalse);
    });

    test('clear hides the center', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.showCenter();
      service.clear();
      expect(service.isCenterVisible, isFalse);
    });

    test('an empty center stays open until something is removed', () {
      final service = NotificationService();
      service.showCenter();
      expect(service.isCenterVisible, isTrue);
    });
  });
}

/// Do Not Disturb and the bell's unseen count (SPEC §spec:notification-bell),
/// after VS Code's `notifications.ts` filter and `notificationsStatus.ts`.
void doNotDisturbAndUnseenTests() {
  group('NotificationService Do Not Disturb', () {
    test('seeds from the host and commits each change back', () {
      final commits = <bool>[];
      final service = NotificationService(
        initialDoNotDisturb: true,
        onDoNotDisturbChanged: commits.add,
      );
      expect(service.doNotDisturb, isTrue);
      service.doNotDisturb = true;
      expect(commits, isEmpty);
      service.doNotDisturb = false;
      service.toggleDoNotDisturb();
      expect(commits, [false, true]);
      expect(service.doNotDisturb, isTrue);
    });

    test('turning it on hides the center', () {
      final service = NotificationService();
      service.showCenter();
      service.doNotDisturb = true;
      expect(service.isCenterVisible, isFalse);
    });

    test('everything but an error arrives silent', () {
      final service = NotificationService(initialDoNotDisturb: true);
      service.show(severity: NotificationSeverity.info, message: 'I');
      service.show(severity: NotificationSeverity.warning, message: 'W');
      service.show(severity: NotificationSeverity.error, message: 'E');
      service.showProgress(message: 'P');
      final byMessage = {
        for (final n in service.notifications) n.message: n.priority,
      };
      expect(byMessage, {
        'I': NotificationPriority.silent,
        'W': NotificationPriority.silent,
        'E': NotificationPriority.normal,
        'P': NotificationPriority.silent,
      });
    });
  });

  group('NotificationService.unseenCount', () {
    test('rises with each arrival while the center is closed', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.showProgress(message: 'P');
      expect(service.unseenCount, 2);
    });

    test('falls when a notification closes while the center is closed', () {
      final service = NotificationService();
      final id = service.show(severity: NotificationSeverity.info, message: 'A');
      service.dismiss(id);
      expect(service.unseenCount, 0);
      service.dismiss(id);
      expect(service.unseenCount, 0);
    });

    test('resets when the center opens or closes and holds while open', () {
      final service = NotificationService();
      service.show(severity: NotificationSeverity.info, message: 'A');
      service.showCenter();
      expect(service.unseenCount, 0);
      service.show(severity: NotificationSeverity.info, message: 'B');
      expect(service.unseenCount, 0);
      service.hideCenter();
      expect(service.unseenCount, 0);
      service.show(severity: NotificationSeverity.info, message: 'C');
      expect(service.unseenCount, 1);
    });

    test('activeProgressCount counts running progress', () {
      final service = NotificationService();
      final a = service.showProgress(message: 'A');
      service.showProgress(message: 'B');
      a.complete();
      expect(service.activeProgressCount, 1);
    });
  });
}
