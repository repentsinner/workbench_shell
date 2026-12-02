import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'notification.dart';
import 'notification_progress_controller.dart';

/// Workbench-level notification service.
///
/// Hosts mount a single `NotificationHost` widget inside
/// [WorkbenchLayout] and call [show] from anywhere in the subtree.
///
/// The service holds every notification, newest first, until it is
/// closed: the center is the record, and a toast is a transient view of
/// one entry. It exposes the list as an immutable view through
/// [notifications]; the host widget observes it through [ChangeNotifier].
///
/// See package SPEC §spec:notification-model for the rules, after VS
/// Code's `NotificationsModel` (`notifications.ts`).
class NotificationService extends ChangeNotifier {
  final List<WorkbenchNotification> _notifications = <WorkbenchNotification>[];
  final Map<Object, NotificationProgressController> _progressControllers =
      <Object, NotificationProgressController>{};

  /// The Cancel action of each cancellable progress, keyed by
  /// notification id, so finishing the progress can remove it.
  final Map<Object, NotificationAction> _cancelActions =
      <Object, NotificationAction>{};
  int _nextId = 0;
  bool _centerVisible = false;
  final StreamController<WorkbenchNotification> _added =
      StreamController<WorkbenchNotification>.broadcast(sync: true);

  /// Source of [DateTime.now] for the `createdAt` field. Injectable
  /// so tests can pin time without monkeypatching the clock.
  final DateTime Function() _now;

  /// Reports each change of [doNotDisturb], so the host can store it.
  final ValueChanged<bool>? onDoNotDisturbChanged;

  bool _doNotDisturb;
  int _unseenCount = 0;

  /// Constructs a notification service.
  ///
  /// [now] defaults to [DateTime.now] and is overridable for tests
  /// that need deterministic timestamps.
  ///
  /// [initialDoNotDisturb] seeds [doNotDisturb] and [onDoNotDisturbChanged]
  /// reports each later change: the seed-plus-commit pair through which a
  /// host persists the mode (SPEC §spec:notification-bell).
  NotificationService({
    DateTime Function()? now,
    bool initialDoNotDisturb = false,
    this.onDoNotDisturbChanged,
  }) : _now = now ?? DateTime.now,
       _doNotDisturb = initialDoNotDisturb;

  /// Whether Do Not Disturb is on. While it is, every notification but an
  /// error arrives [NotificationPriority.silent], so only errors toast
  /// (VS Code's `NotificationsFilter.ERROR`). Turning it on hides the
  /// center, as upstream does. Each change reaches
  /// [onDoNotDisturbChanged].
  bool get doNotDisturb => _doNotDisturb;

  set doNotDisturb(bool value) {
    if (_doNotDisturb == value) return;
    _doNotDisturb = value;
    if (value) _setCenterVisibleSilently(false);
    onDoNotDisturbChanged?.call(value);
    notifyListeners();
  }

  /// Flip [doNotDisturb] (VS Code's `notifications.toggleDoNotDisturbMode`).
  void toggleDoNotDisturb() => doNotDisturb = !_doNotDisturb;

  /// Notifications that arrived while the center was closed, less those
  /// closed since. Opening or closing the center resets it to zero
  /// (`NotificationsStatus.newNotificationsCount`).
  int get unseenCount => _unseenCount;

  /// Notifications whose progress is running.
  int get activeProgressCount =>
      _notifications.where((n) => n.hasActiveProgress).length;

  /// Current notifications, newest first. Returned as an unmodifiable
  /// view — mutations go through [show] / [dismiss] so observers receive
  /// change notifications.
  ///
  /// The view wraps the backing list once and reflects later mutations
  /// live, so repeated reads (the host reads it several times per change
  /// cycle) allocate nothing.
  late final List<WorkbenchNotification> notifications =
      UnmodifiableListView(_notifications);

  /// Each notification [show] or [showProgress] adds, delivered
  /// synchronously before listeners are notified (VS Code's
  /// `onDidChangeNotification` with `NotificationChangeType.ADD`). Updates
  /// in place and closes do not fire. A toast host subscribes here because
  /// a re-shown notification can keep its id.
  Stream<WorkbenchNotification> get onNotificationAdded => _added.stream;

  /// Whether the notification center is open. No toast appears while it is
  /// (SPEC §spec:notification-toasts).
  bool get isCenterVisible => _centerVisible;

  /// Open the notification center. Opening it removes every toast.
  void showCenter() => _setCenterVisible(true);

  /// Close the notification center.
  void hideCenter() => _setCenterVisible(false);

  /// Open the notification center when it is closed, close it when it is
  /// open (VS Code's `notifications.toggleList`).
  void toggleCenter() => _setCenterVisible(!_centerVisible);

  /// Whether [clearAll] has anything to close: some notification has no
  /// active progress. The center disables Clear All otherwise.
  bool get canClearAll => _notifications.any((n) => !n.hasActiveProgress);

