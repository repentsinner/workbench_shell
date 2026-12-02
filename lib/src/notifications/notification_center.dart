import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import '../codicons.dart';
import '../layout_constants.dart';
import '../theming/hover_style.dart';
import '../workbench_surface_treatment.dart';
import '../workbench_theme.dart';
import '../workbench_view_menu.dart';
import 'notification.dart';
import 'notification_service.dart';

/// The notification center panel: a header with Clear All, Do Not Disturb
/// and Hide over the
/// list of every notification, newest first
/// (§spec:notification-center-panel). `NotificationHost` positions it while
/// [NotificationService.isCenterVisible] holds.
///
/// After VS Code's `notificationsCenter.ts` (header and toolbar),
/// `notificationsViewer.ts` (rows) and `notificationsCommands.ts` (row keys)
/// at 1.148.0. Internal: hosts open it through the service or the
/// notification intents.
@internal
class NotificationCenterPanel extends StatefulWidget {
  /// The service whose notifications the panel lists.
  final NotificationService service;

  /// The tallest the list beneath the header may grow.
  final double maxListHeight;

  const NotificationCenterPanel({
    super.key,
    required this.service,
    required this.maxListHeight,
  });

  @override
  State<NotificationCenterPanel> createState() =>
      _NotificationCenterPanelState();
}

class _NotificationCenterPanelState extends State<NotificationCenterPanel> {
  /// Notifications the operator expanded. A notification with primary
  /// actions is always expanded and never lands here
  /// (`NotificationViewItem.canCollapse`).
  final Set<Object> _expanded = <Object>{};

  /// One focus node per listed notification, so keys can move between rows.
  final Map<Object, FocusNode> _rowNodes = <Object, FocusNode>{};

  final FocusScopeNode _scope = FocusScopeNode(
    debugLabel: 'notification center',
  );

  /// Focus held before the center opened, restored when it closes with focus
  /// inside (`NotificationsCenter.hide`).
  FocusNode? _previousFocus;

  /// Whether focus is anywhere in the list, which reveals every row's
  /// toolbar (`.monaco-list:focus-within`).
  bool _listFocused = false;

