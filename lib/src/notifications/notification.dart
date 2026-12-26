import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Severity for a [Notification].
///
/// Selects the severity icon, its colour and the toast timeout. VS Code
/// has three visible severities (`severity.ts`); progress is orthogonal
/// to severity and lives on [WorkbenchNotification.progressState]
/// (SPEC §spec:notification-model).
enum NotificationSeverity {
  /// Neutral informational notice.
  info,

  /// Positive completion notice. Renders as [info].
  @Deprecated(
    'VS Code has no success severity; it renders as info. '
    'Use NotificationSeverity.info.',
  )
  success,

  /// Recoverable issue the operator should see.
  warning,

  /// Failure condition.
  error,

  /// In-flight task. Renders as [info].
  @Deprecated(
    'Progress is orthogonal to severity. Use NotificationService.showProgress, '
    'which returns a controller over an info notification carrying progress.',
  )
  progress,
}

/// The persistence rule of the toast-stack API.
@Deprecated(
  'Toast persistence follows WorkbenchNotification.isSticky, not severity.',
)
extension NotificationSeverityPersistence on NotificationSeverity {
  /// Whether this severity persists until manually dismissed.
  bool get persists =>
      this == NotificationSeverity.warning ||
      this == NotificationSeverity.error ||
      this == NotificationSeverity.progress;
}

/// Whether a notification may surface as a toast
/// (`NotificationPriority` in VS Code's `notification.ts`).
enum NotificationPriority {
  /// The notification is eligible for a toast.
  normal,

  /// The notification goes to the center without a toast.
  silent,
}

/// Progress carried by a [WorkbenchNotification]: infinite, a total with
/// work reported against it, or done (`INotificationViewItemProgressState`
/// in VS Code's `notifications.ts`).
@immutable
class NotificationProgressState extends Equatable {
  /// Whether the progress is indeterminate.
  final bool infinite;

  /// Total units of work, or `null` when not determinate.
  final double? total;

  /// Units of work reported against [total], or `null` when not
  /// determinate.
  final double? worked;

  /// Whether the progress has finished.
  final bool done;

  /// Indeterminate progress.
  const NotificationProgressState.infinite()
    : infinite = true,
      total = null,
      worked = null,
      done = false;

  /// Determinate progress: [worked] units of [total].
  const NotificationProgressState.determinate({
    required double this.total,
    double this.worked = 0,
  }) : infinite = false,
       done = false;

  /// Finished progress. The notification keeps its message and severity.
  const NotificationProgressState.done()
    : infinite = false,
      total = null,
      worked = null,
      done = true;

  /// Whether the progress is running (`hasActiveProgress`).
  bool get isActive =>
      !done && (infinite || total != null || worked != null);

  /// [worked] over [total], clamped to `[0, 1]`, or `null` when the
  /// progress is not determinate.
  double? get fraction {
    final total = this.total;
    if (total == null || total <= 0) return null;
    return ((worked ?? 0) / total).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [infinite, total, worked, done];
}

/// A button rendered inside a notification.
///
/// Invoking the action runs [onInvoke] and closes the notification,
/// unless [keepOpen] is set (VS Code's `ChoiceAction.keepOpen`,
/// SPEC §spec:notification-model).
class NotificationAction extends Equatable {
  /// Button label, rendered as the host supplies it.
  final String label;

  /// Callback invoked when the operator taps the action.
  final VoidCallback onInvoke;

  /// Whether the notification stays open after the action runs.
  final bool keepOpen;

  const NotificationAction({
    required this.label,
    required this.onInvoke,
    this.keepOpen = false,
  });

  @override
  List<Object?> get props => [label, onInvoke, keepOpen];
}

/// A live notification managed by [NotificationService].
///
/// Identity is [id]: minted by the service, or supplied by the host to
/// [NotificationService.show]. A [NotificationProgressController] updates
/// its notification in place under the same [id].
///
/// Named `WorkbenchNotification` rather than `Notification` to avoid
/// colliding with Flutter's framework `Notification` class (the
/// ancestor for `NotificationListener` bubbling). Consumers importing
/// both `package:flutter/widgets.dart` and
/// `package:workbench_shell/workbench_shell.dart` would otherwise hit
/// an ambiguous-import error.
@immutable
class WorkbenchNotification extends Equatable {
  /// Identifier returned by [NotificationService.show]. Stable for the
  /// lifetime of the notification.
  final Object id;

