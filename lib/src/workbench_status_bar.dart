import 'package:material_ui/material_ui.dart';

import 'codicons.dart';
import 'layout_constants.dart';
import 'notifications/notification_host.dart';
import 'notifications/notification_service.dart';
import 'workbench_surface_treatment.dart';
import 'workbench_theme.dart';

/// Container for status-bar items at the bottom of the workbench.
///
/// The shell owns the container chrome: height, background, top
/// border, padding, and the left/right alignment of items. Apps
/// populate [leading] and [trailing] with [WorkbenchStatusBarItem]
/// or [WorkbenchStatusBarAction] children carrying domain data.
///
/// The status bar shall not carry panel-visibility toggles —
/// those are a View-menu concern (see SPEC §spec:status-bar).
///
/// Under a `NotificationHost`, the bar ends with the notification bell,
/// after every [trailing] item (SPEC §spec:notification-bell).
class WorkbenchStatusBar extends StatelessWidget {
  /// Items aligned to the left edge of the status bar.
  final List<Widget> leading;

  /// Items aligned to the right edge of the status bar.
  final List<Widget> trailing;

  const WorkbenchStatusBar({
    super.key,
    this.leading = const [],
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    // `floatingPanels.css` hides the classic `status-border-top` rule under the
    // floating-panels treatment, so the bar meets the band above it on its own
    // fill; base VS Code rules the two apart with `statusBar.border`
    // (§spec:modern-ui-surfaces). The token stays on [WorkbenchTheme] either
    // way — it is registered upstream and a host may read it.
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    final density = WorkbenchSurfaceTreatment.densityOf(context);
    final edgePadding = WorkbenchSurfaceTreatment.statusBarEdgeItemPaddingFor(
      modernUI,
      density,
    );
    // The first leading and last trailing items own the edge inset under the
    // treatment, so their fill starts at the part inset.
    Widget edge(Widget item) => edgePadding == null
        ? item
        : _StatusBarEdgeItem(padding: edgePadding, child: item);
    // `NotificationsStatus` registers the bell rightmost on the right side
    // (`Number.NEGATIVE_INFINITY`).
    final notifications = NotificationHostScope.maybeOf(context);
    final trailing = [
      ...this.trailing,
      if (notifications != null)
        _NotificationBell(
          service: notifications.service,
          toastsVisible: notifications.toastsVisible,
        ),
    ];
    return Container(
      // `statusbarPart.ts` reports HEIGHT + floatingBottomPadding as the height
      // the workbench reserves, so the bar keeps its 22px of content and gains
      // a skirt below it — clearing the window edge the way the cards clear it
      // with their perimeter gutter (§spec:modern-ui-surfaces).
      height: WorkbenchSurfaceTreatment.statusBarHeight(context),
      // A rail inside the cluster, not a card: no border or radius of its own,
      // but `floatingPanels.css` insets its content.
      padding: WorkbenchSurfaceTreatment.statusBarInsetFor(modernUI, density),
      decoration: BoxDecoration(
        color: theme.statusBarBackground,
        border: modernUI
            ? null
            : Border(top: BorderSide(color: theme.statusBarBorder)),
      ),
      child: Row(
        children: [
          for (final (i, item) in leading.indexed) i == 0 ? edge(item) : item,
          const Spacer(),
          for (final (i, item) in trailing.indexed)
            i == trailing.length - 1 ? edge(item) : item,
        ],
      ),
    );
  }
}

/// Read-only status indicator: optional [icon] + [label].
///
/// Renders inside [WorkbenchStatusBar]. For tappable affordances
/// use [WorkbenchStatusBarAction] instead.
class WorkbenchStatusBarItem extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color? iconColor;
  final TextStyle? textStyle;

  const WorkbenchStatusBarItem({
    super.key,
    required this.label,
    this.icon,
    this.iconColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _StatusBarEdgeItem.paddingOf(context),
      child: _StatusBarLabel(
        icon: icon,
        label: label,
        iconColor: iconColor,
        textStyle: textStyle,
      ),
    );
  }
}

/// Tappable status-bar affordance: optional [icon] + [label] +
/// [onTap]. Use for items that trigger an action (e.g. open a
/// dialog, focus a tab) — never for panel-visibility toggles.
class WorkbenchStatusBarAction extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;
  final TextStyle? textStyle;

  const WorkbenchStatusBarAction({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.tooltip,
    this.iconColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: _StatusBarEdgeItem.paddingOf(context),
      child: _StatusBarLabel(
        icon: icon,
        label: label,
        iconColor: iconColor,
        textStyle: textStyle,
      ),
    );
    final tappable = _StatusBarInk(onTap: onTap, child: child);
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: tappable);
    }
    return tappable;
  }
}

/// VS Code-style "Problems" status-bar indicator: three role-coloured
/// counts (errors, warnings, info) sharing a single tap target.
///
/// The host supplies three ints plus an [onTap] callback that opens
/// (or focuses) whatever bottom-panel tab holds the underlying
/// diagnostics. Icons, colours, spacing, and typography all resolve
/// from [WorkbenchTheme] — the shell owns the visual contract so
/// every host renders a consistent indicator.
///
/// Matching VS Code, the error and warning counts render
/// unconditionally (including zero) so the indicator holds its
/// position; the info count renders only when greater than zero —
/// VS Code's markers status contribution appends info "only if any"
/// (SPEC §spec:status-bar).
class WorkbenchStatusBarProblemsItem extends StatelessWidget {
  final int errorCount;
  final int warningCount;
  final int infoCount;
  final VoidCallback onTap;

