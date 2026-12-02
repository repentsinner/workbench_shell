import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import '../codicons.dart';
import '../layout_constants.dart';
import '../workbench_intents.dart';
import '../workbench_surface_treatment.dart';
import '../workbench_theme.dart';
import 'notification.dart';
import 'notification_center.dart';
import 'notification_service.dart';

/// The corner-radius ladder's 4px tier, as a `BorderRadius`. Every notification
/// *control* — the action buttons and the close button — takes this tier under
/// both treatments (§spec:design-size-ladders). The card surface does not: it
/// reads `WorkbenchSurfaceTreatment.notificationSurfaceRadius`, which is this
/// tier off the treatment and the card tier under it
/// (§spec:modern-ui-surfaces).
const BorderRadius _smallRadius = WorkbenchLayoutConstants.controlsRadius;

/// Overlay anchored to the bottom-right of the workbench that shows new
/// notifications from [NotificationService] as toasts.
///
/// Hosts mount this widget once inside `WorkbenchLayout` (typically
/// wrapped around the editor or layout so it covers the workbench
/// surfaces). A toast is a transient view of one notification: when it
/// times out it leaves the screen and the notification stays in the
/// service, for the center. VS Code's `notificationsToasts.ts` defines the
/// behaviour (SPEC §spec:notification-toasts):
///
/// - Each added notification toasts unless it is silent or the center is
///   open. At most three toasts arrive per 800ms; later arrivals go to the
///   center only.
/// - At most three toasts are visible, newest on top, and a stack takes at
///   most 0.618 of the available height. A toast pushed off screen comes
///   back when a newer one leaves.
/// - A toast times out after 10s (info), 12s (warning) or 15s (error).
///   When the timer fires, the toast stays if it is sticky, hovered or
///   focused, and re-arms; while the window is unfocused it waits for focus
///   and then re-arms.
/// - The close button closes the notification. Opening the center removes
///   every toast.
/// - A toast slides up and fades in over 300ms, ease-out.
///
/// The host also renders the notification center while
/// [NotificationService.isCenterVisible] holds, where a toast would sit
/// (SPEC §spec:notification-center-panel), and handles
/// [ShowNotificationsCenterIntent], [HideNotificationsCenterIntent],
/// [ToggleNotificationsCenterIntent] and [ClearAllNotificationsIntent] for
/// [child]. Escape closes the center or, with it closed, hides the toasts.
class NotificationHost extends StatefulWidget {
  /// Service whose notifications this host renders.
  final NotificationService service;

  /// Optional [child] rendered beneath the notification overlay.
  /// Typically the workbench layout itself.
  final Widget? child;

  /// Pixels reserved at the bottom edge before the toast stack begins.
  /// Callers that wrap the host around content containing a status bar
  /// (e.g. a workbench layout) should pass the status bar's height so
  /// toasts float above it instead of occluding it. The toast inset
  /// ([WorkbenchLayoutConstants.notificationToastInset], or
  /// [WorkbenchLayoutConstants.modernNotificationToastInset] under Modern
  /// UI) applies on top of this reservation.
  final double bottomInset;

  const NotificationHost({
    super.key,
    required this.service,
    this.child,
    this.bottomInset = 0,
  });

  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

/// One toast on screen: the notification it shows, its slide-in, its
/// timeout and the pointer and focus state the timeout consults.
class _Toast {
  _Toast({required this.id, required this.animation});

  final Object id;
  final AnimationController animation;
  final FocusNode focusNode = FocusNode(debugLabel: 'notification toast');
  Timer? timer;
  bool hovered = false;

  /// Whether the timeout fired while the window was unfocused, so it
  /// re-arms when focus returns.
  bool awaitingWindowFocus = false;

  void dispose() {
    timer?.cancel();
    animation.dispose();
    focusNode.dispose();
  }
}

class _NotificationHostState extends State<NotificationHost>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  /// Toasts, newest first.
  final List<_Toast> _toasts = <_Toast>[];

  StreamSubscription<WorkbenchNotification>? _additions;

  /// Whether the host window is focused. A timeout that fires while it is
  /// not waits for focus to return.
  bool _windowFocused = true;