  /// Close the center, then every notification whose progress is not
  /// active (VS Code's `NotificationsCenter.clearAll`). Listeners are
  /// notified once.
  void clearAll() {
    final closing = [
      for (final n in _notifications)
        if (!n.hasActiveProgress) n.id,
    ];
    final wasVisible = _setCenterVisibleSilently(false);
    for (final id in closing) {
      _remove(id);
    }
    if (closing.isNotEmpty || wasVisible) notifyListeners();
  }

  void _setCenterVisible(bool visible) {
    if (_setCenterVisibleSilently(visible)) notifyListeners();
  }

  /// Set the center's visibility without notifying. A change resets
  /// [unseenCount]. Returns whether anything changed.
  bool _setCenterVisibleSilently(bool visible) {
    if (_centerVisible == visible) return false;
    _centerVisible = visible;
    _unseenCount = 0;
    return true;
  }

  /// Count an arrival toward [unseenCount] while the center is closed.
  void _countArrival() {
    if (!_centerVisible) _unseenCount++;
  }

  /// Under Do Not Disturb everything but an error arrives silent
  /// (`NotificationViewItem.create`).
  NotificationPriority _filtered(
    NotificationSeverity severity,
    NotificationPriority priority,
  ) =>
      _doNotDisturb && severity != NotificationSeverity.error
      ? NotificationPriority.silent
      : priority;

  @override
  void dispose() {
    _added.close();
    super.dispose();
  }

  /// Post a notification at the top of the list.
  ///
  /// A notification equal to one already present closes the old one
  /// first. Two notifications are equal when either carries a
  /// host-supplied [id] and the ids match, or, when neither does, when
  /// [source], [message] and the labels of the primary [actions] match.
  /// A notification with progress is never equal to another.
  ///
  /// [secondaryActions] sit behind a "More Actions…" menu. [sticky] keeps
  /// the toast from timing out; a [NotificationPriority.silent]
  /// notification goes to the center without a toast.
  ///
  /// Returns [id] when given, otherwise a freshly minted id, for
  /// [dismiss]. Listeners are notified synchronously, once.
  Object show({
    required NotificationSeverity severity,
    required String message,
    List<NotificationAction> actions = const [],
    List<NotificationAction> secondaryActions = const [],
    String? source,
    Object? id,
    bool sticky = false,
    NotificationPriority priority = NotificationPriority.normal,
  }) {
    final notification = WorkbenchNotification(
      id: id ?? _mintId(),
      severity: severity,
      message: message,
      actions: List.unmodifiable(actions),
      secondaryActions: List.unmodifiable(secondaryActions),
      source: source,
      sticky: sticky,
      priority: _filtered(severity, priority),
      createdAt: _now(),
    );
    final duplicate = _notifications
        .where((n) => _isDuplicate(n, notification))
        .firstOrNull;
    if (duplicate != null) _remove(duplicate.id);
    _notifications.insert(0, notification);
    _countArrival();
    _added.add(notification);
    notifyListeners();
    return notification.id;
  }

  /// Post a notification carrying infinite progress.
  ///
  /// Returns a [NotificationProgressController] the host uses to
  /// [NotificationProgressController.report] updates, and to end the
  /// progress with [NotificationProgressController.complete] or
  /// [NotificationProgressController.fail]. The notification is
  /// [severity], `info` by default; progress does not change it.
  ///
  /// When [cancellable] is `true`, the notification carries a Cancel
  /// primary action. Invoking it resolves
  /// [NotificationProgressController.cancellation] and closes the
  /// notification, as VS Code's `progressService.ts` does.
  ///
  /// The toast stays while the progress runs: active progress is sticky.
  NotificationProgressController showProgress({
    required String message,
    bool cancellable = false,
    NotificationSeverity severity = NotificationSeverity.info,
    String? source,
    NotificationPriority priority = NotificationPriority.normal,
  }) {
    final id = _mintId();
    final controller = NotificationProgressController(
      id: id,
      service: this,
      cancellable: cancellable,
    );
    final cancel = cancellable
        ? NotificationAction(label: 'Cancel', onInvoke: controller.cancel)
        : null;
    final notification = WorkbenchNotification(
      id: id,
      severity: severity,
      message: message,
      actions: List.unmodifiable([?cancel]),
      source: source,
      priority: _filtered(severity, priority),
      progressState: const NotificationProgressState.infinite(),
      createdAt: _now(),
      // ignore: deprecated_member_use_from_same_package
      cancellable: cancellable,
    );
    _notifications.insert(0, notification);
    _progressControllers[id] = controller;
    if (cancel != null) _cancelActions[id] = cancel;
    _countArrival();
    _added.add(notification);
    notifyListeners();
    return controller;
  }

