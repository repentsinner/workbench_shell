import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meta/meta.dart';

import 'codicons.dart';
import 'layout_constants.dart';
import 'workbench_theme.dart';

/// Severity of an icon [WorkbenchBadge], which selects its colours.
///
/// VS Code's `WarningBadge` and `ErrorBadge` (`activity.ts`) paint in
/// `activityWarningBadge.*` and `activityErrorBadge.*`.
enum WorkbenchBadgeSeverity { warning, error }

/// Attention marker on an activity bar item or a panel tab
/// (§spec:activity-bar-badges).
///
/// One of three kinds, mirroring VS Code's `NumberBadge`, `IconBadge` and
/// `ProgressBadge` (`activity.ts`):
///
/// - [WorkbenchBadge.number] shows a count, abbreviated above 999.
/// - [WorkbenchBadge.icon] shows a glyph, optionally with a severity.
/// - [WorkbenchBadge.progress] shows that work is under way.
///
/// [description] is the text the item's tooltip and semantics label append
/// after the item's own label, as `"Label - description"`.
@immutable
abstract class WorkbenchBadge extends Equatable {
  const WorkbenchBadge({this.description});

  /// A count. A value of 0 or less shows no badge.
  const factory WorkbenchBadge.number(int value, {String? description}) =
      WorkbenchNumberBadge;

  /// A glyph, painted in the severity's colours when [severity] is set.
  const factory WorkbenchBadge.icon(
    IconData icon, {
    WorkbenchBadgeSeverity? severity,
    String? description,
  }) = WorkbenchIconBadge;

  /// VS Code's `WarningBadge`: the warning glyph in the warning colours.
  const factory WorkbenchBadge.warning({String? description}) =
      WorkbenchIconBadge.warning;

  /// VS Code's `ErrorBadge`: the error glyph in the error colours.
  const factory WorkbenchBadge.error({String? description}) =
      WorkbenchIconBadge.error;

  /// Work in progress. The badge appears only once the work has run for
  /// [WorkbenchLayoutConstants.badgeProgressDelay], and stays at least
  /// [WorkbenchLayoutConstants.badgeProgressMinVisible].
  const factory WorkbenchBadge.progress({String? description}) =
      WorkbenchProgressBadge;

  /// Text appended to the item's tooltip and semantics label.
  final String? description;

  /// Whether the badge paints at all.
  bool get isVisible => true;

  /// The text the tooltip appends, or null when there is none.
  String? get tooltipDescription => description;

  @override
  List<Object?> get props => [description];
}

/// A count badge. See [WorkbenchBadge.number].
class WorkbenchNumberBadge extends WorkbenchBadge {
  const WorkbenchNumberBadge(this.value, {super.description});

  /// Thousands threshold above which the count abbreviates.
  static const int _abbreviateAbove = 999;
  static const int _thousand = 1000;

  /// The count.
  final int value;

  @override
  bool get isVisible => value > 0;

  /// The count as drawn. Above 999 it renders in thousands, floored, with a
  /// trailing "+" when not exact: 1000 is "1K", 1200 "1K+"
  /// (`compositeBarActions.ts` `updateActivity`).
  String get label {
    if (value <= _abbreviateAbove) return '$value';
    final thousands = value ~/ _thousand;
    return value % _thousand == 0 ? '${thousands}K' : '${thousands}K+';
  }

  /// The description, or the count itself when the host gave none.
  @override
  String? get tooltipDescription => isVisible ? description ?? '$value' : null;

  @override
  List<Object?> get props => [value, description];
}

/// A glyph badge. See [WorkbenchBadge.icon].
class WorkbenchIconBadge extends WorkbenchBadge {
  const WorkbenchIconBadge(this.icon, {this.severity, super.description});

  /// The warning glyph in the warning colours.
  const WorkbenchIconBadge.warning({super.description})
    : icon = Codicons.warning,
      severity = WorkbenchBadgeSeverity.warning;

  /// The error glyph in the error colours.
  const WorkbenchIconBadge.error({super.description})
    : icon = Codicons.error,
      severity = WorkbenchBadgeSeverity.error;

  /// The glyph.
  final IconData icon;

  /// Selects the warning or error colours; null keeps the part's own.
  final WorkbenchBadgeSeverity? severity;

  @override
  List<Object?> get props => [icon, severity, description];
}

/// A progress badge. See [WorkbenchBadge.progress].
class WorkbenchProgressBadge extends WorkbenchBadge {
  const WorkbenchProgressBadge({super.description});
}

/// The surface a badge renders on, which sets its geometry and colours.
@internal
enum WorkbenchBadgeSurface {
  /// Overlaid at an activity bar item's top-right.
  activityBar,

  /// Inline after a panel tab's label.
  panelTab,
}

/// The tooltip and semantics label of an item carrying [badge]:
/// `"label - description"`, as `compositeBarActions.ts` `computeTitle`
/// builds it.
@internal
String workbenchBadgeTitle(String label, WorkbenchBadge? badge) {
  final description = badge?.tooltipDescription;
  if (description == null || description.isEmpty) return label;
  return '$label - $description';
}

/// Paints a [WorkbenchBadge] for one [surface], and delays and holds a
/// progress badge the way `progressService.ts` `showOnActivityBar` does: the
/// badge appears after [WorkbenchLayoutConstants.badgeProgressDelay], and once
/// shown it stays at least [WorkbenchLayoutConstants.badgeProgressMinVisible].
/// While a progress badge waits to appear, the badge it replaces stays.
@internal
class WorkbenchBadgeView extends StatefulWidget {
  const WorkbenchBadgeView({
    super.key,
    required this.badge,
    required this.surface,
    required this.modernUI,
  });