  /// Arrivals counted in the running spam-protection window, and the timer
  /// that closes the window (VS Code's `IntervalCounter`).
  int _recentArrivals = 0;
  Timer? _spamWindow;

  /// Whether the notifications present at mount have been offered a toast.
  bool _seeded = false;

  /// [NotificationService.doNotDisturb] as of the last change seen.
  late bool _doNotDisturb = widget.service.doNotDisturb;

  /// The center intents (§spec:notification-center-panel), built once so a
  /// listener's subscription outlives rebuilds.
  late final Map<Type, Action<Intent>> _actions = {
    ShowNotificationsCenterIntent: CallbackAction<ShowNotificationsCenterIntent>(
      onInvoke: (_) => widget.service.showCenter(),
    ),
    HideNotificationsCenterIntent: CallbackAction<HideNotificationsCenterIntent>(
      onInvoke: (_) => widget.service.hideCenter(),
    ),
    ToggleNotificationsCenterIntent:
        CallbackAction<ToggleNotificationsCenterIntent>(
          onInvoke: (_) => widget.service.toggleCenter(),
        ),
    ClearAllNotificationsIntent: CallbackAction<ClearAllNotificationsIntent>(
      onInvoke: (_) => widget.service.clearAll(),
    ),
    _EscapeNotificationsIntent: _EscapeNotificationsAction(this),
  };

  /// Escape: `notifications.hideList` while the center is open, otherwise
  /// `notifications.hideToasts`.
  void _escape() {
    if (widget.service.isCenterVisible) {
      widget.service.hideCenter();
      return;
    }
    setState(_removeAllToasts);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _windowFocused = _isFocusedLifecycle(
      WidgetsBinding.instance.lifecycleState,
    );
    _subscribe(widget.service);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    _seedToasts();
  }

  @override
  void didUpdateWidget(covariant NotificationHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _unsubscribe(oldWidget.service);
      _removeAllToasts();
      _doNotDisturb = widget.service.doNotDisturb;
      _subscribe(widget.service);
      _seedToasts();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribe(widget.service);
    _removeAllToasts();
    _spamWindow?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final focused = _isFocusedLifecycle(state);
    if (focused == _windowFocused) return;
    _windowFocused = focused;
    if (!focused) return;
    for (final toast in _toasts) {
      if (!toast.awaitingWindowFocus) continue;
      toast.awaitingWindowFocus = false;
      _arm(toast);
    }
  }

  /// `AppLifecycleState.inactive` and `AppLifecycleState.paused`
  /// indicate the host window is no longer foregrounded. `resumed`
  /// brings us back; `hidden` and `detached` are treated as
  /// unfocused so timers don't tick on a backgrounded app.
  static bool _isFocusedLifecycle(AppLifecycleState? state) {
    if (state == null) return true;
    return state == AppLifecycleState.resumed;
  }

  void _subscribe(NotificationService service) {
    service.addListener(_handleServiceChanged);
    _additions = service.onNotificationAdded.listen(_handleAdded);
  }

  void _unsubscribe(NotificationService service) {
    service.removeListener(_handleServiceChanged);
    _additions?.cancel();
    _additions = null;
  }

  /// Offer a toast to every notification already in the service, oldest
  /// first so the newest lands on top.
  void _seedToasts() {
    for (final notification in widget.service.notifications.reversed) {
      _handleAdded(notification);
    }
  }

  /// `addToast`: a notification arrived. A re-shown notification that kept
  /// its id replaces its old toast.
  void _handleAdded(WorkbenchNotification notification) {
    _removeToast(notification.id);
    if (widget.service.isCenterVisible) return;
    if (notification.priority == NotificationPriority.silent) return;
    if (_countArrival() >
        WorkbenchLayoutConstants.notificationToastsMaxVisible) {
      return;
    }
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final toast = _Toast(
      id: notification.id,
      animation: AnimationController(
        vsync: this,
        duration: reduceMotion
            ? Duration.zero
            : WorkbenchLayoutConstants.notificationToastAnimationDuration,
      ),
    );
    _toasts.insert(0, toast);
    toast.animation.forward();
    _arm(toast);
  }