  /// Severity. Selects the icon, its colour and the toast timeout.
  final NotificationSeverity severity;

  /// Operator-facing message. Plain text; the host widget owns
  /// rendering and wrapping.
  final String message;

  /// Primary actions, rendered as buttons with the first one prominent.
  final List<NotificationAction> actions;

  /// Secondary actions, reached through a "More Actions…" menu.
  final List<NotificationAction> secondaryActions;

  /// Optional label naming the origin, shown as "Source: {label}".
  final String? source;

  /// Whether the caller marked the notification sticky. See [isSticky]
  /// for the full rule.
  final bool sticky;

  /// Whether the notification may surface as a toast.
  final NotificationPriority priority;

  /// Progress carried by the notification, or `null` when it never
  /// carried any.
  final NotificationProgressState? progressState;

  /// Wall-clock instant the notification was created.
  final DateTime createdAt;

  /// Whether the notification came from a cancellable
  /// [NotificationService.showProgress] whose progress is still running.
  @Deprecated('A cancellable progress carries a Cancel action in actions.')
  final bool cancellable;

  WorkbenchNotification({
    required this.id,
    required this.severity,
    required this.message,
    required this.createdAt,
    this.actions = const [],
    this.secondaryActions = const [],
    this.source,
    this.sticky = false,
    this.priority = NotificationPriority.normal,
    NotificationProgressState? progressState,
    @Deprecated('Use progressState.') double? progress,
    @Deprecated('A cancellable progress carries a Cancel action in actions.')
    this.cancellable = false,
  }) : progressState =
           progressState ??
           (progress == null
               ? null
               : NotificationProgressState.determinate(
                   total: 1,
                   worked: progress,
                 ));

  /// Progress as a fraction in `[0, 1]`, or `null` when the progress is
  /// indeterminate, done or absent.
  @Deprecated('Use progressState.')
  double? get progress => progressState?.fraction;

  /// Whether the notification ever carried progress. Such a notification
  /// is never a duplicate of another.
  bool get hasProgress => progressState != null;

  /// Whether the notification's progress is running.
  bool get hasActiveProgress => progressState?.isActive ?? false;

  /// Whether a toast of this notification never times out: the caller
  /// marked it so, it is an error with primary actions, or its progress
  /// is running (`sticky` in VS Code's `notifications.ts`).
  bool get isSticky =>
      sticky ||
      (severity == NotificationSeverity.error && actions.isNotEmpty) ||
      hasActiveProgress;

  /// Return a copy with selected fields replaced.
  WorkbenchNotification copyWith({
    NotificationSeverity? severity,
    String? message,
    List<NotificationAction>? actions,
    List<NotificationAction>? secondaryActions,
    Object? source = _sentinel,
    bool? sticky,
    NotificationPriority? priority,
    Object? progressState = _sentinel,
    @Deprecated('Use progressState.') Object? progress = _sentinel,
    bool? cancellable,
  }) {
    final NotificationProgressState? nextProgress;
    if (!identical(progressState, _sentinel)) {
      nextProgress = progressState as NotificationProgressState?;
    } else if (!identical(progress, _sentinel)) {
      final fraction = progress as double?;
      nextProgress = fraction == null
          ? null
          : NotificationProgressState.determinate(total: 1, worked: fraction);
    } else {
      nextProgress = this.progressState;
    }
    return WorkbenchNotification(
      id: id,
      severity: severity ?? this.severity,
      message: message ?? this.message,
      actions: actions ?? this.actions,
      secondaryActions: secondaryActions ?? this.secondaryActions,
      source: identical(source, _sentinel) ? this.source : source as String?,
      sticky: sticky ?? this.sticky,
      priority: priority ?? this.priority,
      createdAt: createdAt,
      progressState: nextProgress,
      // ignore: deprecated_member_use_from_same_package
      cancellable: cancellable ?? this.cancellable,
    );
  }

  @override
  List<Object?> get props => [
    id,
    severity,
    message,
    actions,
    secondaryActions,
    source,
    sticky,
    priority,
    createdAt,
    progressState,
    // ignore: deprecated_member_use_from_same_package
    cancellable,
  ];
}

/// Sentinel so [WorkbenchNotification.copyWith] can distinguish
/// "leave unchanged" from "clear to null".
const Object _sentinel = Object();