  @override
  void initState() {
    super.initState();
    _previousFocus = FocusManager.instance.primaryFocus;
    // `show()` focuses the first row.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final first = widget.service.notifications.firstOrNull;
      final node = first == null ? null : _rowNodes[first.id];
      (node ?? _scope).requestFocus();
    });
  }

  @override
  void dispose() {
    final previous = _previousFocus;
    if (_scope.hasFocus && previous != null && previous.context != null) {
      previous.requestFocus();
    }
    for (final node in _rowNodes.values) {
      node.dispose();
    }
    _scope.dispose();
    super.dispose();
  }

  FocusNode _nodeFor(Object id) => _rowNodes.putIfAbsent(
    id,
    () => FocusNode(debugLabel: 'notification center row'),
  );

  /// Drop the state of notifications no longer listed.
  void _prune(List<WorkbenchNotification> notifications) {
    final live = {for (final n in notifications) n.id};
    _expanded.removeWhere((id) => !live.contains(id));
    final gone = _rowNodes.keys.where((id) => !live.contains(id)).toList();
    for (final id in gone) {
      final node = _rowNodes.remove(id)!;
      // Hand focus to a neighbour before the node goes, so keys keep working.
      if (node.hasFocus && notifications.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final first = widget.service.notifications.firstOrNull;
          if (first != null) _rowNodes[first.id]?.requestFocus();
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => node.dispose());
    }
  }

  void _setExpanded(Object id, bool expanded) {
    setState(() {
      if (expanded) {
        _expanded.add(id);
      } else {
        _expanded.remove(id);
      }
    });
  }

  void _focusAdjacent(int index, int step) {
    final notifications = widget.service.notifications;
    final next = index + step;
    if (next < 0 || next >= notifications.length) return;
    _rowNodes[notifications[next].id]?.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    final radius = WorkbenchSurfaceTreatment.notificationSurfaceRadius(context);
    final notifications = widget.service.notifications;
    _prune(notifications);
    return FocusScope(
      node: _scope,
      child: Material(
        type: MaterialType.transparency,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.notificationBackground,
            borderRadius: radius,
            border: Border.all(color: theme.notificationCenterBorder),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  service: widget.service,
                  theme: theme,
                  modernUI: modernUI,
                ),
                if (notifications.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: widget.maxListHeight.clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: Focus(
                      skipTraversal: true,
                      canRequestFocus: false,
                      onFocusChange: (focused) =>
                          setState(() => _listFocused = focused),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (final (i, n) in notifications.indexed)
                            _Row(
                              key: ObjectKey(n.id),
                              notification: n,
                              focusNode: _nodeFor(n.id),
                              theme: theme,
                              modernUI: modernUI,
                              last: i == notifications.length - 1,
                              expandedByOperator: _expanded.contains(n.id),
                              listFocused: _listFocused,
                              onExpandedChanged: (e) => _setExpanded(n.id, e),
                              onClose: () => widget.service.dismiss(n.id),
                              onFocusAdjacent: (step) =>
                                  _focusAdjacent(i, step),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 35px header: the title, then Clear All, Do Not Disturb and Hide
/// (`notificationsCenter.ts` `create`, `notificationsCenter.css`).
class _Header extends StatelessWidget {
  final NotificationService service;
  final WorkbenchTheme theme;
  final bool modernUI;

  const _Header({
    required this.service,
    required this.theme,
    required this.modernUI,
  });

  @override
  Widget build(BuildContext context) {
    final empty = service.notifications.isEmpty;
    // Upstream's strings are "Notifications" and "No new notifications".
    // Base `notificationsCenter.css` uppercases them; Modern UI's
    // `fontRamp.css` capitalizes each word instead, at the part-title tier
    // and semibold.
    final String title;
    if (modernUI) {
      title = empty ? 'No New Notifications' : 'Notifications';
    } else {
      title = empty ? 'NO NEW NOTIFICATIONS' : 'NOTIFICATIONS';
    }
    final style =
        (modernUI
                ? theme.sidebarOrPanelHeading
                : theme.baseSidebarOrPanelHeading)
            .copyWith(color: theme.notificationCenterHeaderForeground);
    final actions = <Widget>[
      _ToolbarAction(
        icon: Codicons.clearAll,
        tooltip: 'Clear All Notifications',
        color: theme.notificationCenterHeaderForeground,
        onPressed: service.canClearAll ? service.clearAll : null,
      ),
      // Upstream's `ConfigureDoNotDisturbAction` opens a menu whose first
      // entry toggles the mode and whose others filter by source. Per-source
      // filters are out of scope, so the button toggles directly and wears
      // that entry's label.
      _ToolbarAction(
        icon: Codicons.bellSlash,
        tooltip: service.doNotDisturb
            ? 'Disable Do Not Disturb Mode'
            : 'Enable Do Not Disturb Mode',
        color: theme.notificationCenterHeaderForeground,
        onPressed: service.toggleDoNotDisturb,
      ),
      _ToolbarAction(
        icon: Codicons.chevronDown,
        tooltip: 'Hide Notifications',
        color: theme.notificationCenterHeaderForeground,
        onPressed: service.hideCenter,
      ),
    ];
    return ColoredBox(
      key: const ValueKey('notification-center-header'),
      color: theme.notificationCenterHeaderBackground,
      child: SizedBox(
        height: WorkbenchLayoutConstants.notificationCenterHeaderHeight,
        child: Padding(
          padding: EdgeInsets.only(
            left: WorkbenchLayoutConstants.spacingSize80,
            right: modernUI
                ? WorkbenchLayoutConstants.spacingSize20
                : WorkbenchLayoutConstants.notificationRowInset,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ..._spaced(actions),
            ],
          ),
        ),
      ),
    );
  }
}

/// Action-bar spacing: 4px after every item and 4px before the first
/// (`notificationsActions.css`).
List<Widget> _spaced(List<Widget> actions) => [
  if (actions.isNotEmpty)
    const SizedBox(width: WorkbenchLayoutConstants.spacingSize40),
  for (final action in actions) ...[
    action,
    const SizedBox(width: WorkbenchLayoutConstants.spacingSize40),
  ],
];

/// One 22px icon action in a toolbar, hovering to `toolbar.hoverBackground`.
class _ToolbarAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  const _ToolbarAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    return IconButton(
      icon: Icon(icon, size: WorkbenchLayoutConstants.iconMd),
      color: color,
      disabledColor: color.withValues(alpha: color.a * _disabledOpacity),
      style: toolbarHoverStyle(theme, foreground: color),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(_toolbarActionPadding),
      constraints: const BoxConstraints(),
      onPressed: onPressed,
    );
  }
}

/// `.monaco-action-bar .action-item.disabled { opacity: 0.4 }`.
const double _disabledOpacity = 0.4;

/// The padding that grows a 16px codicon to the 22px action box
/// (`.monaco-action-bar .action-label { padding: 3px }`).
const double _toolbarActionPadding =
    (WorkbenchLayoutConstants.notificationRowLineHeight -
        WorkbenchLayoutConstants.iconMd) /
    2;

/// One notification in the center (`NotificationRenderer`,
/// `NotificationTemplateRenderer`).
class _Row extends StatefulWidget {
  final WorkbenchNotification notification;
  final FocusNode focusNode;
  final WorkbenchTheme theme;
  final bool modernUI;
  final bool last;
  final bool expandedByOperator;
  final bool listFocused;
  final ValueChanged<bool> onExpandedChanged;
  final VoidCallback onClose;
  final ValueChanged<int> onFocusAdjacent;

  const _Row({
    super.key,
    required this.notification,
    required this.focusNode,
    required this.theme,
    required this.modernUI,
    required this.last,
    required this.expandedByOperator,
    required this.listFocused,
    required this.onExpandedChanged,
    required this.onClose,
    required this.onFocusAdjacent,
  });

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _hovered = false;
  bool _focused = false;

  WorkbenchNotification get _n => widget.notification;

  /// `canCollapse`: a notification with primary actions stays expanded.
  bool get _canCollapse => _n.actions.isEmpty;

  double get _rowHeight => widget.modernUI
      ? WorkbenchLayoutConstants.modernNotificationRowHeight
      : WorkbenchLayoutConstants.notificationRowHeight;

  void _toggle() => widget.onExpandedChanged(!widget.expandedByOperator);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    // `notification.clear`: Delete, Cmd+Backspace on macOS.
    final clears = mac
        ? key == LogicalKeyboardKey.backspace && keyboard.isMetaPressed
        : key == LogicalKeyboardKey.delete;
    if (clears) {
      if (!_n.hasActiveProgress) widget.onClose();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      if (_canCollapse) widget.onExpandedChanged(true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (_canCollapse) widget.onExpandedChanged(false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      if (_canCollapse) _toggle();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      widget.onFocusAdjacent(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      widget.onFocusAdjacent(-1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final modernUI = widget.modernUI;
    final messageStyle = theme.bodyText.copyWith(
      color: theme.notificationForeground,
      height:
          WorkbenchLayoutConstants.notificationRowLineHeight /
          (theme.bodyText.fontSize ??
              WorkbenchLayoutConstants.notificationRowLineHeight),
    );
    final verticalPadding = modernUI
        ? WorkbenchLayoutConstants.spacingSize60
        : WorkbenchLayoutConstants.spacingSize100;
    final horizontalPadding = modernUI
        ? WorkbenchLayoutConstants.spacingSize20
        : WorkbenchLayoutConstants.notificationRowInset;

    final row = LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth - 2 * horizontalPadding;
        final iconWidth = modernUI
            ? WorkbenchLayoutConstants.spacingSize60 +
                  WorkbenchLayoutConstants.iconMd +
                  WorkbenchLayoutConstants.spacingSize80
            : WorkbenchLayoutConstants.spacingSize40 +
                  WorkbenchLayoutConstants.iconMd +
                  WorkbenchLayoutConstants.spacingSize40;
        // Measure against the toolbar a collapsible row could show, so
        // revealing the toolbar never flips the answer.
        final reserved = _toolbarWidth(
          secondary: _n.secondaryActions.isNotEmpty,
          expandCollapse: _canCollapse,
          close: !_n.hasActiveProgress,
        );
        final painter =
            TextPainter(
              text: TextSpan(text: _n.message, style: messageStyle),
              maxLines: 1,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(
              maxWidth: (contentWidth - iconWidth - reserved).clamp(
                0,
                double.infinity,
              ),
            );
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        final hasSource = _n.source != null;
        // `getHeight`: an expansion that would add nothing collapses back.
        final expanded =
            !_canCollapse ||
            (widget.expandedByOperator && (hasSource || overflows));
        final showExpandCollapse =
            _canCollapse && (expanded || hasSource || overflows);
        final toolbarVisible =
            _hovered || _focused || widget.listFocused || expanded;
        final hasDetails = expanded && (hasSource || _n.actions.isNotEmpty);

        final toolbar = <Widget>[
          if (_n.secondaryActions.isNotEmpty)
            _MoreActions(notification: _n, theme: theme),
          if (showExpandCollapse)
            _ToolbarAction(
              icon: expanded ? Codicons.chevronDown : Codicons.chevronUp,
              tooltip: expanded
                  ? 'Collapse Notification'
                  : 'Expand Notification',
              color: theme.notificationForeground,
              onPressed: () => widget.onExpandedChanged(!expanded),
            ),
          if (!_n.hasActiveProgress)
            _ToolbarAction(
              icon: Codicons.close,
              tooltip: 'Clear Notification',
              color: theme.notificationForeground,
              onPressed: widget.onClose,
            ),
        ];

        final message = Text(
          _n.message,
          style: messageStyle,
          maxLines: expanded ? null : 1,
          softWrap: expanded,
          overflow: expanded ? TextOverflow.clip : TextOverflow.ellipsis,
        );
        final mainRow = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: modernUI
                    ? WorkbenchLayoutConstants.spacingSize60
                    : WorkbenchLayoutConstants.spacingSize40,
                right: modernUI
                    ? WorkbenchLayoutConstants.spacingSize80
                    : WorkbenchLayoutConstants.spacingSize40,
              ),
              child: SizedBox(
                width: WorkbenchLayoutConstants.iconMd,
                height: WorkbenchLayoutConstants.notificationRowLineHeight,
                child: OverflowBox(
                  maxWidth: double.infinity,
                  child: Icon(
                    notificationSeverityIcon(_n.severity),
                    color: theme.severityForeground(
                      visibleNotificationSeverity(_n.severity),
                    ),
                    size: modernUI
                        ? WorkbenchLayoutConstants.iconMd
                        : WorkbenchLayoutConstants.iconNotificationSeverity,
                  ),
                ),
              ),
            ),
            Expanded(
              child: overflows && !expanded
                  ? Tooltip(message: _n.message, child: message)
                  : message,
            ),
            if (toolbarVisible && toolbar.isNotEmpty)
              SizedBox(
                height: WorkbenchLayoutConstants.notificationRowLineHeight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _spaced(toolbar),
                ),
              ),
          ],
        );

        final content = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: WorkbenchLayoutConstants.notificationRowLineHeight,
                ),
                child: mainRow,
              ),
              if (hasDetails)
                SizedBox(
                  height: _rowHeight,
                  child: _Details(
                    notification: _n,
                    theme: theme,
                    modernUI: modernUI,
                    onClose: widget.onClose,
                  ),
                ),
            ],
          ),
        );

        return SizedBox(
          height: expanded ? null : _rowHeight,
          child: Stack(
            children: [
              content,
              if (_n.hasActiveProgress)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height:
                      WorkbenchLayoutConstants.notificationProgressBarHeight,
                  child: LinearProgressIndicator(
                    value: _n.progressState?.fraction,
                    minHeight:
                        WorkbenchLayoutConstants.notificationProgressBarHeight,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.notificationProgressFill,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );

    return KeyedSubtree(
      key: const ValueKey('notification-center-row'),
      child: Focus(
        focusNode: widget.focusNode,
        onKeyEvent: _onKey,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: ListenableBuilder(
            listenable: widget.focusNode,
            builder: (context, child) => DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: widget.focusNode.hasPrimaryFocus
                    ? Border.all(color: theme.focusBorder)
                    : widget.last
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: theme.notificationCenterRowBorder,
                        ),
                      ),
              ),
              child: child,
            ),
            child: row,
          ),
        ),
      ),
    );
  }

  /// Width of a row toolbar holding the given actions, spacing included.
  static double _toolbarWidth({
    required bool secondary,
    required bool expandCollapse,
    required bool close,
  }) {
    final count = [secondary, expandCollapse, close].where((b) => b).length;
    if (count == 0) return 0;
    return count * WorkbenchLayoutConstants.notificationRowLineHeight +
        (count + 1) * WorkbenchLayoutConstants.spacingSize40;
  }
}