  /// Count an arrival against the spam-protection window, opening a new
  /// window when none is running. Returns the arrivals in the window.
  int _countArrival() {
    _spamWindow ??= Timer(
      WorkbenchLayoutConstants.notificationToastsSpamInterval,
      () {
        _spamWindow = null;
        _recentArrivals = 0;
      },
    );
    return ++_recentArrivals;
  }

  void _handleServiceChanged() {
    setState(() {
      // Turning Do Not Disturb on hides every toast
      // (`NotificationsToasts`, `onDidChangeFilter`).
      final doNotDisturb = widget.service.doNotDisturb;
      final enteredDoNotDisturb = doNotDisturb && !_doNotDisturb;
      _doNotDisturb = doNotDisturb;
      if (widget.service.isCenterVisible || enteredDoNotDisturb) {
        _removeAllToasts();
        return;
      }
      final live = {for (final n in widget.service.notifications) n.id};
      for (final toast in _toasts.toList()) {
        if (!live.contains(toast.id)) _removeToast(toast.id);
      }
    });
  }

  WorkbenchNotification? _notificationFor(Object id) {
    for (final notification in widget.service.notifications) {
      if (notification.id == id) return notification;
    }
    return null;
  }

  static Duration _timeoutFor(NotificationSeverity severity) {
    switch (severity) {
      case NotificationSeverity.warning:
        return WorkbenchLayoutConstants.notificationToastTimeoutWarning;
      case NotificationSeverity.error:
        return WorkbenchLayoutConstants.notificationToastTimeoutError;
      default:
        return WorkbenchLayoutConstants.notificationToastTimeoutInfo;
    }
  }

  /// `purgeNotification`: start the toast's timeout at its notification's
  /// severity.
  void _arm(_Toast toast) {
    final notification = _notificationFor(toast.id);
    if (notification == null) return;
    toast.timer?.cancel();
    toast.timer = Timer(
      _timeoutFor(notification.severity),
      () => _handleTimeout(toast),
    );
  }

  void _handleTimeout(_Toast toast) {
    toast.timer = null;
    final notification = _notificationFor(toast.id);
    if (notification == null || !mounted) return;
    if (!_windowFocused) {
      toast.awaitingWindowFocus = true;
      return;
    }
    if (notification.isSticky || toast.hovered || toast.focusNode.hasFocus) {
      _arm(toast);
      return;
    }
    // The toast leaves; the notification stays in the service.
    setState(() => _removeToast(toast.id));
  }

  void _removeToast(Object id) {
    final index = _toasts.indexWhere((t) => t.id == id);
    if (index == -1) return;
    _toasts.removeAt(index).dispose();
  }