  /// Close the notification with [id], if present.
  ///
  /// No-op when [id] does not match any live notification — callers
  /// commonly invoke this from a timer or action callback racing
  /// against an operator-initiated dismiss, and the service tolerates
  /// the double dismissal silently.
  void dismiss(Object id) {
    if (_remove(id)) notifyListeners();
  }

  /// Removing the last notification hides the center
  /// (`NotificationsCenter.onDidChangeNotification`).
  void _hideCenterWhenEmpty() {
    if (_notifications.isEmpty) _setCenterVisibleSilently(false);
  }

  /// Close every live notification.
  void clear() {
    if (_notifications.isEmpty) return;
    if (!_centerVisible) _unseenCount = 0;
    _notifications.clear();
    _hideCenterWhenEmpty();
    final controllers = _progressControllers.values.toList(growable: false);
    _progressControllers.clear();
    _cancelActions.clear();
    for (final controller in controllers) {
      controller.onExternalDismiss();
    }
    notifyListeners();
  }

  /// Returns the live [NotificationProgressController] for [id], if
  /// the notification's progress is still running.
  NotificationProgressController? progressControllerFor(Object id) =>
      _progressControllers[id];

  /// Internal — update the message and progress of a live progress
  /// notification in place. Used by
  /// [NotificationProgressController.report]. [progress] is a fraction
  /// of one unit of work. The notification's id and `createdAt` are
  /// preserved so the host widget updates without re-stacking.
  void updateProgress({
    required Object id,
    String? message,
    double? progress,
    required bool clearProgress,
  }) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1) return;
    final current = _notifications[index];
    final next = current.copyWith(
      message: message,
      progressState: clearProgress
          ? const NotificationProgressState.infinite()
          : progress == null
          ? current.progressState
          : NotificationProgressState.determinate(total: 1, worked: progress),
    );
    if (next == current) return;
    _notifications[index] = next;
    notifyListeners();
  }

  /// Internal — end the progress of a live notification in place. Used by
  /// [NotificationProgressController.complete] and
  /// [NotificationProgressController.fail]. [message] and [severity]
  /// replace the current ones when given, as VS Code's `updateMessage`
  /// and `updateSeverity` do; the notification stays in the list.
  void finishProgress({
    required Object id,
    String? message,
    NotificationSeverity? severity,
  }) {
    _progressControllers.remove(id);
    final cancel = _cancelActions.remove(id);
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1) return;
    final current = _notifications[index];
    _notifications[index] = current.copyWith(
      severity: severity,
      message: message,
      actions: cancel == null
          ? null
          : List.unmodifiable(
              current.actions.where((a) => !identical(a, cancel)),
            ),
      progressState: const NotificationProgressState.done(),
      cancellable: false,
    );
    notifyListeners();
  }

  /// Internal — end the progress of a live notification, replacing its
  /// severity and message.
  @Deprecated('Use finishProgress.')
  void replaceSeverity({
    required Object id,
    required NotificationSeverity severity,
    required String message,
  }) => finishProgress(id: id, severity: severity, message: message);

  /// Remove every notification with [id]. Returns whether any was
  /// removed. Does not notify.
  bool _remove(Object id) {
    final before = _notifications.length;
    _notifications.removeWhere((n) => n.id == id);
    _cancelActions.remove(id);
    _progressControllers.remove(id)?.onExternalDismiss();
    final removed = before - _notifications.length;
    if (removed == 0) return false;
    if (!_centerVisible) {
      _unseenCount = (_unseenCount - removed).clamp(0, _unseenCount);
    }
    _hideCenterWhenEmpty();
    return true;
  }

  /// VS Code's `NotificationViewItem.equals`: progress is never equal; a
  /// host-supplied id on either side decides alone; otherwise source,
  /// message and primary-action labels.
  static bool _isDuplicate(WorkbenchNotification a, WorkbenchNotification b) {
    if (a.hasProgress || b.hasProgress) return false;
    final aMinted = a.id is _NotificationId;
    final bMinted = b.id is _NotificationId;
    if (!aMinted || !bMinted) return a.id == b.id;
    if (a.source != b.source || a.message != b.message) return false;
    if (a.actions.length != b.actions.length) return false;
    for (var i = 0; i < a.actions.length; i++) {
      if (a.actions[i].label != b.actions[i].label) return false;
    }
    return true;
  }

  /// Mint a fresh opaque id. Ids are monotonically increasing
  /// integers wrapped in [Object] so callers cannot meaningfully
  /// arithmetic on them.
  Object _mintId() {
    final value = _nextId;
    _nextId += 1;
    return _NotificationId(value);
  }
}

/// Opaque identifier for a live notification. Wraps an int so the
/// public API exposes [Object] without callers depending on the
/// representation.
@immutable
class _NotificationId {
  final int value;
  const _NotificationId(this.value);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _NotificationId && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'NotificationId($value)';
}
