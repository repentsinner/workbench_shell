import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'layout_constants.dart';

/// The line style of a high-contrast outline: the three CSS `outline-style`
/// values upstream's theming participants draw with (§spec:high-contrast).
enum ContrastOutlineStyle {
  /// An active or checked item.
  solid,

  /// A hovered item.
  dashed,

  /// A selected item that is not the active one.
  dotted,
}

/// A 1px outline around a box, solid, dashed or dotted, at a CSS-style
/// [offset] from the box's edge.
///
/// High contrast marks active and hovered items with outlines rather than
/// fills (§spec:high-contrast). Flutter's own borders draw solid lines only
/// and sit inside the box, so this border reproduces CSS `outline` and
/// `outline-offset` instead. It also paints an ordinary [side], so a
/// Material button that strokes its shape keeps that stroke beneath the
/// outline.
@internal
class ContrastOutlineBorder extends OutlinedBorder {
  /// Creates an outline in [color].
  const ContrastOutlineBorder({
    required this.color,
    this.style = ContrastOutlineStyle.solid,
    this.offset = 0,
    this.borderRadius = BorderRadius.zero,
    super.side,
  });

  /// The outline colour.
  final Color color;

  /// The outline's line style.
  final ContrastOutlineStyle style;

  /// CSS `outline-offset`: the gap between the box edge and the outline's
  /// inner edge. Negative values draw the outline inside the box, so `-1`
  /// lays a 1px outline along the inside of the edge.
  final double offset;

  /// The corner radius of the box the outline follows.
  final BorderRadius borderRadius;

  /// Dash and gap lengths a browser draws a 1px `dashed` outline with:
  /// three times the line width each. The rendering engine picks it, not
  /// upstream, so it lives on this internal painter rather than among the
  /// canon layout constants.
  static const double dashLength = 3;

  /// Gap between dashes; see [dashLength].
  static const double dashGap = 3;

  /// Dot and gap lengths of a 1px `dotted` outline: one line width each.
  static const double dotLength = 1;

  /// Gap between dots; see [dotLength].
  static const double dotGap = 1;

  static const double _width = WorkbenchLayoutConstants.strokeThickness;

  /// The rounded rectangle the outline's stroke is centred on.
  RRect outlineRRect(Rect rect) =>
      borderRadius.toRRect(rect).inflate(offset + _width / 2);

  /// The path [style] strokes along [rrect]: the closed outline when solid,
  /// or its dashes or dots.
  static Path strokePath(RRect rrect, ContrastOutlineStyle style) {
    final outline = Path()..addRRect(rrect);
    final (on, off) = switch (style) {
      ContrastOutlineStyle.solid => (0.0, 0.0),
      ContrastOutlineStyle.dashed => (dashLength, dashGap),
      ContrastOutlineStyle.dotted => (dotLength, dotGap),
    };
    if (on == 0) return outline;
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += on + off) {
        dashes.addPath(metric.extractPath(d, d + on), Offset.zero);
      }
    }
    return dashes;
  }

  RoundedRectangleBorder get _box =>
      RoundedRectangleBorder(side: side, borderRadius: borderRadius);

  @override
  EdgeInsetsGeometry get dimensions => _box.dimensions;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _box.getInnerPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _box.getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    _box.paint(canvas, rect, textDirection: textDirection);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    canvas.drawPath(strokePath(outlineRRect(rect), style), paint);
  }

  @override
  ShapeBorder scale(double t) => ContrastOutlineBorder(
    color: color,
    style: style,
    offset: offset * t,
    borderRadius: borderRadius * t,
    side: side.scale(t),
  );

  @override
  ContrastOutlineBorder copyWith({BorderSide? side}) => ContrastOutlineBorder(
    color: color,
    style: style,
    offset: offset,
    borderRadius: borderRadius,
    side: side ?? this.side,
  );

  @override
  bool operator ==(Object other) =>
      other is ContrastOutlineBorder &&
      other.color == color &&
      other.style == style &&
      other.offset == offset &&
      other.borderRadius == borderRadius &&
      other.side == side;

  @override
  int get hashCode => Object.hash(color, style, offset, borderRadius, side);
}

/// Paints a [ContrastOutlineBorder] over [child], or nothing when [color] is
/// null, so a caller passes the outline token straight through.
@internal
class ContrastOutline extends StatelessWidget {
  /// Outlines [child] in [color] when it is set.
  const ContrastOutline({
    super.key,
    required this.color,
    this.style = ContrastOutlineStyle.solid,
    this.offset = 0,
    this.borderRadius = BorderRadius.zero,
    required this.child,
  });

  /// The outline colour; null draws no outline.
  final Color? color;

  /// See [ContrastOutlineBorder.style].
  final ContrastOutlineStyle style;

  /// See [ContrastOutlineBorder.offset].
  final double offset;

  /// See [ContrastOutlineBorder.borderRadius].
  final BorderRadius borderRadius;

  /// The outlined widget.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    if (color == null) return child;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: ContrastOutlineBorder(
          color: color,
          style: style,
          offset: offset,
          borderRadius: borderRadius,
        ),
      ),
      child: child,
    );
  }
}
