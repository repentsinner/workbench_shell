import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'layout_constants.dart';

/// Upstream's frosted glass (§spec:frosted-glass): a floating surface's fill
/// at [WorkbenchLayoutConstants.frostedGlassOpacity] over a
/// [WorkbenchLayoutConstants.frostedGlassBlurSigma] blur of the workbench
/// behind it.
///
/// Callers decide whether glass is in force with
/// `WorkbenchSurfaceTreatment.frostedGlassOf`, then translucent their fill
/// with [glassFill] and wrap the surface in [FrostedGlass], or, inside a
/// panel that already clips to its shape, put [backdrop] first among its
/// children.
@internal
class FrostedGlass extends StatelessWidget {
  /// The surface's shape, which bounds the blur.
  final BorderRadius borderRadius;

  /// The surface, painted over the blurred workbench.
  final Widget child;

  const FrostedGlass({
    super.key,
    required this.borderRadius,
    required this.child,
  });

  /// The blur `frostedGlass.css` applies.
  static final ui.ImageFilter blur = ui.ImageFilter.blur(
    sigmaX: WorkbenchLayoutConstants.frostedGlassBlurSigma,
    sigmaY: WorkbenchLayoutConstants.frostedGlassBlurSigma,
  );

  /// [solid] as the glass fill: `color-mix(in srgb, solid 80%, transparent)`.
  static Color glassFill(Color solid) => solid.withValues(
    alpha: solid.a * WorkbenchLayoutConstants.frostedGlassOpacity,
  );

  /// A blur with no extent of its own. A backdrop filter blurs everything
  /// inside its nearest clip that painted before it, so as the first child
  /// of a clipped panel it blurs the workbench behind the whole panel.
  static Widget backdrop() =>
      BackdropFilter(filter: blur, child: const SizedBox.shrink());

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(filter: blur, child: child),
    );
  }
}
