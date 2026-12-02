import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'frosted_glass.dart';
import 'layout_constants.dart';
import 'workbench_surface_treatment.dart';
import 'workbench_theme.dart';

/// Which side of its target a [WorkbenchHover] opens on. Mirrors upstream's
/// `HoverPosition`.
@internal
enum WorkbenchHoverPosition {
  /// Above the target, aligned to its leading edge. Upstream's default.
  above,

  /// Below the target, aligned to its leading edge.
  below,

  /// Beside the target's left edge, centred on it vertically.
  left,

  /// Beside the target's right edge, centred on it vertically.
  right,
}

/// The hover VS Code's workbench shows on a chrome item, labelling [child]
/// with [message] (§spec:hovers).
///
/// It paints `editorHoverWidget.background`, `editorHoverWidget.foreground`
/// and a 1px `editorHoverWidget.border` at the compact hover's metrics, and
/// rounds at 5px, or at `cornerRadius.large` under the Modern UI treatment.
///
/// The hover opens after `workbench.hover.delay`: 1500ms on macOS and 500ms
/// elsewhere. Once a hover is showing, or for
/// [WorkbenchLayoutConstants.hoverInstantWindow] after one hides, the next
/// hover opens at once and without its fade, as upstream's
/// `WorkbenchHoverDelegate` does with `instantHover`. [RawTooltip] supplies
/// the rest: one hover at a time, a dismissing click or Escape, and the
/// message on the target's semantics.
///
/// Internal: chrome call sites keep their public `tooltip` strings and wrap
/// themselves in this widget.
@internal
class WorkbenchHover extends StatelessWidget {
  /// The hover's text.
  final String message;

  /// The side of [child] the hover opens on.
  final WorkbenchHoverPosition position;

  /// The item the hover labels.
  final Widget child;

  const WorkbenchHover({
    super.key,
    required this.message,
    this.position = WorkbenchHoverPosition.above,
    required this.child,
  });

  static const AnimationStyle _animationStyle = AnimationStyle(
    duration: WorkbenchLayoutConstants.hoverFadeInDuration,
    curve: Curves.linear,
    reverseDuration: WorkbenchLayoutConstants.hoverInstantWindow,
  );

  /// The hover's opacity on [animation]. It fades in, and vanishes as soon as
  /// it starts to hide, because upstream removes the element rather than
  /// fading it. The reverse run still lasts
  /// [WorkbenchLayoutConstants.hoverInstantWindow], and [RawTooltip] shows
  /// the next hover without its delay while this one is still open, so the
  /// invisible tail carries upstream's instant window.
  static double _opacity(Animation<double> animation) =>
      animation.status == AnimationStatus.reverse ? 0.0 : animation.value;

  @override
  Widget build(BuildContext context) {
    final theme = context.workbenchTheme;
    final modernUI = WorkbenchSurfaceTreatment.of(context);
    final frosted = WorkbenchSurfaceTreatment.frostedGlassOf(context);
    return RawTooltip(
      semanticsTooltip: message,
      hoverDelay: WorkbenchLayoutConstants.hoverDelayFor(defaultTargetPlatform),
      dismissDelay: Duration.zero,
      animationStyle: _animationStyle,
      ignorePointer: true,
      positionDelegate: (context) => _place(position, context),
      tooltipBuilder: (context, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, box) =>
            Opacity(opacity: _opacity(animation), child: box),
        child: WorkbenchHoverBox(
          message: message,
          theme: theme,
          modernUI: modernUI,
          frosted: frosted,
        ),
      ),
      child: child,
    );
  }

  /// Upstream's `HoverWidget.computeXCordinate` and `computeYCordinate` for
  /// the hover without a pointer, kept inside the window by
  /// [WorkbenchLayoutConstants.hoverWindowEdgeMargin].
  static Offset _place(
    WorkbenchHoverPosition position,
    TooltipPositionContext context,
  ) {
    final target = Rect.fromCenter(
      center: context.target,
      width: context.targetSize.width,
      height: context.targetSize.height,
    );
    final size = context.tooltipSize;
    final (double x, double y) = switch (position) {
      WorkbenchHoverPosition.above => (target.left, target.top - size.height),
      WorkbenchHoverPosition.below => (target.left, target.bottom),
      WorkbenchHoverPosition.right => (
        target.right,
        target.center.dy - size.height / 2,
      ),
      WorkbenchHoverPosition.left => (
        target.left - size.width,
        target.center.dy - size.height / 2,
      ),
    };
    const margin = WorkbenchLayoutConstants.hoverWindowEdgeMargin;
    double clamp(double value, double extent, double overlay) {
      final max = overlay - extent - margin;
      return max < margin ? margin : value.clamp(margin, max);
    }

    return Offset(
      clamp(x, size.width, context.overlaySize.width),
      clamp(y, size.height, context.overlaySize.height),
    );
  }
}