  /// Optional tooltip override. Defaults to
  /// `"E errors, W warnings"`, with `", I info"` appended only when
  /// [infoCount] is greater than zero.
  final String? tooltip;

  const WorkbenchStatusBarProblemsItem({
    super.key,
    required this.errorCount,
    required this.warningCount,
    required this.infoCount,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: _StatusBarEdgeItem.paddingOf(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StatusBarLabel(icon: Codicons.error, label: '$errorCount'),
          const SizedBox(width: WorkbenchLayoutConstants.spacingSize80),
          _StatusBarLabel(
            icon: Codicons.warning,
            label: '$warningCount',
          ),
          if (infoCount > 0) ...[
            const SizedBox(width: WorkbenchLayoutConstants.spacingSize80),
            _StatusBarLabel(icon: Codicons.info, label: '$infoCount'),
          ],
        ],
      ),
    );
    final infoSuffix = infoCount > 0 ? ', $infoCount info' : '';
    return Tooltip(
      message:
          tooltip ?? '$errorCount errors, $warningCount warnings$infoSuffix',
      child: _StatusBarInk(onTap: onTap, child: child),
    );
  }
}

/// Marks a status bar item as the bar's first leading or last trailing item,
/// which takes [padding] in place of the shell's own item padding
/// (§spec:modern-ui-surfaces).
class _StatusBarEdgeItem extends InheritedWidget {
  final EdgeInsets padding;

  const _StatusBarEdgeItem({required this.padding, required super.child});

  static const _itemPadding = EdgeInsets.symmetric(
    horizontal: WorkbenchLayoutConstants.spacingSize80,
  );

  /// The padding a status bar item at [context] insets its content by.
  static EdgeInsets paddingOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_StatusBarEdgeItem>()
          ?.padding ??
      _itemPadding;

  @override
  bool updateShouldNotify(_StatusBarEdgeItem oldWidget) =>
      oldWidget.padding != padding;
}

/// The ink response behind a tappable status bar item.
///
/// It is the only background the item paints, so the pill radius lands on
/// it (§spec:modern-ui-surfaces). Its hover fill is the
/// `statusBarItem.hoverBackground` token rather than the host's
/// `ThemeData.hoverColor`, so the item hovers to canon whether or not the
/// host composed the chrome onto its theme (§spec:hover-canon).
class _StatusBarInk extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _StatusBarInk({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: WorkbenchSurfaceTreatment.statusBarItemRadius(context),
      hoverColor: context.workbenchTheme.statusBarItemHoverBackground,
      child: child,
    );
  }
}

/// Icon + label row shared by status-bar leaf widgets.
///
/// Renders an optional [icon] followed by [label], both resolving to
/// [WorkbenchTheme.statusBarTextStyle] unless overridden. Centralizes the
/// icon size, gap, and colour fallback the status-bar widgets share.
class _StatusBarLabel extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color? iconColor;
  final TextStyle? textStyle;

  const _StatusBarLabel({
    required this.label,
    this.icon,
    this.iconColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: WorkbenchLayoutConstants.iconStatusBar,
            color: iconColor ?? theme.statusBarTextStyle.color,
          ),
          const SizedBox(width: WorkbenchLayoutConstants.spacingSize40),
        ],
        Text(label, style: textStyle ?? theme.statusBarTextStyle),
      ],
    );
  }
}

/// The notification bell: `Codicons.bell` or `bellDot`, `bellSlash` or
/// `bellSlashDot` under Do Not Disturb, with no count. Clicking it toggles
/// the center (`notificationsStatus.ts`).
class _NotificationBell extends StatelessWidget {
  final NotificationService service;
  final bool toastsVisible;

  const _NotificationBell({
    required this.service,
    required this.toastsVisible,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final centerVisible = service.isCenterVisible;
        // Running progress counts only while neither the center nor a toast
        // shows it.
        final inProgress = centerVisible || toastsVisible
            ? 0
            : service.activeProgressCount;
        final dot = inProgress > 0 || service.unseenCount > 0;
        final dnd = service.doNotDisturb;
        final IconData icon;
        if (dnd) {
          icon = dot ? Codicons.bellSlashDot : Codicons.bellSlash;
        } else {
          icon = dot ? Codicons.bellDot : Codicons.bell;
        }
        final tooltip = dnd
            ? 'Do Not Disturb Mode is Enabled'
            : _tooltip(inProgress);
        return Tooltip(
          message: tooltip,
          child: Semantics(
            label: dnd ? 'Do Not Disturb' : 'Notifications',
            button: true,
            child: _StatusBarInk(
              onTap: service.toggleCenter,
              child: Padding(
                padding: _StatusBarEdgeItem.paddingOf(context),
                child: Icon(
                  icon,
                  size: WorkbenchLayoutConstants.iconStatusBar,
                  color: theme.statusBarTextStyle.color,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// `NotificationsStatus.getTooltip`.
  String _tooltip(int inProgress) {
    if (service.isCenterVisible) return 'Hide Notifications';
    if (service.notifications.isEmpty) return 'No Notifications';
    final unseen = service.unseenCount;
    final String count;
    if (unseen == 0) {
      count = 'No New Notifications';
    } else if (unseen == 1) {
      count = '1 New Notification';
    } else {
      count = '$unseen New Notifications';
    }
    return inProgress == 0 ? count : '$count ($inProgress in progress)';
  }
}
