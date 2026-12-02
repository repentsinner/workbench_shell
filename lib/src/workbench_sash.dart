import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'layout_constants.dart';
import 'workbench_surface_treatment.dart';
import 'workbench_theme.dart';

/// Keys the three-dot grip an inter-part sash paints at its midpoint under the
/// Modern UI treatment (§spec:modern-ui-surfaces). Absent on a seam inside a
/// part, at compact density, and while the sash is hovered or dragged.
@visibleForTesting
const Key sashGripKey = ValueKey('workbench-sash-grip');

/// Keys the hover/drag highlight band a sash paints along its seam.
@visibleForTesting
const Key sashHighlightKey = ValueKey('workbench-sash-highlight');

/// The cursor a sash shows while it can move both ways. VS Code `sash.css`
/// gives a vertical sash `ew-resize` and a horizontal one `ns-resize`, and on
/// macOS (`.monaco-sash.mac`) `col-resize` and `row-resize` instead. [axis] is
/// the drag axis: [Axis.horizontal] resizes a width across a vertical sash.
MouseCursor sashFreeCursor(Axis axis) {
  final mac = defaultTargetPlatform == TargetPlatform.macOS;
  if (axis == Axis.horizontal) {
    return mac
        ? SystemMouseCursors.resizeColumn
        : SystemMouseCursors.resizeLeftRight;
  }
  return mac ? SystemMouseCursors.resizeRow : SystemMouseCursors.resizeUpDown;
}

/// Canonical resize sash for the workbench's resizable seams — the sidebar
/// width, the bottom-panel height, and the view-stack pane boundaries
/// (§spec:workbench-layout, §spec:view-stack). Drives a single [value] between
/// [min] and [max] with VS Code-aligned behavior, so every seam feels the same:
///
/// - **Absolute-anchored drag**: the value tracks the pointer's offset from
///   where the drag began, not an accumulated per-event delta. Overshooting a
///   clamp therefore parks the sash at the limit and it re-tracks the cursor
///   with no offset once the pointer returns — a delta-accumulating drag would
///   discard the overshoot and trail the cursor by it.
/// - **Directional cursor**: bidirectional while the sash can move both ways, a
///   single-direction arrow at each limit. [axis] and [growSign] decide which
///   way (VS Code's `ns-resize`/`ew-resize`, `row-resize`/`col-resize` on
///   macOS, and the `minimum`/`maximum` states; see [sashFreeCursor]).
/// - **Drag-time cursor overlay**: while dragging, a full-window overlay carries
///   the cursor so it stays correct when the pointer overshoots off the thin
///   sash strip. The gesture is already captured, so the overlay only paints
///   the cursor.
/// - **Delayed highlight**: the sash paints `WorkbenchTheme.sashHoverBorder`
///   over its strip once the pointer has rested on it for
///   [WorkbenchLayoutConstants.sashHoverDelay], and at once while dragging —
///   VS Code's one `sash.hoverBorder` color for both `.hover` and `.active`.
///   The band's ends are rounded under the Modern UI treatment.
///
/// - **Persistent grip**: a seam *between* two parts carries three dots at its
///   midpoint under the Modern UI treatment ([grip]), so the boundary reads
///   even while the sash is invisible (§spec:modern-ui-surfaces).
///
/// Internal — not exported. Shared by `WorkbenchLayout`'s resizers and the
/// view-stack pane sashes.
class WorkbenchSash extends StatefulWidget {
  const WorkbenchSash({
    super.key,
    required this.axis,
    required this.growSign,
    required this.onChanged,
    required this.child,
    this.value = 0,
    this.min = 0,
    this.max = 1,
    this.resolveBasis,
    this.hoverCursor,
    this.onChangeEnd,
    this.onReset,
    this.grip = false,
    this.highlightInset = EdgeInsets.zero,
  });

  /// The drag axis. [Axis.horizontal] resizes a width (the sidebar);
  /// [Axis.vertical] resizes a height (the panel).
  final Axis axis;

  /// Current size and bounds for a *prop-driven* sash (the sidebar/panel, whose
  /// value is stored state). A *derived* sash (the view stack, whose value comes
  /// from live layout) supplies [resolveBasis] instead and may leave these at
  /// their defaults.
  final double value;
  final double min;
  final double max;