  final WorkbenchBadge? badge;
  final WorkbenchBadgeSurface surface;
  final bool modernUI;

  @override
  State<WorkbenchBadgeView> createState() => _WorkbenchBadgeViewState();
}

class _WorkbenchBadgeViewState extends State<WorkbenchBadgeView> {
  WorkbenchBadge? _shown;
  Timer? _delay;
  Timer? _hold;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _apply(widget.badge);
  }

  @override
  void didUpdateWidget(WorkbenchBadgeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.badge != widget.badge) _apply(widget.badge);
  }

  void _apply(WorkbenchBadge? next) {
    if (next is WorkbenchProgressBadge) {
      if (_shown is WorkbenchProgressBadge) {
        _hold?.cancel();
        _holding = false;
        _shown = next;
        return;
      }
      _delay ??= Timer(WorkbenchLayoutConstants.badgeProgressDelay, () {
        _delay = null;
        setState(() => _shown = widget.badge);
        _holding = true;
        _hold = Timer(WorkbenchLayoutConstants.badgeProgressMinVisible, () {
          _holding = false;
          if (widget.badge is! WorkbenchProgressBadge) {
            setState(() => _shown = widget.badge);
          }
        });
      });
      return;
    }
    _delay?.cancel();
    _delay = null;
    // A shown progress badge finishes its hold first; the hold timer then
    // swaps in whatever the widget carries by then.
    if (_shown is WorkbenchProgressBadge && _holding) return;
    _hold?.cancel();
    _holding = false;
    _shown = next;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = _shown;
    if (badge == null || !badge.isVisible) return const SizedBox.shrink();
    final theme = context.workbenchTheme;
    return _BadgePill(
      badge: badge,
      surface: widget.surface,
      modernUI: widget.modernUI,
      theme: theme,
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
    required this.badge,
    required this.surface,
    required this.modernUI,
    required this.theme,
  });

  final WorkbenchBadge badge;
  final WorkbenchBadgeSurface surface;
  final bool modernUI;
  final WorkbenchTheme theme;

  static const _size = WorkbenchLayoutConstants.compositeBarBadgeSize;

  bool get _onActivityBar => surface == WorkbenchBadgeSurface.activityBar;

  /// Severity colours first, then the part's own (`compositeBarActions.ts`
  /// `updateStyles`).
  (Color, Color) get _colors {
    final badge = this.badge;
    if (badge is WorkbenchIconBadge) {
      switch (badge.severity) {
        case WorkbenchBadgeSeverity.warning:
          return (
            theme.activityWarningBadgeBackground,
            theme.activityWarningBadgeForeground,
          );
        case WorkbenchBadgeSeverity.error:
          return (
            theme.activityErrorBadgeBackground,
            theme.activityErrorBadgeForeground,
          );
        case null:
          break;
      }
    }
    return _onActivityBar
        ? (theme.activityBarBadgeBackground, theme.activityBarBadgeForeground)
        : (theme.panelTitleBadgeBackground, theme.panelTitleBadgeForeground);
  }

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    final radius = BorderRadius.circular(
      _onActivityBar
          ? WorkbenchLayoutConstants.activityBarBadgeRadius
          : WorkbenchLayoutConstants.compositeBarBadgeRadius,
    );
    final badge = this.badge;
    final Widget? content;
    double? width;
    EdgeInsets padding;
    BoxConstraints constraints;
    switch (badge) {
      case WorkbenchNumberBadge():
        content = Text(
          badge.label,
          textAlign: TextAlign.center,
          style: _onActivityBar
              ? TextStyle(
                  fontFamily: theme.chromeFontFamily,
                  fontSize: WorkbenchLayoutConstants.activityBarBadgeFontSize,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: foreground,
                )
              : theme.smallText.copyWith(
                  fontSize: WorkbenchLayoutConstants.panelBadgeFontSize,
                  height: 1,
                  color: foreground,
                ),
        );
        padding = _onActivityBar
            ? const EdgeInsets.symmetric(
                horizontal: WorkbenchLayoutConstants.activityBarBadgePaddingX,
              )
            : WorkbenchLayoutConstants.panelBadgePadding;
        constraints = BoxConstraints(
          minWidth: _onActivityBar
              ? WorkbenchLayoutConstants.activityBarBadgeMinWidth +
                    2 * WorkbenchLayoutConstants.activityBarBadgePaddingX
              : _size,
        );
      case WorkbenchIconBadge():
        content = Icon(
          badge.icon,
          size: _onActivityBar
              ? WorkbenchLayoutConstants.activityBarBadgeIconSize
              : WorkbenchLayoutConstants.panelBadgeFontSize,
          color: foreground,
        );
        // Modern UI renders an empty-content badge as a 16px circle
        // (`activityBar.css` `.badge-content:empty`).
        if (_onActivityBar && modernUI) width = _size;
        padding = _onActivityBar
            ? EdgeInsets.zero
            : const EdgeInsets.all(
                WorkbenchLayoutConstants.panelIconBadgePadding,
              );
        constraints = const BoxConstraints();
      default:
        // `.progress-badge .badge-content { width: 16px; padding: 0 }`. No
        // stylesheet gives the progress badge content at 1.148.0, so it
        // paints as an empty disc in the badge colours.
        content = null;
        width = _size;
        padding = EdgeInsets.zero;
        constraints = const BoxConstraints();
    }
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: _size,
        constraints: constraints.tighten(height: _size),
        padding: padding,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, borderRadius: radius),
        child: content,
      ),
    );
  }
}