/// The hover's box: the `editorHoverWidget` fill, hairline and text at the
/// compact metrics. Separate from [WorkbenchHover] so the chrome's Material
/// tooltip theme and the shell hover share one reading of the metrics.
@internal
class WorkbenchHoverBox extends StatelessWidget {
  final String message;
  final WorkbenchTheme theme;
  final bool modernUI;

  /// Whether the hover draws as frosted glass (§spec:frosted-glass).
  final bool frosted;

  const WorkbenchHoverBox({
    super.key,
    required this.message,
    required this.theme,
    required this.modernUI,
    this.frosted = false,
  });

  /// The hover's corner radius under the treatment. `roundedCorners.css`
  /// takes `.modern-ui .monaco-hover` to `cornerRadius.large`; base
  /// `hover.css` rounds it at 5px.
  static BorderRadius radiusFor(bool modernUI) => modernUI
      ? WorkbenchLayoutConstants.outerRadius
      : const BorderRadius.all(
          Radius.circular(WorkbenchLayoutConstants.hoverRadius),
        );

  /// The hover's fill, hairline, radius and shadow. A [frosted] hover takes
  /// the glass fill and leaves its shadow to a box outside the blur's clip.
  static BoxDecoration decorationFor(
    WorkbenchTheme theme,
    bool modernUI, {
    bool frosted = false,
  }) => BoxDecoration(
    color: frosted
        ? FrostedGlass.glassFill(theme.editorHoverBackground)
        : theme.editorHoverBackground,
    // Border.all's default width is the 1px `strokeThickness` the hover's
    // outline takes.
    border: Border.all(color: theme.editorHoverBorder),
    borderRadius: radiusFor(modernUI),
    boxShadow: frosted ? null : const [WorkbenchLayoutConstants.overlayShadow],
  );

  /// The hover's text: the compact 12px size on the workbench line height.
  static TextStyle textStyleFor(WorkbenchTheme theme) =>
      theme.bodyStyle.copyWith(
        color: theme.editorHoverForeground,
        fontSize: WorkbenchLayoutConstants.hoverFontSize,
        height:
            WorkbenchLayoutConstants.hoverLineHeight /
            WorkbenchLayoutConstants.hoverFontSize,
      );

  Widget get _box => DecoratedBox(
    decoration: decorationFor(theme, modernUI, frosted: frosted),
    child: Padding(
      padding: WorkbenchLayoutConstants.hoverPadding,
      child: Text(message, style: textStyleFor(theme)),
    ),
  );

  /// [surface] over the blurred workbench. The shadow sits on a box outside
  /// the blur's clip, which would otherwise cut it off.
  Widget _frosted(Widget surface) {
    final radius = radiusFor(modernUI);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [WorkbenchLayoutConstants.overlayShadow],
      ),
      child: FrostedGlass(borderRadius: radius, child: surface),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: WorkbenchLayoutConstants.hoverMaxWidth,
      ),
      child: frosted ? _frosted(_box) : _box,
    );
  }
}