  /// Resolves the drag basis — the value and its bounds — at drag start, from
  /// live geometry. When non-null it overrides [value]/[min]/[max] for the
  /// drag, so the drag seeds from on-screen sizes rather than a build snapshot
  /// (the view stack reads its pane heights here).
  final ({double value, double min, double max}) Function()? resolveBasis;

  /// Static hover cursor for the strip. When null it is computed from
  /// [value]/[min]/[max]; a derived sash supplies it (it knows its at-limit
  /// state from stored sizes). The drag cursor is always computed from the live
  /// drag against the basis.
  final MouseCursor? hoverCursor;

  /// Sign mapping pointer movement to the value: `+1` when increasing the
  /// pointer coordinate (moving right / down) grows it, `-1` when it shrinks it.
  /// Also orients the directional cursor toward the side with room.
  final double growSign;

  /// Called with the new clamped value during a drag.
  final ValueChanged<double> onChanged;

  /// Notified once when a drag ends, with the final clamped value
  /// (§spec:resize-geometry). The seam's owner commits this for persistence;
  /// per-frame [onChanged] drives the live resize, this fires only on release.
  final ValueChanged<double>? onChangeEnd;

  /// Called on a double-click of the strip — the canonical "reset this seam to
  /// its default" gesture (VS Code's `onDidSashReset`, e.g. the centered-layout
  /// margins snapping back to the golden ratio). Null leaves double-click inert.
  final VoidCallback? onReset;

  /// The visible sash strip (hairline, hit target).
  final Widget child;

  /// Whether this seam carries the treatment's persistent three-dot grip
  /// (§spec:modern-ui-surfaces). Resolved by the call site, not inferred here:
  /// `sashHandles.css` suppresses the grip for a sash inside a part and at
  /// compact density — facts the seam's owner knows and the sash does not.
  /// Upstream's third case, a collapsed part whose reveal sash has no gap to
  /// sit in, does not arise: a hidden bar is `Offstage` and a hidden panel
  /// invisible, so neither renders a sash to suppress.
  /// [WorkbenchLayoutDensity] and the treatment flag both live with that owner,
  /// so taking the resolved answer keeps this leaf free of a dependency on the
  /// layout that composes it.
  final bool grip;

  /// Insets the hover/drag highlight from the ends of the seam, leaving the hit
  /// region untouched. The cards a seam divides are themselves inset from it by
  /// their gutters, so an uninset highlight overshoots into the gaps —
  /// `floatingPanels.css` anchors it with `top`/`bottom` (a vertical seam) or
  /// `left`/`right` (a horizontal one) for exactly that reason
  /// (§spec:modern-ui-surfaces).
  final EdgeInsets highlightInset;

  @override
  State<WorkbenchSash> createState() => _WorkbenchSashState();
}

class _WorkbenchSashState extends State<WorkbenchSash> {
  double _startValue = 0;
  double _startPointer = 0;
  double _startMin = 0;
  double _startMax = 1;
  double? _lastEmitted;
  // True once a drag emits a value change. A pan recognizer that is the sole
  // arena member resolves to a "drag" even for a zero-movement click (the arena
  // sweeps to it on pointer-up), which would otherwise fire a no-op onChangeEnd.
  // A click is not a resize, so the commit is gated on real movement.
  bool _moved = false;
  bool _hovering = false;
  bool _dragging = false;

  // Whether the hover highlight shows: raised [WorkbenchLayoutConstants
  // .sashHoverDelay] after the pointer enters, or at once when it enters
  // mid-drag, and dropped when it leaves. VS Code's `sash.ts` toggles its
  // `.hover` class the same way, through a cancellable `Delayer`.
  bool _hoverShown = false;
  Timer? _hoverTimer;

  void _handleEnter(PointerEnterEvent _) {
    _hovering = true;
    _hoverTimer?.cancel();
    if (_dragging) {
      setState(() => _hoverShown = true);
      return;
    }
    _hoverTimer = Timer(WorkbenchLayoutConstants.sashHoverDelay, () {
      if (mounted && _hovering) setState(() => _hoverShown = true);
    });
  }

  void _handleExit(PointerExitEvent _) {
    _hoverTimer?.cancel();
    _hoverTimer = null;
    setState(() {
      _hovering = false;
      _hoverShown = false;
    });
  }

