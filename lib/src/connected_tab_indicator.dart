import 'package:material_ui/material_ui.dart';

import 'layout_constants.dart';

/// The active tab of a connected tab strip: a cap that opens downward into
/// the surface below it (§spec:modern-ui-surfaces).
///
/// VS Code paints it from four pieces in `connectedPaneTabs.css`. The
/// `.active-item-indicator` fill runs the full height of the tab with rounded
/// top corners. `.tab-connected-edge` strokes the top and both sides, and its
/// straight sides stop one shoulder radius above the bottom. Two pseudo-element
/// shoulders then stroke a concave quarter-circle from each side out to the
/// strip separator, filling the corner below the curve in the cap's own colour
/// so the cap flares into the surface rather than meeting it at a right angle.
///
/// The cap leading the strip omits its leading stroke, its top-leading radius
/// and its leading shoulder: the card frame owns that edge. The painter reads
/// "leading" as an indicator rect at the strip's origin, which is where
/// `TabBar` places its first tab.
///
/// The separator the shoulders meet is the strip's to draw, not the cap's.
@immutable
class ConnectedTabIndicator extends Decoration {
  /// Fill of the cap and its shoulders: the surface the cap opens into.
  final Color fill;

  /// Outline of the cap and its shoulders.
  final Color stroke;

  /// Convex radius of the cap's top corners, measured at the outline's outer
  /// edge.
  final double capRadius;

  /// Radius of the concave shoulders, measured at the outline's outer edge.
  final double shoulderRadius;

  /// How far the cap rises above its tab. A floating card's cap lifts by one
  /// stroke so its top outline lands on the card's own perimeter rather than
  /// drawing a second line beneath it (`connectedPaneTabs.css` sets the
  /// indicator's `top` to minus the card stroke width).
  final double topOutset;

  const ConnectedTabIndicator({
    required this.fill,
    required this.stroke,
    required this.capRadius,
    required this.shoulderRadius,
    this.topOutset = 0,
  });

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _ConnectedTabPainter(this);

  @override
  bool operator ==(Object other) =>
      other is ConnectedTabIndicator &&
      other.fill == fill &&
      other.stroke == stroke &&
      other.capRadius == capRadius &&
      other.shoulderRadius == shoulderRadius &&
      other.topOutset == topOutset;

  @override
  int get hashCode =>
      Object.hash(fill, stroke, capRadius, shoulderRadius, topOutset);
}

class _ConnectedTabPainter extends BoxPainter {
  _ConnectedTabPainter(this._decoration);

  final ConnectedTabIndicator _decoration;

  /// An indicator this close to the strip's origin is the leading tab.
  static const double _leadingTolerance = 0.5;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final d = _decoration;
    _paintCap(
      canvas,
      Rect.fromLTRB(
        offset.dx,
        offset.dy - d.topOutset,
        offset.dx + size.width,
        offset.dy + size.height,
      ),
      fill: d.fill,
      stroke: d.stroke,
      capRadius: d.capRadius,
      shoulderRadius: d.shoulderRadius,
      leading: offset.dx.abs() < _leadingTolerance,
    );
  }
}

/// Paints a connected cap filling its whole canvas, for a tab that owns its
/// cap rather than taking it from a [TabBar] indicator. The canvas is the
/// cap's box: the shoulders paint outside it, so the host leaves overflow
/// unclipped. Unlike [ConnectedTabIndicator], it is told whether it leads the
/// strip, because a tab's own canvas always starts at zero.
@immutable
class ConnectedTabCapPainter extends CustomPainter {
  final Color fill;
  final Color stroke;
  final double capRadius;
  final double shoulderRadius;

  /// Whether this cap leads the strip and so omits its leading stroke,
  /// radius and shoulder.
  final bool leading;

  const ConnectedTabCapPainter({
    required this.fill,
    required this.stroke,
    required this.capRadius,
    required this.shoulderRadius,
    required this.leading,
  });

  @override
  void paint(Canvas canvas, Size size) => _paintCap(
    canvas,
    Offset.zero & size,
    fill: fill,
    stroke: stroke,
    capRadius: capRadius,
    shoulderRadius: shoulderRadius,
    leading: leading,
  );

  @override
  bool shouldRepaint(ConnectedTabCapPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.stroke != stroke ||
      oldDelegate.capRadius != capRadius ||
      oldDelegate.shoulderRadius != shoulderRadius ||
      oldDelegate.leading != leading;
}

void _paintCap(
  Canvas canvas,
  Rect box, {
  required Color fill,
  required Color stroke,
  required double capRadius,
  required double shoulderRadius,
  required bool leading,
}) {
  canvas
    ..drawPath(
      _fillPath(
        box.left,
        box.top,
        box.right,
        box.bottom,
        capRadius: capRadius,
        shoulderRadius: shoulderRadius,
        leading: leading,
      ),
      Paint()..color = fill,
    )
    ..drawPath(
      _strokePath(
        box.left,
        box.top,
        box.right,
        box.bottom,
        capRadius: capRadius,
        shoulderRadius: shoulderRadius,
        leading: leading,
      ),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = WorkbenchLayoutConstants.strokeThickness,
    );
}

/// The cap's body plus the two concave fillets below its shoulders, on the
/// outline's outer edge.
Path _fillPath(
  double left,
  double top,
  double right,
  double bottom, {
  required double capRadius,
  required double shoulderRadius,
  required bool leading,
}) {
  final r = capRadius;
  final s = shoulderRadius;
  final path = Path();
  if (leading) {
    path
      ..moveTo(left, bottom)
      ..lineTo(left, top);
  } else {
    path
      ..moveTo(left - s, bottom)
      ..arcToPoint(
        Offset(left, bottom - s),
        radius: Radius.circular(s),
        clockwise: false,
      )
      ..lineTo(left, top + r)
      ..arcToPoint(Offset(left + r, top), radius: Radius.circular(r));
  }
  return path
    ..lineTo(right - r, top)
    ..arcToPoint(Offset(right, top + r), radius: Radius.circular(r))
    ..lineTo(right, bottom - s)
    ..arcToPoint(
      Offset(right + s, bottom),
      radius: Radius.circular(s),
      clockwise: false,
    )
    ..close();
}

/// The outline, traced on the stroke's centre line so a hairline lands
/// inside the fill's outer edge.
Path _strokePath(
  double left,
  double top,
  double right,
  double bottom, {
  required double capRadius,
  required double shoulderRadius,
  required bool leading,
}) {
  const h = WorkbenchLayoutConstants.strokeThickness / 2;
  final r = capRadius - h;
  final s = shoulderRadius - h;
  final path = Path();
  if (leading) {
    path.moveTo(left, top + h);
  } else {
    path
      ..moveTo(left + h - s, bottom - h)
      ..arcToPoint(
        Offset(left + h, bottom - s - h),
        radius: Radius.circular(s),
        clockwise: false,
      )
      ..lineTo(left + h, top + h + r)
      ..arcToPoint(Offset(left + h + r, top + h), radius: Radius.circular(r));
  }
  return path
    ..lineTo(right - h - r, top + h)
    ..arcToPoint(Offset(right - h, top + h + r), radius: Radius.circular(r))
    ..lineTo(right - h, bottom - s - h)
    ..arcToPoint(
      Offset(right - h + s, bottom - h),
      radius: Radius.circular(s),
      clockwise: false,
    );
}
