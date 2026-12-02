import 'package:material_ui/material_ui.dart';

import 'codicons.dart';
import 'layout_constants.dart';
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
    final outer = WorkbenchSurfaceTreatment.statusBarEdgeItemOuterPaddingFor(
      modernUI,
    );
    // The first leading and last trailing items drop their label margin and
    // attach to the bar's corners: under the treatment their fill starts at
    // the part inset, and without it 2px in from the bar's edge.
    Widget leadingEdge(Widget item) => _StatusBarEdgeItem(
      padding: edgePadding,
      margin: EdgeInsets.only(left: outer),
      child: item,
    );
    Widget trailingEdge(Widget item) => _StatusBarEdgeItem(
      padding: edgePadding,
      margin: EdgeInsets.only(right: outer),
      child: item,
    );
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
          for (final (i, item) in leading.indexed)
            i == 0 ? leadingEdge(item) : item,
          const Spacer(),
          for (final (i, item) in trailing.indexed)
            i == trailing.length - 1 ? trailingEdge(item) : item,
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
      padding: _StatusBarEdgeItem.marginOf(context),
      child: Padding(
        padding: _StatusBarEdgeItem.paddingOf(context),
        child: _StatusBarLabel(
          icon: icon,
          label: label,
          iconColor: iconColor,
          textStyle: textStyle,
        ),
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
/// which takes [padding] and [margin] in place of the shell's own item
/// padding and margin (§spec:status-bar).
class _StatusBarEdgeItem extends InheritedWidget {
  final EdgeInsets padding;
  final EdgeInsets margin;

  const _StatusBarEdgeItem({
    required this.padding,
    required this.margin,
    required super.child,
  });

  static _StatusBarEdgeItem? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StatusBarEdgeItem>();

  /// The padding a status bar item at [context] insets its content by, inside
  /// its fill.
  static EdgeInsets paddingOf(BuildContext context) =>
      _of(context)?.padding ??
      WorkbenchSurfaceTreatment.statusBarItemPaddingFor(
        WorkbenchSurfaceTreatment.of(context),
        WorkbenchSurfaceTreatment.densityOf(context),
      );

  /// The margin a status bar item at [context] keeps outside its fill.
  static EdgeInsets marginOf(BuildContext context) =>
      _of(context)?.margin ??
      WorkbenchSurfaceTreatment.statusBarItemMarginFor(
        WorkbenchSurfaceTreatment.of(context),
        WorkbenchSurfaceTreatment.densityOf(context),
      );

  @override
  bool updateShouldNotify(_StatusBarEdgeItem oldWidget) =>
      oldWidget.padding != padding || oldWidget.margin != margin;
}

/// The tappable surface of a status bar item: its margin, and inside it the
/// fill that covers the item's padded label.
///
/// The fill is the only background the item paints, so the pill radius lands
/// on it (§spec:modern-ui-surfaces). It resolves from the shell's own tokens
/// rather than the host's `ThemeData`, so the item paints canon whether or not
/// the host composed the chrome onto its theme (§spec:hover-canon):
/// `statusBarItem.hoverBackground` on hover and
/// `statusBarItem.activeBackground` while pressed. `statusbarpart.css`
/// switches both on `:hover` and `:active` with no transition and draws no
/// ripple, so Material's own overlays and splash stay off (§spec:status-bar).
class _StatusBarInk extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const _StatusBarInk({required this.onTap, required this.child});

  @override
  State<_StatusBarInk> createState() => _StatusBarInkState();
}

class _StatusBarInkState extends State<_StatusBarInk> {
  bool _hovered = false;
  bool _pressed = false;

  /// Suppresses Material's hover and press overlays; focus keeps the host's
  /// focus highlight, which null defers to.
  static final _overlay = WidgetStateProperty.resolveWith<Color?>(
    (states) => states.contains(WidgetState.focused) ? null : Colors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    final radius = WorkbenchSurfaceTreatment.statusBarItemRadius(context);
    // `:active` outranks `:hover` in `statusbarpart.css`, so a pressed item
    // shows the active fill alone rather than the two stacked.
    final fill = _pressed
        ? theme.statusBarItemActiveBackground
        : (_hovered ? theme.statusBarItemHoverBackground : null);
    return Padding(
      padding: _StatusBarEdgeItem.marginOf(context),
      child: InkWell(
        onTap: widget.onTap,
        onHover: (hovered) => setState(() => _hovered = hovered),
        onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
        borderRadius: radius,
        overlayColor: _overlay,
        splashFactory: NoSplash.splashFactory,
        child: DecoratedBox(
          decoration: BoxDecoration(color: fill, borderRadius: radius),
          child: widget.child,
        ),
      ),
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

  /// `statusbarpart.css` sets `font-variant-numeric: tabular-nums` on every
  /// item, so a count or cursor position that changes keeps its width. A host
  /// style that names its own font features keeps them.
  static TextStyle _tabular(TextStyle style) => style.fontFeatures == null
      ? style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])
      : style;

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
        Text(label, style: _tabular(textStyle ?? theme.statusBarTextStyle)),
      ],
    );
  }
}