/// The details row of an expanded notification: "Source: {0}" and the
/// primary buttons, the first prominent (`renderSource`, `renderButtons`).
class _Details extends StatelessWidget {
  final WorkbenchNotification notification;
  final WorkbenchTheme theme;
  final bool modernUI;
  final VoidCallback onClose;

  const _Details({
    required this.notification,
    required this.theme,
    required this.modernUI,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final source = notification.source;
    return Padding(
      padding: const EdgeInsets.only(
        left: WorkbenchLayoutConstants.notificationRowInset,
      ),
      child: Row(
        children: [
          Expanded(
            child: source == null
                ? const SizedBox.shrink()
                : Padding(
                    // notificationsDialogs.css: the source steps in 24px and
                    // reads in descriptionForeground under Modern UI.
                    padding: EdgeInsets.only(
                      left: modernUI
                          ? WorkbenchLayoutConstants.spacingSize240
                          : 0,
                    ),
                    child: Text(
                      'Source: $source',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.captionText.copyWith(
                        color: modernUI
                            ? theme.descriptionForeground
                            : theme.notificationForeground,
                      ),
                    ),
                  ),
          ),
          for (final (i, action) in notification.actions.indexed)
            Padding(
              padding: modernUI
                  ? const EdgeInsets.only(
                      right: WorkbenchLayoutConstants.spacingSize40,
                    )
                  : const EdgeInsets.symmetric(
                      horizontal: WorkbenchLayoutConstants.notificationRowInset,
                      vertical: WorkbenchLayoutConstants.spacingSize40,
                    ),
              child: _Button(
                label: action.label,
                prominent: i == 0,
                theme: theme,
                onPressed: () {
                  action.onInvoke();
                  if (!action.keepOpen) onClose();
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// A notification button: `button.*` for the first, `button.secondary*` for
/// the rest (`IButtonOptions.secondary: i > 0`).
class _Button extends StatelessWidget {
  final String label;
  final bool prominent;
  final WorkbenchTheme theme;
  final VoidCallback onPressed;

  const _Button({
    required this.label,
    required this.prominent,
    required this.theme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: prominent
          ? theme.notificationActionBackground
          : theme.buttonSecondaryBackground,
      borderRadius: WorkbenchLayoutConstants.controlsRadius,
      child: InkWell(
        onTap: onPressed,
        borderRadius: WorkbenchLayoutConstants.controlsRadius,
        hoverColor: prominent
            ? theme.notificationActionHoverBackground
            : theme.buttonSecondaryHoverBackground,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WorkbenchLayoutConstants.spacingSize120,
            vertical: WorkbenchLayoutConstants.spacingSize40,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.buttonTextStyle.copyWith(
              color: prominent
                  ? theme.notificationActionForeground
                  : theme.buttonSecondaryForeground,
            ),
          ),
        ),
      ),
    );
  }
}

/// The gear that opens a notification's secondary actions
/// (`ConfigureNotificationAction`, "More Actions..."). Upstream runs them
/// without closing the notification.
class _MoreActions extends StatelessWidget {
  final WorkbenchNotification notification;
  final WorkbenchTheme theme;

  const _MoreActions({required this.notification, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: workbenchMenuThemeData(context),
      child: MenuAnchor(
        menuChildren: [
          for (final action in notification.secondaryActions)
            MenuItemButton(
              onPressed: action.onInvoke,
              child: Text(action.label),
            ),
        ],
        builder: (context, controller, _) => _ToolbarAction(
          icon: Codicons.gear,
          tooltip: 'More Actions...',
          color: theme.notificationForeground,
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}

/// The severity a notification renders at: the deprecated `success` and
/// `progress` render as `info`, VS Code having only three visible
/// severities. Shared by the toasts and the center.
@internal
NotificationSeverity visibleNotificationSeverity(
  NotificationSeverity severity,
) {
  switch (severity) {
    case NotificationSeverity.warning:
    case NotificationSeverity.error:
      return severity;
    // ignore: deprecated_member_use_from_same_package
    case NotificationSeverity.success:
    // ignore: deprecated_member_use_from_same_package
    case NotificationSeverity.progress:
    case NotificationSeverity.info:
      return NotificationSeverity.info;
  }
}

/// The codicon a notification of [severity] leads with (`toSeverityIcon`).
/// Shared by the toasts and the center.
@internal
IconData notificationSeverityIcon(NotificationSeverity severity) {
  switch (visibleNotificationSeverity(severity)) {
    case NotificationSeverity.warning:
      return Codicons.warning;
    case NotificationSeverity.error:
      return Codicons.error;
    default:
      return Codicons.info;
  }
}