  void _removeAllToasts() {
    for (final toast in _toasts) {
      toast.dispose();
    }
    _toasts.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    final inset = modernUI
        ? WorkbenchLayoutConstants.modernNotificationToastInset
        : WorkbenchLayoutConstants.notificationToastInset;
    final gap = modernUI
        ? WorkbenchLayoutConstants.modernNotificationToastGap
        : WorkbenchLayoutConstants.notificationToastGap;
    return NotificationHostScope(
      service: widget.service,
      toastsVisible: _toasts.isNotEmpty,
      child: Actions(
        actions: _actions,
        child: Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.escape):
                _EscapeNotificationsIntent(),
          },
          child: _buildOverlay(theme, inset, gap),
        ),
      ),
    );
  }

  Widget _buildOverlay(WorkbenchTheme theme, double inset, double gap) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // `computeMaxDimensions`: at most 450 wide and 8px clear of each
        // side; the height less the status bar and 12px top and bottom.
        final width = math.max(
          0.0,
          math.min(
            WorkbenchLayoutConstants.notificationCardWidth,
            constraints.maxWidth -
                2 * WorkbenchLayoutConstants.notificationToastsHorizontalPadding,
          ),
        );
        final availableHeight =
            constraints.maxHeight -
            widget.bottomInset -
            2 * WorkbenchLayoutConstants.notificationToastsVerticalPadding;
        // `NotificationsCenter.layout`: the list is at most 400 tall, and no
        // taller than the window less the header, the status bar and 12px
        // top and bottom.
        final centerListHeight = math.min(
          WorkbenchLayoutConstants.notificationCenterMaxHeight,
          availableHeight -
              WorkbenchLayoutConstants.notificationCenterHeaderHeight,
        );
        return Stack(
          children: [
            if (widget.child != null) Positioned.fill(child: widget.child!),
            if (_toasts.isNotEmpty)
              Positioned(
                right: inset,
                bottom: widget.bottomInset + inset,
                width: width,
                child: _ToastColumn(
                  gap: gap,
                  availableHeight: availableHeight,
                  children: [
                    for (final toast in _toasts)
                      if (_notificationFor(toast.id) case final notification?)
                        _ToastView(
                          key: ObjectKey(toast),
                          toast: toast,
                          notification: notification,
                          theme: theme,
                          onClose: () => widget.service.dismiss(toast.id),
                        ),
                  ],
                ),
              ),
            if (widget.service.isCenterVisible)
              Positioned(
                right: inset,
                bottom: widget.bottomInset + inset,
                width: width,
                child: KeyedSubtree(
                  key: const ValueKey('notification-center'),
                  child: NotificationCenterPanel(
                    service: widget.service,
                    maxListHeight: centerListHeight,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Escape over the workbench (VS Code binds it to `notifications.hideList`
/// and `notifications.hideToasts`). Private: the host binds it itself.
class _EscapeNotificationsIntent extends Intent {
  const _EscapeNotificationsIntent();
}

/// Disabled while neither the center nor a toast shows, so Escape reaches
/// any binding above the host.
class _EscapeNotificationsAction extends Action<_EscapeNotificationsIntent> {
  final _NotificationHostState host;

  _EscapeNotificationsAction(this.host);

  @override
  bool isEnabled(_EscapeNotificationsIntent intent) =>
      host.widget.service.isCenterVisible || host._toasts.isNotEmpty;

  @override
  Object? invoke(_EscapeNotificationsIntent intent) {
    host._escape();
    return null;
  }
}

/// One toast: the card, sliding up from its own height and fading in.
class _ToastView extends StatelessWidget {
  final _Toast toast;
  final WorkbenchNotification notification;
  final WorkbenchTheme theme;
  final VoidCallback onClose;

  const _ToastView({
    super.key,
    required this.toast,
    required this.notification,
    required this.theme,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: toast.animation,
      curve: Curves.easeOut,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curve),
      child: FadeTransition(
        opacity: curve,
        child: Focus(
          focusNode: toast.focusNode,
          canRequestFocus: false,
          skipTraversal: true,
          child: _NotificationCard(
            notification: notification,
            theme: theme,
            onDismiss: onClose,
            onHoverChanged: (hovered) => toast.hovered = hovered,
          ),
        ),
      ),
    );
  }
}

/// Lays toasts out top to bottom, newest first, and shows those that fit:
/// at most [WorkbenchLayoutConstants.notificationToastsMaxVisible], the
/// first within [availableHeight] and the stack within
/// [WorkbenchLayoutConstants.notificationToastsStackHeightRatio] of it
/// (`layoutContainer` in VS Code's `notificationsToasts.ts`). A toast that
/// does not fit stays mounted, unpainted, so it can come back when a newer
/// toast leaves.
class _ToastColumn extends MultiChildRenderObjectWidget {
  final double gap;
  final double availableHeight;

  const _ToastColumn({
    required this.gap,
    required this.availableHeight,
    required super.children,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderToastColumn(gap: gap, availableHeight: availableHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderToastColumn renderObject,
  ) {
    renderObject
      ..gap = gap
      ..availableHeight = availableHeight;
  }
}

class _ToastParentData extends ContainerBoxParentData<RenderBox> {
  bool visible = false;
}

class _RenderToastColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ToastParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ToastParentData> {
  _RenderToastColumn({required this._gap, required this._availableHeight});

  double _gap;
  set gap(double value) {
    if (_gap == value) return;
    _gap = value;
    markNeedsLayout();
  }

  double _availableHeight;
  set availableHeight(double value) {
    if (_availableHeight == value) return;
    _availableHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ToastParentData) {
      child.parentData = _ToastParentData();
    }
  }

  @override
  void performLayout() {
    final childConstraints = BoxConstraints.tightFor(
      width: constraints.maxWidth,
    );
    var singleBudget = _availableHeight;
    var stackBudget =
        _availableHeight *
        WorkbenchLayoutConstants.notificationToastsStackHeightRatio;
    var visibleCount = 0;
    var y = 0.0;
    var first = true;
    var child = firstChild;
    while (child != null) {
      child.layout(childConstraints, parentUsesSize: true);
      final parentData = child.parentData! as _ToastParentData;
      final height = child.size.height + (first ? 0 : _gap);
      first = false;
      // Every toast draws down both budgets, shown or not, as upstream's
      // loop does.
      singleBudget -= height;
      stackBudget -= height;
      final fits = visibleCount == 0 ? singleBudget >= 0 : stackBudget >= 0;
      parentData.visible =
          visibleCount < WorkbenchLayoutConstants.notificationToastsMaxVisible &&
          fits;
      if (parentData.visible) {
        if (visibleCount > 0) y += _gap;
        parentData.offset = Offset(0, y);
        y += child.size.height;
        visibleCount++;
      }
      child = parentData.nextSibling;
    }
    size = constraints.constrain(Size(constraints.maxWidth, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    var child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as _ToastParentData;
      if (parentData.visible) {
        context.paintChild(child, parentData.offset + offset);
      }
      child = parentData.nextSibling;
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var child = lastChild;
    while (child != null) {
      final parentData = child.parentData! as _ToastParentData;
      if (parentData.visible) {
        final hit = result.addWithPaintOffset(
          offset: parentData.offset,
          position: position,
          hitTest: (result, transformed) =>
              child!.hitTest(result, position: transformed),
        );
        if (hit) return true;
      }
      child = parentData.previousSibling;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    var child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as _ToastParentData;
      if (parentData.visible) visitor(child);
      child = parentData.nextSibling;
    }
  }
}

/// A single notification card. Renders the severity icon, message,
/// optional actions, and a close button. Reports pointer hover so the
/// host can hold the toast's timeout.
class _NotificationCard extends StatelessWidget {
  final WorkbenchNotification notification;
  final WorkbenchTheme theme;
  final VoidCallback onDismiss;
  final ValueChanged<bool> onHoverChanged;

  const _NotificationCard({
    required this.notification,
    required this.theme,
    required this.onDismiss,
    required this.onHoverChanged,
  });

  @override
  Widget build(BuildContext context) {
    final severity = visibleNotificationSeverity(notification.severity);
    final severityColor = theme.severityForeground(severity);
    // The card is a card surface: the treatment rounds it at the same tier a
    // workbench part takes (§spec:modern-ui-surfaces). The clip and the fill
    // share the value.
    final cardRadius = WorkbenchSurfaceTreatment.notificationSurfaceRadius(
      context,
    );
    // Material ancestor: the card lives inside an Overlay-style Stack
    // with no Material in the parent chain, so descendant Text widgets
    // would render with the debug "missing default text style" yellow
    // double-underline. A transparent Material restores DefaultTextStyle
    // without contributing its own visual chrome.
    return Material(
      type: MaterialType.transparency,
      child: MouseRegion(
        onEnter: (_) => onHoverChanged(true),
        onExit: (_) => onHoverChanged(false),
        child: ClipRRect(
          borderRadius: cardRadius,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.notificationBackground,
              borderRadius: cardRadius,
              border: Border.all(color: theme.notificationBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                WorkbenchLayoutConstants.spacingSize120,
                WorkbenchLayoutConstants.spacingSize80,
                WorkbenchLayoutConstants.spacingSize80,
                WorkbenchLayoutConstants.spacingSize80,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        notificationSeverityIcon(severity),
                        color: severityColor,
                        size: WorkbenchLayoutConstants
                            .iconNotificationSeverity,
                      ),
                      const SizedBox(
                        width: WorkbenchLayoutConstants.spacingSize80,
                      ),
                      Expanded(
                        child: Padding(
                          // Match the icon's optical baseline so
                          // the message text sits next to the
                          // glyph rather than against the top of
                          // the icon box.
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            notification.message,
                            style: theme.bodyText.copyWith(
                              color: theme.notificationForeground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: WorkbenchLayoutConstants.spacingSize80,
                      ),
                      _CloseButton(
                        color: theme.notificationCloseForeground,
                        onTap: onDismiss,
                      ),
                    ],
                  ),
                  if (notification.hasActiveProgress) ...[
                    const SizedBox(
                      height: WorkbenchLayoutConstants.spacingSize80,
                    ),
                    _ProgressIndicatorRow(
                      value: notification.progressState?.fraction,
                      theme: theme,
                    ),
                  ],
                  if (notification.actions.isNotEmpty) ...[
                    const SizedBox(
                      height: WorkbenchLayoutConstants.spacingSize80,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: WorkbenchLayoutConstants.spacingSize80,
                        runSpacing:
                            WorkbenchLayoutConstants.spacingSize40,
                        children: [
                          for (final action in notification.actions)
                            _ActionButton(
                              action: action,
                              theme: theme,
                              onInvoke: () {
                                // Run host callback first, then
                                // close in the same frame unless
                                // the action keeps the
                                // notification open
                                // (SPEC §spec:notification-model).
                                action.onInvoke();
                                if (!action.keepOpen) onDismiss();
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;
  const _CloseButton({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: _smallRadius,
        child: Padding(
          padding: const EdgeInsets.all(WorkbenchLayoutConstants.spacingSize20),
          child: Icon(
            Codicons.close,
            size: WorkbenchLayoutConstants.iconMd,
            color: color,
            semanticLabel: 'Dismiss notification',
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final NotificationAction action;
  final WorkbenchTheme theme;
  final VoidCallback onInvoke;
  const _ActionButton({
    required this.action,
    required this.theme,
    required this.onInvoke,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.notificationActionBackground,
      borderRadius: _smallRadius,
      child: InkWell(
        onTap: onInvoke,
        borderRadius: _smallRadius,
        hoverColor: theme.notificationActionHoverBackground,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WorkbenchLayoutConstants.spacingSize120,
            vertical: WorkbenchLayoutConstants.spacingSize40,
          ),
          child: Text(
            action.label,
            style: theme.buttonTextStyle.copyWith(
              color: theme.notificationActionForeground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Progress indicator inside a card whose progress is running.
/// Renders a [LinearProgressIndicator] driven by [value] — determinate
/// when [value] is non-null, indeterminate otherwise. Theme tokens
/// come from `notificationProgressTrack`/`notificationProgressFill`
/// so the indicator stays consistent with workbench progress chrome.
class _ProgressIndicatorRow extends StatelessWidget {
  final double? value;
  final WorkbenchTheme theme;

  const _ProgressIndicatorRow({required this.value, required this.theme});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        WorkbenchLayoutConstants.notificationProgressBarHeight / 2,
      ),
      child: SizedBox(
        height: WorkbenchLayoutConstants.notificationProgressBarHeight,
        child: LinearProgressIndicator(
          value: value,
          minHeight: WorkbenchLayoutConstants.notificationProgressBarHeight,
          backgroundColor: theme.notificationProgressTrack,
          valueColor: AlwaysStoppedAnimation<Color>(
            theme.notificationProgressFill,
          ),
        ),
      ),
    );
  }
}

/// What a mounted [NotificationHost] tells the workbench beneath it: the
/// service, and whether any toast shows. `WorkbenchStatusBar` reads it to
/// render the bell (§spec:notification-bell).
@internal
class NotificationHostScope extends InheritedWidget {
  /// The host's service.
  final NotificationService service;

  /// Whether at least one toast is on screen.
  final bool toastsVisible;

  const NotificationHostScope({
    super.key,
    required this.service,
    required this.toastsVisible,
    required super.child,
  });

  /// The nearest host's scope, or null when no host is mounted above
  /// [context].
  static NotificationHostScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NotificationHostScope>();

  @override
  bool updateShouldNotify(NotificationHostScope oldWidget) =>
      service != oldWidget.service || toastsVisible != oldWidget.toastsVisible;
}