  // Double-click ("reset this seam") is detected from raw pointer-down events on
  // a passive [Listener] rather than a [GestureDetector.onDoubleTap]. A
  // DoubleTapGestureRecognizer joins the gesture arena and holds it open waiting
  // for a second tap, which swallows the first frames of every drag (the pan
  // recognizer cannot win until the double-tap arbiter resigns). The Listener
  // never claims the arena, so the drag is unaffected; we time the gap between
  // consecutive downs ourselves against the same VS Code thresholds.
  Duration? _lastDownTime;
  Offset? _lastDownPosition;

  void _handlePointerDown(PointerDownEvent event) {
    final onReset = widget.onReset;
    if (onReset == null) return;
    final last = _lastDownTime;
    final lastPos = _lastDownPosition;
    if (last != null &&
        lastPos != null &&
        event.timeStamp - last <= kDoubleTapTimeout &&
        (event.position - lastPos).distance <= kDoubleTapSlop) {
      _lastDownTime = null;
      _lastDownPosition = null;
      onReset();
      return;
    }
    _lastDownTime = event.timeStamp;
    _lastDownPosition = event.position;
  }

  OverlayEntry? _overlay;
  final ValueNotifier<MouseCursor> _overlayCursor = ValueNotifier(
    SystemMouseCursors.basic,
  );

  double _axisPos(Offset global) =>
      widget.axis == Axis.horizontal ? global.dx : global.dy;

  /// Cursor for [value] against [min]/[max]: at [min] the value can only grow
  /// and at [max] only shrink, so the arrow points the way with room; otherwise
  /// bidirectional ([sashFreeCursor]). Mirrors VS Code's sash cursors (e/w- or
  /// n/s-resize at the limits).
  MouseCursor _cursorFor(double value, double min, double max) {
    final atMin = value <= min;
    final atMax = value >= max;
    if (widget.axis == Axis.horizontal) {
      final grow = widget.growSign >= 0
          ? SystemMouseCursors.resizeRight
          : SystemMouseCursors.resizeLeft;
      final shrink = widget.growSign >= 0
          ? SystemMouseCursors.resizeLeft
          : SystemMouseCursors.resizeRight;
      if (atMin) return grow;
      if (atMax) return shrink;
      return sashFreeCursor(widget.axis);
    }
    final grow = widget.growSign >= 0
        ? SystemMouseCursors.resizeDown
        : SystemMouseCursors.resizeUp;
    final shrink = widget.growSign >= 0
        ? SystemMouseCursors.resizeUp
        : SystemMouseCursors.resizeDown;
    if (atMin) return grow;
    if (atMax) return shrink;
    return sashFreeCursor(widget.axis);
  }

  void _onStart(DragStartDetails d) {
    final basis = widget.resolveBasis?.call();
    _startValue = basis?.value ?? widget.value;
    _startMin = basis?.min ?? widget.min;
    _startMax = basis?.max ?? widget.max;
    _lastEmitted = _startValue;
    _moved = false;
    _startPointer = _axisPos(d.globalPosition);
    _overlayCursor.value = _cursorFor(_startValue, _startMin, _startMax);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay != null) {
      _overlay = OverlayEntry(
        builder: (_) => Positioned.fill(
          child: ValueListenableBuilder<MouseCursor>(
            valueListenable: _overlayCursor,
            builder: (_, cursor, _) => MouseRegion(cursor: cursor),
          ),
        ),
      );
      overlay.insert(_overlay!);
    }
    setState(() => _dragging = true);
  }

  void _onUpdate(DragUpdateDetails d) {
    final offset = _axisPos(d.globalPosition) - _startPointer;
    final next = (_startValue + widget.growSign * offset).clamp(
      _startMin,
      _startMax,
    );
    _overlayCursor.value = _cursorFor(next, _startMin, _startMax);
    if (next != _lastEmitted) {
      _lastEmitted = next;
      _moved = true;
      widget.onChanged(next);
    }
  }

  void _onEnd() {
    _overlay?.remove();
    _overlay = null;
    if (mounted) setState(() => _dragging = false);
    // Surface the final clamped value once on release (§spec:resize-geometry).
    // The seam's owner commits it for persistence; per-frame onChanged already
    // drove the live resize. Gated on _moved so a zero-movement click (a sole
    // pan recognizer still resolves to a drag on pointer-up) does not commit a
    // no-op resize. _lastEmitted is seeded at drag start, so it is non-null when
    // a move occurred.
    final last = _lastEmitted;
    if (_moved && last != null) widget.onChangeEnd?.call(last);
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    _overlay?.remove();
    _overlayCursor.dispose();
    super.dispose();
  }

  /// The hover/drag highlight: a centered band of
  /// [WorkbenchLayoutConstants.sashHoverSize] along the boundary in the full
  /// `sash.hoverBorder`, on delayed hover and while dragging (`sash.css`
  /// `.hover:before, .active:before`). Under the Modern UI treatment the band's
  /// ends are rounded by half its thickness (`roundedCorners.css`). Null when
  /// the seam is idle or the theme suppresses the color.
  Widget? _highlight(BuildContext context) {
    if (!_hoverShown && !_dragging) return null;
    final color = Theme.of(
      context,
    ).extension<WorkbenchTheme>()?.sashHoverBorder;
    if (color == null) return null;
    const band = WorkbenchLayoutConstants.sashHoverSize;
    final strip = Align(
      child: SizedBox(
        width: widget.axis == Axis.horizontal ? band : double.infinity,
        height: widget.axis == Axis.horizontal ? double.infinity : band,
        child: DecoratedBox(
          key: sashHighlightKey,
          decoration: BoxDecoration(
            color: color,
            borderRadius: WorkbenchSurfaceTreatment.of(context)
                ? BorderRadius.circular(band / 2)
                : null,
          ),
        ),
      ),
    );
    // A pane sash inside a part leaves no gutter, so it skips the Padding
    // rather than laying one out for EdgeInsets.zero every drag frame.
    return widget.highlightInset == EdgeInsets.zero
        ? strip
        : Padding(padding: widget.highlightInset, child: strip);
  }

  /// The persistent grip: three dots at the seam's midpoint, spaced along it.
  /// Null while the highlight shows — `sashHandles.css` fades the grip to
  /// `opacity: 0` on `.hover` and `.active` so the full-length highlight takes
  /// over — and null on a seam that carries no grip
  /// (§spec:modern-ui-surfaces).
  Widget? _grip(BuildContext context) {
    if (!widget.grip || _hoverShown || _dragging) return null;
    final color = Theme.of(
      context,
    ).extension<WorkbenchTheme>()?.sashGripForeground;
    if (color == null) return null;
    const dot = WorkbenchLayoutConstants.sashGripDotSize;
    final pip = SizedBox.square(
      dimension: dot,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
    // The dots run along the seam, across the drag axis. `spacing` is the gap
    // between two dots, so the centre-to-centre pitch upstream states as a
    // shadow offset falls out of it without a span to divide back up.
    return Align(
      child: Flex(
        key: sashGripKey,
        direction: widget.axis == Axis.horizontal
            ? Axis.vertical
            : Axis.horizontal,
        mainAxisSize: MainAxisSize.min,
        spacing: WorkbenchLayoutConstants.sashGripDotGap,
        children: [pip, pip, pip],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The grip and the highlight are mutually exclusive by construction: the
    // grip is suppressed while the highlight shows and the highlight paints
    // only then, which is how `sashHandles.css` hands one off to the other. So
    // the sash carries at most one overlay, never both.
    final overlay = _highlight(context) ?? _grip(context);
    final strip = MouseRegion(
      cursor:
          widget.hoverCursor ??
          _cursorFor(widget.value, widget.min, widget.max),
      onEnter: _handleEnter,
      onExit: _handleExit,
      // The Listener detects double-click (reset) without joining the gesture
      // arena, so the GestureDetector's pan is never delayed by a double-tap
      // arbiter (see [_handlePointerDown]).
      child: Listener(
        onPointerDown: _handlePointerDown,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: _onStart,
          onPanUpdate: _onUpdate,
          onPanEnd: (_) => _onEnd(),
          onPanCancel: _onEnd,
          child: overlay == null
              ? widget.child
              // The overlay never takes pointers: the sash beneath owns the
              // whole hit region.
              : Stack(
                  children: [widget.child, IgnorePointer(child: overlay)],
                ),
        ),
      ),
    );
    // The sash owns its cross-axis thickness so call sites can't pick an
    // arbitrary width — every seam is the canonical sash size
    // (§spec:workbench-layout). The main axis fills the boundary it sits on.
    const size = WorkbenchLayoutConstants.sashSize;
    return SizedBox(
      width: widget.axis == Axis.horizontal ? size : null,
      height: widget.axis == Axis.horizontal ? null : size,
      child: strip,
    );
  }
}
